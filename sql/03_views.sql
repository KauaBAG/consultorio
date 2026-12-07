CREATE VIEW v_salas AS
SELECT id, nome, bloco, capacidade
FROM sala
WHERE ativa;

CREATE VIEW v_usuarios AS 
SELECT id, nome, tipo
FROM usuario
WHERE ativo;

CREATE VIEW v_agenda_dia AS
SELECT r.id AS reserva_id,
       r.sala_id,
       s.nome AS sala,
       lower(r.periodo) AS inicio,
       upper(r.periodo) AS fim,
       u.nome AS usuario,
       r.status,
       r.num_participantes,
       r.finalidade
FROM reserva r
JOIN sala s ON s.id = r.sala_id
JOIN usuario u ON u.id = r.usuario_id;

CREATE VIEW v_reservas_usuario AS
SELECT r.id AS reserva_id,
       r.usuario_id,
       u.nome AS usuario,
       r.sala_id,
       s.nome AS sala,
       lower(r.periodo) AS inicio,
       upper(r.periodo) AS fim,
       r.status,
       r.num_participantes,
       r.finalidade,
       r.criada_em,
       r.cancelada_em
FROM reserva r
JOIN usuario u ON u.id = r.usuario_id
JOIN sala s ON s.id = r.sala_id;

CREATE MATERIALIZED VIEW mv_ocupacao_mensal AS
WITH meses AS (
    SELECT generate_series(
            date_trunc('month', min(lower(periodo))),
            date_trunc('month', max(upper(periodo))),
            interval '1 month'
    )::date AS mes
FROM reserva
),
horas AS (
    SELECT sala_id,
           date_trunc('month', lower(periodo))::date AS mes,
           count(*)                                  AS total,
           SUM(EXTRACT(EPOCH FROM (upper(periodo) - lower(periodo))) / 3600)::numeric AS horas
      FROM reserva
     WHERE status IN ('ATIVA', 'CONCLUIDA')
     GROUP BY sala_id, date_trunc('month', lower(periodo))::date
),
completo AS (
    SELECT s.id                                         AS sala_id,
           s.nome                                       AS sala,
           m.mes,
           COALESCE(h.total, 0)::integer                AS total_reservas,
           round(COALESCE(h.horas, 0), 2)               AS horas_reservadas,
           14 * ((m.mes + interval '1 month')::date - m.mes) AS horas_disponiveis
      FROM sala s
     CROSS JOIN meses m
      LEFT JOIN horas h ON h.sala_id = s.id AND h.mes = m.mes
)
SELECT sala_id, sala, mes, total_reservas, horas_reservadas, horas_disponiveis,
       round(100 * horas_reservadas / horas_disponiveis, 2) AS taxa_ocupacao
  FROM completo;

CREATE UNIQUE INDEX ux_mv_ocupacao_sala_mes ON mv_ocupacao_mensal (sala_id, mes);

CREATE OR REPLACE FUNCTION atualizar_ocupacao()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    REFRESH MATERIALIZED VIEW mv_ocupacao_mensal;
END;
$$;
