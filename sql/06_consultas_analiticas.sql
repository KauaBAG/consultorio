-- consultas analíticas (rodar depois do 05b, para ter dados suficientes)

-- consulta 1: salas com mais de 10% das reservas canceladas (JOIN, GROUP BY e HAVING)
SELECT s.nome AS sala,
       COUNT(*) AS total_reservas,
       COUNT(*) FILTER (WHERE r.status = 'CANCELADA') AS canceladas,
       ROUND(100.0 * COUNT(*) FILTER (WHERE r.status = 'CANCELADA') / COUNT(*), 1) AS percentual_cancelado
  FROM reserva r
  JOIN sala s ON s.id = r.sala_id
 GROUP BY s.id, s.nome
HAVING 100.0 * COUNT(*) FILTER (WHERE r.status = 'CANCELADA') / COUNT(*) > 10
 ORDER BY percentual_cancelado DESC;

-- consulta 2: usuários que reservam mais que a média (HAVING com subconsulta)
SELECT u.nome, u.tipo, COUNT(*) AS total_reservas
  FROM reserva r
  JOIN usuario u ON u.id = r.usuario_id
 GROUP BY u.id, u.nome, u.tipo
HAVING COUNT(*) > (SELECT COUNT(*)::numeric / COUNT(DISTINCT usuario_id) FROM reserva)
 ORDER BY total_reservas DESC, u.nome;

-- consulta 3: horas usadas por sala nos últimos 3 meses comparadas com a média das salas (CTE)
WITH horas_por_sala AS (
    SELECT sala_id,
           SUM(EXTRACT(EPOCH FROM (upper(periodo) - lower(periodo))) / 3600)::numeric AS horas
      FROM reserva
     WHERE status = 'CONCLUIDA'
       AND lower(periodo) >= date_trunc('month', now()) - interval '3 months'
     GROUP BY sala_id
),
media AS (
    SELECT AVG(horas) AS media_horas FROM horas_por_sala
)
SELECT s.nome AS sala,
       ROUND(h.horas, 1) AS horas_usadas,
       ROUND(m.media_horas, 1) AS media_das_salas,
       ROUND(h.horas - m.media_horas, 1) AS diferenca_para_media
  FROM horas_por_sala h
  JOIN sala s ON s.id = h.sala_id
 CROSS JOIN media m
 ORDER BY h.horas DESC;

-- consulta 4: ranking de usuários dentro de cada tipo (window function RANK)
SELECT tipo, nome, total_reservas,
       RANK() OVER (PARTITION BY tipo ORDER BY total_reservas DESC) AS posicao
  FROM (SELECT u.tipo, u.nome, COUNT(*) AS total_reservas
          FROM reserva r
          JOIN usuario u ON u.id = r.usuario_id
         GROUP BY u.id, u.tipo, u.nome) AS por_usuario
 ORDER BY tipo, posicao, nome;

-- consulta 5: as 3 salas mais ocupadas de cada mês, usando a materialized view (RANK)
SELECT mes, posicao, sala, taxa_ocupacao
  FROM (SELECT mes, sala, taxa_ocupacao,
               RANK() OVER (PARTITION BY mes ORDER BY taxa_ocupacao DESC) AS posicao
          FROM mv_ocupacao_mensal
         WHERE mes >= date_trunc('month', current_date - interval '3 months')::date) AS ranking
 WHERE posicao <= 3
 ORDER BY mes DESC, posicao, sala;
