# Índices e EXPLAIN ANALYZE

Script: [sql/07_indices_explain.sql](../sql/07_indices_explain.sql). Saída dos planos antes e depois: [indices_explain_saida.txt](indices_explain_saida.txt).

Base de teste: 10.028 reservas e 10.028 linhas em `log_reserva`, no PostgreSQL 14.

## Índice 1: agenda de uma sala em um dia

```sql
CREATE INDEX idx_reserva_sala_inicio ON reserva (sala_id, lower(periodo));
```

Consulta medida:

```sql
SELECT inicio, fim, usuario, status
  FROM v_agenda_dia
 WHERE sala_id = 1
   AND inicio >= (current_date - 100)::date
   AND inicio <  (current_date - 100)::date + 1
 ORDER BY inicio;
```

| | Antes | Depois |
|---|---|---|
| Nó na tabela `reserva` | `Seq Scan` | `Bitmap Index Scan` em `idx_reserva_sala_inicio` |
| Linhas lidas e descartadas | 10.026 | 0 |
| Buffers (páginas lidas) | 117 | 10 |
| Tempo de execução | 0,484 ms | 0,056 ms |

**Análise.** Antes, o banco lia a tabela inteira para devolver 2 linhas. O índice do `EXCLUDE` não servia, porque só cobre reservas `ATIVA` e a agenda mostra todos os status. Com o índice por `sala_id` e `lower(periodo)` (a coluna `inicio` da view), ele vai direto às linhas da sala naquele dia, e o tempo ficou cerca de 9 vezes menor.

## Índice 2: histórico de auditoria de uma reserva

```sql
CREATE INDEX idx_log_reserva_reserva ON log_reserva (reserva_id);
```

Consulta medida:

```sql
SELECT operacao, status_anterior, status_novo, usuario_db, data_hora
  FROM log_reserva
 WHERE reserva_id = 5000
 ORDER BY data_hora;
```

| | Antes | Depois |
|---|---|---|
| Nó na tabela `log_reserva` | `Seq Scan` | `Index Scan` em `idx_log_reserva_reserva` |
| Linhas descartadas | 10.027 | 0 |
| Buffers (páginas lidas) | 114 | 3 |
| Tempo de execução | 0,324 ms | 0,025 ms |

**Análise.** `reserva_id` é chave estrangeira, e o PostgreSQL não cria índice automaticamente para FK. Com o índice, a busca deixa de ler a tabela inteira e o tempo ficou cerca de 13 vezes menor.
