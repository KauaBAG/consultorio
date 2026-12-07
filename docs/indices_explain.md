# Índices e EXPLAIN ANALYZE

Script: [sql/07_indices_explain.sql](../sql/07_indices_explain.sql). Saída completa dos planos: [indices_explain_saida.txt](indices_explain_saida.txt).

Base de teste: 10.028 reservas e 10.028 linhas em `log_reserva` (28 do seed em [sql/05_dados_teste.sql](../sql/05_dados_teste.sql) mais 10 mil da carga em [sql/05b_carga_10k.sql](../sql/05b_carga_10k.sql)), em um banco criado do zero com os scripts 01 a 05b. Antes de cada medida foi rodado `ANALYZE`, para o planejador ter estatísticas atuais. PostgreSQL 14.

Como reproduzir:

```bash
psql -d reservas -f sql/07_indices_explain.sql > docs/indices_explain_saida.txt
```

## Índice 1: agenda de uma sala em um dia

**Índice criado**

```sql
CREATE INDEX idx_reserva_sala_inicio ON reserva (sala_id, lower(periodo));
```

**Consulta medida.** É a mesma que `agenda_dia` em `consultas.py` executa sobre a view `v_agenda_dia`:

```sql
SELECT inicio, fim, usuario, status
  FROM v_agenda_dia
 WHERE sala_id = 1
   AND inicio >= (current_date - 100)::date
   AND inicio <  (current_date - 100)::date + 1
 ORDER BY inicio;
```

**Por que esse índice.** O índice do `EXCLUDE` (`sem_conflito`) é parcial, só cobre reservas `ATIVA`. A agenda mostra todos os status, então ela não podia usá-lo. Como `inicio` na view é `lower(periodo)`, o índice é por expressão, na mesma forma que a consulta usa.

| | Antes | Depois |
|---|---|---|
| Nó na tabela `reserva` | `Seq Scan` | `Bitmap Index Scan` em `idx_reserva_sala_inicio` |
| Linhas lidas e descartadas | 10.026 | 0 |
| Buffers (páginas lidas) | 117 | 10 |
| Tempo de execução | 0,484 ms | 0,056 ms |

**Análise.** Antes, o Postgres lia as 10.028 linhas da tabela e descartava 10.026 só para devolver 2. Com o índice ele vai direto às linhas da sala 1 naquele dia. A leitura caiu de 117 para 10 páginas e o tempo ficou cerca de 9 vezes menor. A consulta é seletiva (2 linhas em 10 mil), que é o caso em que índice B-tree compensa.

## Índice 2: histórico de auditoria de uma reserva

**Índice criado**

```sql
CREATE INDEX idx_log_reserva_reserva ON log_reserva (reserva_id);
```

**Consulta medida**

```sql
SELECT operacao, status_anterior, status_novo, usuario_db, data_hora
  FROM log_reserva
 WHERE reserva_id = 5000
 ORDER BY data_hora;
```

**Por que esse índice.** `log_reserva.reserva_id` é chave estrangeira, e o Postgres não cria índice automaticamente para FK. Sem ele, qualquer consulta pelo histórico de uma reserva lê a tabela inteira, que cresce a cada criação e cancelamento. Em `reserva`, a FK `ON DELETE RESTRICT` também precisa localizar linhas filhas por esse campo.

| | Antes | Depois |
|---|---|---|
| Nó na tabela `log_reserva` | `Seq Scan` | `Index Scan` em `idx_log_reserva_reserva` |
| Linhas descartadas | 10.027 | 0 |
| Buffers | 114 | 3 |
| Tempo de execução | 0,324 ms | 0,025 ms |

**Análise.** O padrão é o mesmo do índice 1, e o ganho é maior (cerca de 13 vezes) porque o predicado é uma igualdade em uma coluna quase única: 1 ou 2 linhas por reserva.

## O que foi avaliado e não precisou de índice

- **Regra dos 3 ativos** (`fn_regra_reserva`, consulta por `usuario_id`, `status = 'ATIVA'` e `lower(periodo) > now()`). O plano já usa `Bitmap Index Scan on sem_conflito`. Como só há 11 reservas ativas, o índice parcial do `EXCLUDE` resolve. Criar outro seria redundante.
- **Minhas reservas** (`v_reservas_usuario` por `usuario_id`). Cada usuário tem cerca de 2 mil das 10 mil reservas (20%); o plano estima 2.062 linhas para um usuário. Com um percentual tão alto da tabela, o Seq Scan custa pouco e o índice não ajudaria.

## Ressalvas

- Os tempos são pequenos em valor absoluto (frações de milissegundo) porque 10 mil linhas cabem em memória. O que importa é a proporção e a redução de páginas lidas, que cresce junto com a tabela.
- As medidas foram feitas com cache quente: a tabela inteira aparece como `shared hit`. Nos planos "depois" há 1 ou 2 páginas como `read`, que são as páginas do índice recém-criado sendo lidas pela primeira vez; elas já estão contadas nos totais da tabela (10 e 3). Em disco frio, a diferença tende a ser maior.
- Os tempos mudam um pouco a cada execução; o que se mantém é a ordem de grandeza e a contagem de páginas. A carga usa `random()`, então outra carga dá números levemente diferentes.
- Um índice mais custa escrita extra em cada `INSERT` e `UPDATE`. Aqui compensa porque as duas consultas são frequentes (agenda a cada consulta de tela, auditoria a cada investigação) e a carga de escrita é baixa.
