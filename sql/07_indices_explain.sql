-- índices e comparação com EXPLAIN ANALYZE (rodar depois do 05b)
-- para guardar a saída: psql -d reservas -f sql/07_indices_explain.sql > docs/indices_explain_saida.txt
-- a análise dos resultados está em docs/indices_explain.md

DROP INDEX IF EXISTS idx_reserva_sala_inicio;
DROP INDEX IF EXISTS idx_log_reserva_reserva;
ANALYZE reserva;
ANALYZE log_reserva;

-- índice 1: agenda de uma sala em um dia (a mesma consulta de agenda_dia)
-- o índice do EXCLUDE só cobre reservas ATIVA, e a agenda mostra todos os status

\echo
\echo '=== indice 1, ANTES: agenda da sala 1 em um dia'
EXPLAIN (ANALYZE, BUFFERS)
SELECT inicio, fim, usuario, status
  FROM v_agenda_dia
 WHERE sala_id = 1
   AND inicio >= (current_date - 100)::date
   AND inicio <  (current_date - 100)::date + 1
 ORDER BY inicio;

CREATE INDEX idx_reserva_sala_inicio ON reserva (sala_id, lower(periodo));
ANALYZE reserva;

\echo
\echo '=== indice 1, DEPOIS: agenda da sala 1 em um dia'
EXPLAIN (ANALYZE, BUFFERS)
SELECT inicio, fim, usuario, status
  FROM v_agenda_dia
 WHERE sala_id = 1
   AND inicio >= (current_date - 100)::date
   AND inicio <  (current_date - 100)::date + 1
 ORDER BY inicio;

-- índice 2: histórico de uma reserva no log (a FK reserva_id não tem índice)

\echo
\echo '=== indice 2, ANTES: historico de auditoria de uma reserva'
EXPLAIN (ANALYZE, BUFFERS)
SELECT operacao, status_anterior, status_novo, usuario_db, data_hora
  FROM log_reserva
 WHERE reserva_id = 5000
 ORDER BY data_hora;

CREATE INDEX idx_log_reserva_reserva ON log_reserva (reserva_id);
ANALYZE log_reserva;

\echo
\echo '=== indice 2, DEPOIS: historico de auditoria de uma reserva'
EXPLAIN (ANALYZE, BUFFERS)
SELECT operacao, status_anterior, status_novo, usuario_db, data_hora
  FROM log_reserva
 WHERE reserva_id = 5000
 ORDER BY data_hora;
