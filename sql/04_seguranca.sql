DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_reservas') THEN
        CREATE ROLE app_reservas LOGIN PASSWORD 'app_reservas_123';
    END IF;
END
$$;

ALTER ROLE app_reservas SET timezone = 'America/Sao_Paulo';

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM app_reservas;

GRANT USAGE ON SCHEMA public TO app_reservas;

REVOKE EXECUTE ON FUNCTION
    criar_reserva(integer, integer, timestamptz, timestamptz, integer, text),
    cancelar_reserva(integer, integer),
    taxa_ocupacao(integer, date),
    atualizar_ocupacao()
FROM PUBLIC;

GRANT EXECUTE ON FUNCTION
    criar_reserva(integer, integer, timestamptz, timestamptz, integer, text),
    cancelar_reserva(integer, integer),
    taxa_ocupacao(integer, date),
    atualizar_ocupacao()
TO app_reservas;

GRANT SELECT ON
    v_salas, v_usuarios, v_agenda_dia, v_reservas_usuario, mv_ocupacao_mensal
TO app_reservas;
