-- dados de teste

BEGIN;

SET LOCAL TIME ZONE 'America/Sao_Paulo';

INSERT INTO usuario (nome, email, tipo, matricula) VALUES
  ('Ana Beatriz', 'ana.beatriz@exemplo.com', 'PROFESSOR', '20210001'),
  ('Jose Carlos', 'jose.carlos@exemplo.com', 'PROFESSOR', '20210002'),
  ('Antonio Josias', 'antonio.josias@exemplo.com', 'PROFESSOR', '20210003'),
  ('Thays Thaynara', 'thays.thaynara@exemplo.com', 'PROFESSOR', '20210004'),
  ('Matheus Matias', 'matheus.matias@exemplo.com', 'PROFESSOR', '20210005');


INSERT INTO sala (nome, bloco, capacidade) VALUES 
  ('Lab 01', 'Bloco A', 25),
  ('CI 01', 'Bloco A', 20),
  ('CI 02', 'Bloco A', 30),
  ('CI 03', 'Bloco A', 25),
  ('Lab 02', 'Bloco B', 25),
  ('CI 101', 'Bloco B', 30),
  ('CI 102', 'Bloco B', 25),
  ('CI 103', 'Bloco B', 25),
  ('Lab 03', 'Bloco C', 20),
  ('CI 201', 'Bloco C', 30),
  ('CI 202', 'Bloco C', 25),
  ('CI 203', 'Bloco C', 25),
  ('Lab 04', 'Bloco D', 20),
  ('CI 301', 'Bloco D', 30),
  ('CI 302', 'Bloco D', 25),
  ('CI 303', 'Bloco D', 20);

INSERT INTO recurso (nome, descricao) VALUES 
  ('Projetor', 'Projeta coisas'),
  ('Ar-condicionado', 'Condiciona os ares'),
  ('Componentes Eletricos', 'Eletrifica a composicao'),
  ('Computador', 'Computa a dor');

INSERT INTO sala_recurso (sala_id, recurso_id, quantidade)
SELECT s.id, r.id, v.quantidade
FROM (VALUES
    ('Lab 01', 'Projetor',        1),
    ('Lab 01', 'Computador',     25),
    ('Lab 01', 'Ar-condicionado', 2),
    ('Lab 02', 'Projetor',        1),
    ('Lab 02', 'Computador',     25),
    ('Lab 02', 'Ar-condicionado', 2),
    ('Lab 03', 'Projetor',        1),
    ('Lab 03', 'Computador',     20),
    ('Lab 03', 'Ar-condicionado', 2),
    ('Lab 03', 'Componentes Eletricos', 15),
    ('Lab 04', 'Projetor',        1),
    ('Lab 04', 'Computador',     20),
    ('Lab 04', 'Ar-condicionado', 2),
    ('Lab 04', 'Componentes Eletricos', 15),
    ('CI 01',  'Projetor',        1),
    ('CI 01',  'Ar-condicionado', 1),
    ('CI 02',  'Projetor',        1),
    ('CI 02',  'Ar-condicionado', 1),
    ('CI 03',  'Projetor',        1),
    ('CI 03',  'Ar-condicionado', 1),
    ('CI 101', 'Projetor',        1),
    ('CI 101', 'Ar-condicionado', 1),
    ('CI 102', 'Projetor',        1),
    ('CI 102', 'Ar-condicionado', 1),
    ('CI 103', 'Projetor',        1),
    ('CI 103', 'Ar-condicionado', 1),
    ('CI 201', 'Projetor',        1),
    ('CI 201', 'Ar-condicionado', 1),
    ('CI 202', 'Projetor',        1),
    ('CI 202', 'Ar-condicionado', 1),
    ('CI 203', 'Projetor',        1),
    ('CI 203', 'Ar-condicionado', 1),
    ('CI 301', 'Projetor',        1),
    ('CI 301', 'Ar-condicionado', 1),
    ('CI 302', 'Projetor',        1),
    ('CI 302', 'Ar-condicionado', 1),
    ('CI 303', 'Projetor',        1),
    ('CI 303', 'Ar-condicionado', 1)
) AS v(sala, recurso, quantidade)
LEFT JOIN sala s    ON s.nome = v.sala
LEFT JOIN recurso r ON r.nome = v.recurso;

INSERT INTO reserva (usuario_id, sala_id, periodo, num_participantes, finalidade, status, cancelada_em)
SELECT u.id, s.id, tstzrange(current_date + v.dia + v.inicio, current_date + v.dia + v.fim),
        v.participantes, v.finalidade, v.status::status_reserva, CASE WHEN v.status = 'CANCELADA' THEN now() END
FROM (VALUES
  ('ana.beatriz@exemplo.com', 'Lab 01', -3, time '08:00', time '10:00', 20, 'Aula de BD', 'CONCLUIDA'),
  ('ana.beatriz@exemplo.com', 'Lab 01', -10, time '08:00', time '12:00', 22, 'Aula de BD', 'CONCLUIDA'),
  ('ana.beatriz@exemplo.com', 'Lab 01', -17, time '08:00', time '10:00', 18, 'Aula de BD', 'CONCLUIDA'),
  ('ana.beatriz@exemplo.com', 'Lab 04', -40, time '14:00', time '16:00', 18, 'Aula de campo', 'CONCLUIDA'),
  ('jose.carlos@exemplo.com', 'Lab 01', -2, time '10:00', time '12:00', 12, 'Monitoria', 'CONCLUIDA'),
  ('jose.carlos@exemplo.com', 'CI 01', -5, time '14:00', time '16:00', 15, 'Reuniao de grupo', 'CONCLUIDA'),
  ('antonio.josias@exemplo.com', 'CI 02', -4, time '08:00', time '11:00', 25, 'Seminario', 'CONCLUIDA'),
  ('antonio.josias@exemplo.com', 'CI 02', -12, time '14:00', time '17:00', 28, 'Seminario', 'CONCLUIDA'),
  ('thays.thaynara@exemplo.com', 'Lab 02', -1, time '13:00', time '17:00', 20, 'Aula pratica', 'CONCLUIDA'),
  ('thays.thaynara@exemplo.com', 'Lab 02', -9, time '08:00', time '12:00', 22, 'Aula pratica', 'CONCLUIDA'),
  ('thays.thaynara@exemplo.com', 'CI 101', -20, time '10:00', time '12:00', 25, 'Prova', 'CONCLUIDA'),
  ('matheus.matias@exemplo.com', 'CI 302', -6, time '16:00', time '18:00', 10, 'Estudo em grupo', 'CONCLUIDA'),
  ('matheus.matias@exemplo.com', 'Lab 03', -15, time '09:00', time '11:00', 15, 'Projeto', 'CONCLUIDA'),
  ('matheus.matias@exemplo.com', 'CI 201', -25, time '14:00', time '16:00', 20, 'Palestra', 'CONCLUIDA'),
  ('jose.carlos@exemplo.com', 'CI 01', -1, time '14:00', time '16:00', 10, 'Monitoria', 'CANCELADA'),
  ('antonio.josias@exemplo.com', 'CI 103', -7, time '08:00', time '10:00', 20, 'Aula de reposicao', 'CANCELADA'),
  ('thays.thaynara@exemplo.com', 'CI 202', 2, time '14:00', time '16:00', 15, 'Reuniao', 'CANCELADA'),
  ('ana.beatriz@exemplo.com', 'Lab 01', 1, time '08:00', time '10:00', 15, 'Prova', 'ATIVA'),
  ('ana.beatriz@exemplo.com', 'Lab 01', 1, time '10:00', time '12:00', 20, 'Aula de BD', 'ATIVA'),
  ('jose.carlos@exemplo.com', 'CI 01', 2, time '08:00', time '10:00', 10, 'Monitoria', 'ATIVA'),
  ('jose.carlos@exemplo.com', 'CI 02', 3, time '14:00', time '16:00', 25, 'Reuniao de departamento', 'ATIVA'),
  ('antonio.josias@exemplo.com', 'CI 03', 1, time '14:00', time '16:00', 20, 'Seminario', 'ATIVA'),
  ('antonio.josias@exemplo.com', 'CI 03', 2, time '14:00', time '16:00', 20, 'Seminario', 'ATIVA'),
  ('antonio.josias@exemplo.com', 'CI 03', 4, time '14:00', time '16:00', 20, 'Seminario', 'ATIVA'),
  ('thays.thaynara@exemplo.com', 'Lab 02', 1, time '13:00', time '15:00', 20, 'Aula pratica', 'ATIVA'),
  ('thays.thaynara@exemplo.com', 'CI 101', 5, time '10:00', time '12:00', 25, 'Prova', 'ATIVA'),
  ('matheus.matias@exemplo.com', 'CI 202', 2, time '14:00', time '16:00', 15, 'Estudo em grupo', 'ATIVA'),
  ('matheus.matias@exemplo.com', 'Lab 03', 3, time '09:00', time '11:00', 15, 'Projeto', 'ATIVA')
) AS v(email, sala, dia, inicio, fim, participantes, finalidade, status)
LEFT JOIN usuario u ON u.email = v.email
LEFT JOIN sala s ON s.nome = v.sala;

REFRESH MATERIALIZED VIEW mv_ocupacao_mensal;

COMMIT;
