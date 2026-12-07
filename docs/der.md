# DER e justificativa da 3FN

## DER conceitual

```mermaid
erDiagram
    USUARIO ||--o{ RESERVA : faz
    SALA ||--o{ RESERVA : "e reservada em"
    SALA }o--o{ RECURSO : possui
    RESERVA ||--o{ LOG_RESERVA : "gera registro"
```

## DER lógico

```mermaid
erDiagram
    usuario {
        integer id PK "identity"
        varchar nome "NOT NULL"
        d_email email UK "domain com CHECK de formato"
        tipo_usuario tipo "enum NOT NULL"
        varchar matricula UK
        boolean ativo "default true"
        timestamptz criado_em "default now()"
    }
    sala {
        integer id PK "identity"
        varchar nome UK
        varchar bloco
        smallint capacidade "CHECK > 0"
        boolean ativa "default true"
    }
    recurso {
        integer id PK "identity"
        varchar nome UK
        varchar descricao
    }
    sala_recurso {
        integer sala_id PK, FK
        integer recurso_id PK, FK
        smallint quantidade "CHECK > 0"
    }
    reserva {
        integer id PK "identity"
        integer usuario_id FK
        integer sala_id FK
        tstzrange periodo "NOT NULL"
        smallint num_participantes "CHECK > 0"
        varchar finalidade
        status_reserva status "enum, default ATIVA"
        timestamptz criada_em "default now()"
        timestamptz cancelada_em
    }
    log_reserva {
        bigint id PK "identity"
        integer reserva_id FK
        tipo_operacao operacao "enum NOT NULL"
        status_reserva status_anterior
        status_reserva status_novo
        tstzrange periodo_anterior
        tstzrange periodo_novo
        varchar usuario_db "default session_user"
        timestamptz data_hora "default now()"
    }

    usuario ||--o{ reserva : "usuario_id (RESTRICT)"
    sala ||--o{ reserva : "sala_id (RESTRICT)"
    sala ||--o{ sala_recurso : "sala_id (CASCADE)"
    recurso ||--o{ sala_recurso : "recurso_id (RESTRICT)"
    reserva ||--o{ log_reserva : "reserva_id (RESTRICT)"
```

## Justificativa de `ON DELETE`

| FK | Ação | Motivo |
|---|---|---|
| `sala_recurso.sala_id` | `CASCADE` | a linha só descreve "a sala X tem o recurso Y"; sem a sala ela não tem significado |
| `sala_recurso.recurso_id` | `RESTRICT` | não se apaga um recurso que ainda está associado a alguma sala |
| `reserva.usuario_id` | `RESTRICT` | o histórico de reservas não pode se perder; para tirar um usuário de uso, marca-se `ativo = false` |
| `reserva.sala_id` | `RESTRICT` | idem; para desativar uma sala, usa-se `ativa = false` |
| `log_reserva.reserva_id` | `RESTRICT` | a trilha de auditoria não pode ser apagada junto com a reserva |

## Justificativa da 3FN

**1FN: valores atômicos, sem grupos repetidos.** Cada coluna guarda um valor. Os recursos de uma sala não ficam em uma lista dentro de `sala`: viraram linhas em `sala_recurso`. O `periodo` (`tstzrange`) é um único valor do tipo intervalo.

**2FN: sem dependência parcial da chave.** Só `sala_recurso` tem chave composta (`sala_id`, `recurso_id`), e `quantidade` depende dos dois juntos. Nas demais tabelas a chave é um único campo (`id`).

**3FN: sem dependência transitiva.** Nenhum atributo não chave depende de outro atributo não chave.

| Tabela | Verificação |
|---|---|
| `usuario` | todos os atributos dependem só de `id`; `email` e `matricula` são chaves candidatas (UNIQUE) |
| `sala` | `nome`, `bloco`, `capacidade` e `ativa` dependem só de `id` |
| `recurso` | `nome` e `descricao` dependem só de `id` |
| `sala_recurso` | `quantidade` depende da chave inteira |
| `reserva` | guarda apenas `usuario_id` e `sala_id`; nome e capacidade vêm por JOIN |
| `log_reserva` | todos os atributos dependem só de `id`; a cópia de status e período é intencional, pois registra o valor no momento do evento |
