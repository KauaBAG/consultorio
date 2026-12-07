CREATE OR REPLACE FUNCTION fn_regra_reserva()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    c_duracao_max_horas CONSTANT integer := 4;
    c_max_ativas CONSTANT integer := 3;

    v_sala_nome varchar;
    v_sala_ativa boolean;
    v_capacidade smallint;
    v_usuario_ativo boolean;
    v_ativas integer;
BEGIN
    IF NEW.status <> 'ATIVA' THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE' AND OLD.status = 'ATIVA' 
        AND NEW.periodo = OLD.periodo 
        AND NEW.sala_id = OLD.sala_id 
        AND NEW.usuario_id = OLD.usuario_id
        AND NEW.num_participantes = OLD.num_participantes
    THEN
        RETURN NEW;
    END IF;

    IF upper(NEW.periodo) - lower(NEW.periodo) > make_interval(hours => c_duracao_max_horas) then
        RAISE EXCEPTION 'A duração da reserva não pode exceder % horas (pedido: % horas)', c_duracao_max_horas,
        round((EXTRACT(EPOCH FROM upper(NEW.periodo) - lower(NEW.periodo)) / 3600)::numeric, 1);
    END IF;

    IF lower(NEW.periodo) < now() then
        RAISE EXCEPTION 'A reserva não pode ser feita para um período no passado';
    END IF;

    SELECT nome, ativa, capacidade 
    INTO v_sala_nome, v_sala_ativa, v_capacidade
    FROM sala 
    WHERE id = NEW.sala_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sala com id % não encontrada', NEW.sala_id;
    END IF;
    IF NOT v_sala_ativa THEN
        RAISE EXCEPTION 'Sala % não está ativa', v_sala_nome;
    END IF;

    IF NEW.num_participantes > v_capacidade THEN
        RAISE EXCEPTION 'Número de participantes % excede a capacidade da sala %', NEW.num_participantes, v_capacidade;
    END IF;

    SELECT ativo 
    INTO v_usuario_ativo
    FROM usuario 
    WHERE id = NEW.usuario_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Usuário com id % não encontrado', NEW.usuario_id;
    END IF;
    IF NOT v_usuario_ativo THEN
        RAISE EXCEPTION 'Usuário com id % não está ativo', NEW.usuario_id;
    END IF;

    PERFORM pg_advisory_xact_lock(1, NEW.usuario_id);
    
    SELECT count(*)
    INTO v_ativas
    FROM reserva
    WHERE usuario_id = NEW.usuario_id
    AND status = 'ATIVA'
    AND lower(periodo) > now()
    AND id IS DIStINCT FROM NEW.id;

    IF v_ativas >= c_max_ativas THEN
        RAISE EXCEPTION 'Usuário com id % já possui % reservas ativas', NEW.usuario_id, c_max_ativas;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_regra_reserva
    BEFORE INSERT OR UPDATE ON reserva
    FOR EACH ROW
    EXECUTE FUNCTION fn_regra_reserva();

CREATE OR REPLACE FUNCTION fn_auditoria_reserva()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_reserva
            (reserva_id, operacao, status_anterior, status_novo, periodo_anterior, periodo_novo)
        VALUES
            (NEW.id, 'CRIACAO', NULL, NEW.status, NULL, NEW.periodo);
    ELSE
        INSERT INTO log_reserva
            (reserva_id, operacao, status_anterior, status_novo, periodo_anterior, periodo_novo)
        VALUES (
            NEW.id,
            CASE WHEN OLD.status <> 'CANCELADA' AND NEW.status = 'CANCELADA'
                 THEN 'CANCELAMENTO'::tipo_operacao
                 ELSE 'ALTERACAO'::tipo_operacao
            END,
            OLD.status, NEW.status, OLD.periodo, NEW.periodo
        );
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_auditoria_reserva
    AFTER INSERT OR UPDATE ON reserva
    FOR EACH ROW
    EXECUTE FUNCTION fn_auditoria_reserva();


CREATE OR REPLACE FUNCTION criar_reserva(
    p_usuario_id        integer,
    p_sala_id           integer,
    p_inicio            timestamptz,
    p_fim               timestamptz,
    p_num_participantes integer,
    p_finalidade        text DEFAULT NULL
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_id integer;
BEGIN
    IF p_usuario_id IS NULL OR p_sala_id IS NULL THEN
        RAISE EXCEPTION 'Informe o usuário e a sala.';
    END IF;
    IF p_inicio IS NULL OR p_fim IS NULL THEN
        RAISE EXCEPTION 'Informe o horário de início e de fim.';
    END IF;
    IF p_fim <= p_inicio THEN
        RAISE EXCEPTION 'O horário de fim precisa ser depois do horário de início.';
    END IF;
    IF p_num_participantes IS NULL OR p_num_participantes <= 0 THEN
        RAISE EXCEPTION 'O número de participantes precisa ser maior que zero.';
    END IF;

    INSERT INTO reserva (usuario_id, sala_id, periodo, num_participantes, finalidade)
    VALUES (p_usuario_id, p_sala_id, tstzrange(p_inicio, p_fim, '[)'),
            p_num_participantes, p_finalidade)
    RETURNING id INTO v_id;

    RETURN v_id;

EXCEPTION
    WHEN exclusion_violation THEN
        RAISE EXCEPTION 'Esse horário já está reservado para essa sala. Escolha outro horário.';
END;
$$;

CREATE OR REPLACE FUNCTION cancelar_reserva(
    p_reserva_id integer,
    p_usuario_id integer
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_dono   integer;
    v_status status_reserva;
    v_fim    timestamptz;
BEGIN
    SELECT usuario_id, status, upper(periodo)
      INTO v_dono, v_status, v_fim
      FROM reserva
     WHERE id = p_reserva_id
       FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Reserva não encontrada.';
    END IF;
    IF v_dono <> p_usuario_id THEN
        RAISE EXCEPTION 'Você só pode cancelar as suas próprias reservas.';
    END IF;
    IF v_status <> 'ATIVA' THEN
        RAISE EXCEPTION 'Só é possível cancelar reservas ativas (esta está %).', lower(v_status::text);
    END IF;
    IF v_fim <= now() THEN
        RAISE EXCEPTION 'Essa reserva já terminou e não pode mais ser cancelada.';
    END IF;

    UPDATE reserva
       SET status = 'CANCELADA',
           cancelada_em = now()
     WHERE id = p_reserva_id;
END;
$$;

CREATE OR REPLACE FUNCTION taxa_ocupacao(
    p_sala_id integer,
    p_mes     date
)
RETURNS numeric
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    c_horas_por_dia CONSTANT integer := 14;

    v_inicio timestamptz;
    v_fim    timestamptz;
    v_dias   integer;
    v_horas  numeric;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sala WHERE id = p_sala_id) THEN
        RAISE EXCEPTION 'Sala não encontrada.';
    END IF;

    v_inicio := date_trunc('month', p_mes::timestamp)::timestamptz;
    v_fim    := (date_trunc('month', p_mes::timestamp) + interval '1 month')::timestamptz;
    v_dias   := v_fim::date - v_inicio::date;

    SELECT COALESCE(SUM(EXTRACT(EPOCH FROM (upper(i) - lower(i))) / 3600), 0)
      INTO v_horas
      FROM (
            SELECT periodo * tstzrange(v_inicio, v_fim) AS i
              FROM reserva
             WHERE sala_id = p_sala_id
               AND status IN ('ATIVA', 'CONCLUIDA')
               AND periodo && tstzrange(v_inicio, v_fim)
           ) AS x;

    RETURN round(100 * v_horas / (v_dias * c_horas_por_dia), 2);
END;
$$;
