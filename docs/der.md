# DER e justificativa da 3FN

Os diagramas estão em Mermaid (o GitHub renderiza). Para exportar imagem, cole cada bloco em https://mermaid.live. A fonte de verdade das colunas é [sql/01_estrutura.sql](../sql/01_estrutura.sql).

## DER conceitual

Entidades e relacionamentos, sem tipos de dados.

```mermaid
erDiagram
    USUARIO ||--o{ RESERVA : faz
    SALA ||--o{ RESERVA : "e reservada em"
    SALA }o--o{ RECURSO : possui
    RESERVA ||--o{ LOG_RESERVA : "gera registro"
```

**Entidades e atributos principais**

- **USUARIO:** nome, e-mail, tipo (aluno, professor ou funcionário), matrícula, ativo.
- **SALA:** nome, bloco, capacidade, ativa.
- **RECURSO:** nome, descrição (projetor, computador, ar-condicionado e assim por diante).
- **RESERVA:** período, número de participantes, finalidade, status (ativa, cancelada ou concluída), data de criação e de cancelamento.
- **LOG_RESERVA:** operação (criação, alteração ou cancelamento), status e período anteriores e novos, usuário do banco, data e hora.

**Relacionamentos**

| Relacionamento | Cardinalidade | Leitura |
|---|---|---|
| USUARIO faz RESERVA | 1:N | um usuário faz zero ou várias reservas; cada reserva é de exatamente um usuário |
| SALA é reservada em RESERVA | 1:N | uma sala tem zero ou várias reservas; cada reserva é de exatamente uma sala |
| SALA possui RECURSO | N:N | uma sala tem vários recursos e um recurso está em várias salas; o relacionamento carrega o atributo **quantidade** |
| RESERVA gera LOG_RESERVA | 1:N | cada reserva tem vários registros de auditoria (criação, cancelamento e assim por diante) |

## DER lógico

Tabelas com tipos, chaves e restrições. O N:N virou a tabela associativa `sala_recurso`, com chave primária composta.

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

**Restrições que não aparecem no diagrama**

- `reserva.ck_periodo_valido`: o período não é vazio nem infinito nos dois extremos.
- `reserva.ck_cancelamento`: `(status = 'CANCELADA') = (cancelada_em IS NOT NULL)`, o status e a data de cancelamento andam juntos.
- `reserva.sem_conflito`: `EXCLUDE USING gist (sala_id WITH =, periodo WITH &&) WHERE (status = 'ATIVA')` (extensão `btree_gist`).
- Tipos próprios: ENUMs `tipo_usuario`, `status_reserva` e `tipo_operacao`; DOMAIN `d_email`.

## Justificativa de `ON DELETE`

| FK | Ação | Motivo |
|---|---|---|
| `sala_recurso.sala_id` | `CASCADE` | a linha só descreve "a sala X tem o recurso Y"; sem a sala ela não tem significado, então some junto |
| `sala_recurso.recurso_id` | `RESTRICT` | não se apaga um recurso que ainda está associado a alguma sala |
| `reserva.usuario_id` | `RESTRICT` | o histórico de reservas não pode se perder; para tirar um usuário de uso, marca-se `ativo = false` |
| `reserva.sala_id` | `RESTRICT` | idem; para desativar uma sala, usa-se `ativa = false` |
| `log_reserva.reserva_id` | `RESTRICT` | a trilha de auditoria não pode ser apagada por apagar a reserva |

## Justificativa da 3FN

**1FN: valores atômicos, sem grupos repetidos.** Cada coluna guarda um valor. Os recursos de uma sala não ficam em uma lista dentro de `sala`: viraram linhas em `sala_recurso`. O `periodo` (`tstzrange`) é um único valor do tipo intervalo, tratado de forma atômica pelo banco e usado pelo operador `&&` do `EXCLUDE`.

**2FN: sem dependência parcial da chave.** Só `sala_recurso` tem chave composta (`sala_id`, `recurso_id`), e seu único atributo não chave, `quantidade`, depende dos dois juntos: a quantidade de computadores *naquela sala*. Nas demais tabelas a chave é um único campo (`id`), então não há dependência parcial.

**3FN: sem dependência transitiva.** Nenhum atributo não chave depende de outro atributo não chave.

| Tabela | Verificação |
|---|---|
| `usuario` | `nome`, `email`, `tipo`, `matricula`, `ativo` e `criado_em` dependem só de `id`. `email` e `matricula` são chaves candidatas (UNIQUE), não dependências transitivas. |
| `sala` | `nome`, `bloco`, `capacidade` e `ativa` dependem só de `id`. |
| `recurso` | `nome` e `descricao` dependem só de `id`. |
| `sala_recurso` | `quantidade` depende da chave inteira. |
| `reserva` | guarda apenas `usuario_id` e `sala_id`. Nome do usuário, nome e capacidade da sala **não** são repetidos aqui; são obtidos por JOIN (como nas views). |
| `log_reserva` | cada linha descreve um evento, identificado por `id`, e depende só dele. |

**Dados derivados não são armazenados em tabela.** O percentual de ocupação (`taxa_ocupacao`), as horas reservadas e a duração de uma reserva são calculados nas views e na materialized view `mv_ocupacao_mensal`, não em colunas das tabelas base. Assim não há redundância a manter sincronizada.

## Pontos que o professor pode questionar

- **`status` e `cancelada_em` são redundantes?** Não são dependência transitiva: `cancelada_em` é um fato próprio (quando ocorreu o cancelamento). O CHECK `ck_cancelamento` garante que os dois andam juntos.
- **`log_reserva` repete status e período da reserva.** É redundância **intencional** e correta para auditoria: o log guarda o valor *no momento do evento*. Se ele só apontasse para a reserva, o valor antigo se perderia quando a reserva mudasse.
- **Por que `tipo` é ENUM e não uma tabela `tipo_usuario`?** O conjunto é pequeno, fixo e sem atributos próprios. O ENUM dá validação declarativa sem JOIN extra. Se os tipos ganhassem atributos (por exemplo um limite de reservas por tipo), a tabela separada passaria a ser a melhor escolha.
- **Por que `capacidade` fica em `sala` e a validação no trigger?** `capacidade` é atributo da sala (3FN). A regra "participantes ≤ capacidade" cruza duas tabelas, por isso não cabe em CHECK e fica em `fn_regra_reserva`.
