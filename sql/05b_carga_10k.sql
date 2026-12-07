-- carga de 10 mil reservas antigas (rodar depois do 05, uma vez só)
-- cada candidato é um horário único (sala, dia, hora), então nunca há sobreposição
-- os usuários do 05 têm id de 1 a 5

BEGIN;

SET LOCAL TIME ZONE 'America/Sao_Paulo';

INSERT INTO reserva (usuario_id, sala_id, periodo, num_participantes, finalidade, status, cancelada_em)
SELECT v.usuario_id,
       v.sala_id,
       tstzrange(v.inicio, v.inicio + interval '2 hours'),
       v.participantes,
       'Aula',
       CASE WHEN v.cancelada THEN 'CANCELADA' ELSE 'CONCLUIDA' END::status_reserva,
       CASE WHEN v.cancelada THEN v.inicio - interval '1 day' END
FROM (
    -- os sorteios ficam aqui dentro, senão o ORDER BY random() reaproveita o mesmo valor
    SELECT 1 + floor(random() * 5)::int AS usuario_id,
           s.id AS sala_id,
           1 + floor(random() * s.capacidade)::int AS participantes,
           current_date - d.dia + h.hora * interval '1 hour' AS inicio,
           random() < 0.15 AS cancelada
    FROM sala s
    CROSS JOIN generate_series(60, 400) AS d(dia)
    CROSS JOIN (VALUES (8), (10), (12), (14)) AS h(hora)
) AS v
ORDER BY random()
LIMIT 10000;

REFRESH MATERIALIZED VIEW mv_ocupacao_mensal;

COMMIT;

ANALYZE reserva;
ANALYZE log_reserva;
