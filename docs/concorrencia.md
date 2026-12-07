# Demonstração de concorrência: dois usuários, mesmo horário

Objetivo: mostrar que duas sessões simultâneas não conseguem reservar o mesmo horário da mesma sala, e que quem garante isso é o banco, não a aplicação.

A garantia vem da constraint `sem_conflito` (`EXCLUDE USING gist (sala_id WITH =, periodo WITH &&) WHERE (status = 'ATIVA')`) em [sql/01_estrutura.sql](../sql/01_estrutura.sql). A função `criar_reserva` captura o erro dela e relança com a mensagem "Esse horário já está reservado para essa sala. Escolha outro horário."

## Preparação

Banco criado do zero com os scripts 01 a 05 e 05b (os ids abaixo partem de 10029 porque o banco já tem 10.028 reservas). Os dois terminais usam a role restrita:

```bash
export PGPASSWORD=app_reservas_123
psql -U app_reservas -h localhost -d reservas
```

Cada reserva de teste abaixo usa um usuário diferente, porque `fn_regra_reserva` limita cada usuário a 3 reservas ativas futuras.

## Cenário 1: A confirma, B recebe o erro

| Passo | Sessão A | Sessão B |
|---|---|---|
| 1 | `BEGIN;` | |
| 2 | `SELECT criar_reserva(1, 3, <dia 10h>, <dia 12h>, 10, 'Sessao A');` devolve o id | |
| 3 | | `SELECT criar_reserva(2, 3, <dia 10h30>, <dia 11h30>, 10, 'Sessao B');` **fica esperando** |
| 4 | `COMMIT;` | |
| 5 | | falha com a mensagem de conflito |

Comandos de `criar_reserva` usados na execução real (`current_date + 10` = dia da reserva):

```sql
SELECT criar_reserva(1, 3, ((current_date+10)+time '10:00')::timestamptz,
                           ((current_date+10)+time '12:00')::timestamptz, 10, 'Sessao A');
SELECT criar_reserva(2, 3, ((current_date+10)+time '10:30')::timestamptz,
                           ((current_date+10)+time '11:30')::timestamptz, 10, 'Sessao B');
```

**Resultado da execução (linha do tempo real).** A transação A ficou aberta por 6 segundos antes do `COMMIT`.

```
[05:30:26.968] A: BEGIN + criar_reserva (usuario 1, sala 3, dia+10 10h-12h)
[05:30:28.974] B: criar_reserva (usuario 2, mesma sala e horario)   <- ficou esperando
[05:30:33.021] A terminou (COMMIT)
[05:30:33.021] B terminou                                            <- só depois do COMMIT de A

saida A:   id_a = 10029
saida B:   ERROR:  Esse horário já está reservado para essa sala. Escolha outro horário.
           CONTEXT:  PL/pgSQL function criar_reserva(...) line 27 at RAISE
```

**Conclusão.** O B não falhou na hora. Ele esperou cerca de 4 segundos, porque a reserva do A ainda não tinha sido confirmada e o banco não sabia se ela ia existir. Só depois do `COMMIT` do A o B recebeu o erro. Nenhuma das duas sessões chegou a "ver" o conflito antes da outra terminar: quem decide é a constraint, dentro da transação.

## Cenário 2: A desiste, B consegue

Mesmo roteiro, mas a sessão A termina com `ROLLBACK;` no passo 4.

**Resultado da execução (linha do tempo real):**

```
[05:30:33.033] A: BEGIN + criar_reserva (usuario 4, sala 3, dia+12 10h-12h)
[05:30:35.039] B: criar_reserva (usuario 5, mesma sala e horario)   <- ficou esperando
[05:30:39.082] A terminou (ROLLBACK)
[05:30:39.084] B terminou                                            <- logo após o ROLLBACK de A

saida A:   id_a = 10031  (desfeito pelo ROLLBACK)
saida B:   id_b = 10032  (reserva criada)
```

**Conclusão.** Como a reserva do A nunca foi confirmada, o conflito deixou de existir e o B conseguiu o horário. Isso confirma que o bloqueio é por transação e não por tentativa: o horário só fica ocupado quando a reserva é de fato confirmada.

## Cenário 3: duas abas do navegador

1. Suba o Flask (`python3 app.py`) e abra duas abas em `http://localhost:5000/nova_reserva.html`.
2. Na aba 1, escolha um usuário, a sala, a data e o horário. Não clique ainda.
3. Na aba 2, escolha **outro usuário**, a mesma sala, data e horário (pode ser sobreposto, como 10h30 às 11h30 contra 10h às 12h).
4. Clique em "Reservar" na aba 1: aparece o sucesso ("Reserva #N criada").
5. Clique em "Reservar" na aba 2: aparece o alerta com a mensagem do banco, "Esse horário já está reservado para essa sala. Escolha outro horário."
6. Abra `http://localhost:5000/index.html`, consulte a sala e a data e confira que só a reserva da aba 1 existe.

Neste cenário não há espera visível, porque o clique da aba 1 termina em milissegundos. Para ver as duas sessões disputando ao mesmo tempo, use o cenário 1 com dois terminais.

## Por que isso funciona (para a oral)

- A aplicação **não** verifica conflito. Ela só chama `criar_reserva` e repassa a mensagem de erro.
- Uma checagem do tipo "`SELECT` para ver se está livre, depois `INSERT`" teria uma janela de corrida: as duas sessões veriam o horário livre e as duas inseririam. O `EXCLUDE` elimina essa janela porque a verificação e a inserção são atômicas dentro do índice GiST.
- Quando a segunda sessão encontra uma linha ainda não confirmada que conflita, o Postgres a coloca para esperar o desfecho dessa transação: `COMMIT` leva ao erro de conflito, `ROLLBACK` libera a inserção.
- O limite de 3 reservas ativas por usuário tem proteção parecida: `fn_regra_reserva` usa `pg_advisory_xact_lock(1, usuario_id)`, que serializa duas reservas simultâneas do mesmo usuário. Esse caso está implementado no código, mas **não foi** demonstrado nesta execução.

## Limpeza dos dados de teste

As reservas criadas na demonstração (10029 e 10032) foram canceladas com `cancelar_reserva`. Elas continuam na tabela com status `CANCELADA` e no `log_reserva` com `CRIACAO` e `CANCELAMENTO`, e `usuario_db = app_reservas`, o que também demonstra a auditoria.

Os ids 10030 e 10031 não existem como reserva: o 10030 foi consumido pela tentativa do B que falhou no cenário 1 e o 10031 pela reserva do A que sofreu `ROLLBACK` no cenário 2. A sequência do `GENERATED ALWAYS AS IDENTITY` não volta atrás com `ROLLBACK`, por isso aparecem "buracos" na numeração (e isso é normal).
