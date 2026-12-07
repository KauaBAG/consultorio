-- Tipos e tabelas

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE tipo_usuario AS ENUM ('ALUNO', 'PROFESSOR', 'FUNCIONARIO');
CREATE TYPE status_reserva AS ENUM ('ATIVA', 'CANCELADA', 'CONCLUIDA');
CREATE TYPE tipo_operacao AS ENUM ('CRIACAO', 'ALTERACAO', 'CANCELAMENTO');

CREATE DOMAIN d_email AS varchar(150)
    CHECK (VALUE ~* '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$');

CREATE TABLE usuario (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome varchar(120) NOT NULL,
    email d_email NOT NULL UNIQUE,
    tipo tipo_usuario NOT NULL,
    matricula varchar(20) NOT NULL UNIQUE,
    ativo boolean NOT NULL DEFAULT true,
    criado_em timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE sala (
    id          integer      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome        varchar(60)  NOT NULL UNIQUE,
    bloco       varchar(30),
    capacidade  smallint     NOT NULL CHECK (capacidade > 0),
    ativa       boolean      NOT NULL DEFAULT true
);

CREATE TABLE recurso (
    id          integer      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome        varchar(60)  NOT NULL UNIQUE,
    descricao   varchar(200)
);

CREATE TABLE sala_recurso (
    sala_id integer NOT NULL REFERENCES sala(id) ON DELETE CASCADE,
    recurso_id integer NOT NULL REFERENCES recurso(id) ON DELETE RESTRICT,
    quantidade smallint NOT NULL DEFAULT 1 CHECK (quantidade > 0 ),
    PRIMARY KEY (sala_id, recurso_id)
);

CREATE TABLE reserva (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id integer NOT NULL REFERENCES usuario(id)    ON DELETE RESTRICT,
    sala_id integer NOT NULL REFERENCES sala(id) ON DELETE RESTRICT,
    periodo            tstzrange       NOT NULL,
    num_participantes  smallint        NOT NULL CHECK (num_participantes > 0),
    finalidade         varchar(200),
    status             status_reserva  NOT NULL DEFAULT 'ATIVA',
    criada_em          timestamptz     NOT NULL DEFAULT now(),
    cancelada_em       timestamptz,

    CONSTRAINT ck_periodo_valido
        CHECK (NOT isempty(periodo) AND NOT lower_inf(periodo) AND NOT upper_inf(periodo)),

    CONSTRAINT ck_cancelamento
        CHECK ((status = 'CANCELADA') = (cancelada_em IS NOT NULL)),

    CONSTRAINT sem_conflito
        EXCLUDE USING gist (sala_id WITH =, periodo WITH &&)
        WHERE (status = 'ATIVA')
);

CREATE TABLE log_reserva (
    id                bigint          GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reserva_id        integer         NOT NULL REFERENCES reserva(id) ON DELETE RESTRICT,
    operacao          tipo_operacao   NOT NULL,
    status_anterior   status_reserva,
    status_novo       status_reserva  NOT NULL,
    periodo_anterior  tstzrange,
    periodo_novo      tstzrange,
    usuario_db        varchar(60)     NOT NULL DEFAULT session_user,
    data_hora         timestamptz     NOT NULL DEFAULT now()
);
