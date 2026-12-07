# Concorrência: dois usuários, mesmo horário

Objetivo: demonstrar que duas sessões simultâneas não conseguem reservar o mesmo horário da mesma sala.

## Roteiro

Banco criado com os scripts 01 a 05 e 05b. Abrir dois terminais, os dois com:

```bash
psql -U app_reservas -h localhost -d reservas
```

| Passo | Sessão A | Sessão B |
|---|---|---|
| 1 | `BEGIN;` | |
| 2 | cria a reserva das 10h às 12h | |
| 3 | | tenta reservar das 10h30 às 11h30 na mesma sala e **fica esperando** |
| 4 | `COMMIT;` | |
| 5 | | recebe o erro de conflito |

Comando do passo 2 (sessão A):

```sql
SELECT criar_reserva(1, 3, ((current_date+10)+time '10:00')::timestamptz,
                           ((current_date+10)+time '12:00')::timestamptz, 10, 'Sessao A');
```

Comando do passo 3 (sessão B):

```sql
SELECT criar_reserva(2, 3, ((current_date+10)+time '10:30')::timestamptz,
                           ((current_date+10)+time '11:30')::timestamptz, 10, 'Sessao B');
```

## Resultado

```
[05:30:26.968] A: BEGIN + criar_reserva
[05:30:28.974] B: criar_reserva            <- ficou esperando
[05:30:33.021] A: COMMIT
[05:30:33.021] B: terminou                 <- só depois do COMMIT de A

saida A:   id = 10029
saida B:   ERROR:  Esse horário já está reservado para essa sala. Escolha outro horário.
```

A reserva de A foi criada e a de B foi recusada. Quem garante isso é o banco, com a constraint `sem_conflito` (`EXCLUDE USING gist`): B espera a transação de A terminar e, com o `COMMIT`, recebe o erro.
