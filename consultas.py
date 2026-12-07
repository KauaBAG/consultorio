# Este arquivo é a "ponte" entre o servidor (app.py) e o banco.
# Cada função aqui vai ser preenchida depois com a consulta SQL certa.
# Por enquanto só está definido O QUE cada uma recebe e O QUE ela devolve,
# assim o app.py e a página já podem ser ligados sem esperar o SQL ficar pronto.
#
# Regras para escrever o SQL depois:
#   - usar db.consultar(sql, params) para SELECT
#   - usar db.consultar(sql, params, salvar=True) quando for chamar uma function
#     que grava dados (criar_reserva / cancelar_reserva)
#   - nunca validar conflito, capacidade ou limite aqui: quem faz isso é o banco
#   - o nome das chaves dos dicionários devolvidos precisa ser exatamente o
#     que está escrito em cada docstring (a página depende desses nomes)

import db  # noqa: F401  (vai ser usado quando o SQL for escrito)


def listar_salas():
    """
    Lista as salas para o <select> da página.
    Devolve: [{"id": 1, "nome": "101", "capacidade": 30}, ...]
    """
    return db.consultar(
        "SELECT id, nome, capacidade FROM v_salas ORDER BY id"
    )


def listar_usuarios():
    """
    Lista os usuários para escolher quem está reservando.
    Devolve: [{"id": 1, "nome": "Ana"}, ...]
    """
    return db.consultar(
        "SELECT id, nome FROM v_usuarios ORDER BY nome"
    )


def agenda_dia(sala_id, dia):
    """
    Funcionalidade 1: agenda de uma sala em um dia (consulta a view v_agenda_dia).
    Recebe: sala_id (int) e dia (datetime.date).
    Devolve, ordenado por horário:
        [{"inicio": datetime, "fim": datetime, "usuario": "Ana", "status": "ATIVA"}, ...]
    """
    return db.consultar(
        """
        SELECT inicio, fim, usuario, status
          FROM v_agenda_dia
         WHERE sala_id = %s
           AND inicio >= %s::date
           AND inicio <  %s::date + 1
         ORDER BY inicio
        """,
        (sala_id, dia, dia),
    )


def criar_reserva(usuario_id, sala_id, inicio, fim, num_participantes, finalidade):
    """
    Funcionalidade 2: cria a reserva chamando a function criar_reserva do banco.
    Recebe: usuario_id (int), sala_id (int), inicio e fim (datetime),
            num_participantes (int) e finalidade (texto ou None).
    Devolve: o id (int) da reserva criada.
    Se o banco recusar (conflito, capacidade, limite...), ele mesmo levanta o
    erro com RAISE EXCEPTION e o app.py repassa a mensagem para a página.
    """
    linhas = db.consultar(
        "SELECT criar_reserva(%s, %s, %s, %s, %s, %s) AS id",
        (usuario_id, sala_id, inicio, fim, num_participantes, finalidade),
        salvar=True,
    )
    return linhas[0]["id"]


def cancelar_reserva(reserva_id, usuario_id):
    """
    Funcionalidade 3: cancela a reserva chamando a function cancelar_reserva do banco.
    Recebe: reserva_id (int) e usuario_id (int, quem está cancelando).
    Não devolve nada; se o banco recusar, ele levanta o erro.
    """
    db.consultar(
        "SELECT cancelar_reserva(%s, %s)",
        (reserva_id, usuario_id),
        salvar=True,
    )


def reservas_do_usuario(usuario_id):
    """
    Lista as reservas de um usuário (consulta a view v_reservas_usuario).
    Recebe: usuario_id (int).
    Devolve, da mais nova para a mais antiga:
        [{"id": 7, "sala": "101", "inicio": datetime, "fim": datetime,
          "status": "ATIVA", "finalidade": "Estudo em grupo"}, ...]
    """
    return db.consultar(
        """
        SELECT reserva_id AS id, sala, inicio, fim, status, finalidade
          FROM v_reservas_usuario
         WHERE usuario_id = %s
         ORDER BY inicio DESC
        """,
        (usuario_id,),
    )


def ocupacao_mensal(mes):
    """
    Funcionalidade 4: relatório de ocupação por sala no mês
    (consulta a materialized view de ocupação mensal).
    Recebe: mes (datetime.date, sempre o dia 1 do mês).
    Devolve: [{"sala": "101", "total_reservas": 42,
               "horas_reservadas": 96.5, "taxa_ocupacao": 38.2}, ...]
    taxa_ocupacao em porcentagem (0 a 100).
    """
    db.consultar("SELECT atualizar_ocupacao()", salvar=True)
    return db.consultar(
        """
        SELECT sala, total_reservas, horas_reservadas, taxa_ocupacao
          FROM mv_ocupacao_mensal
         WHERE mes = %s
         ORDER BY taxa_ocupacao DESC, sala
        """,
        (mes,),
    )
