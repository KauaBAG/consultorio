# Servidor principal: recebe os pedidos da página e responde com dados do banco.
# Para rodar:  python app.py
#
# Aqui ficam só as rotas (os "endereços" que o JavaScript chama com fetch).
# Cada rota pega os dados do pedido, chama uma função de consultas.py e devolve JSON.
# As consultas SQL ficam em consultas.py, e as regras de negócio ficam no banco.
from datetime import date, datetime
from decimal import Decimal

import psycopg2
from flask import Flask, jsonify, request, send_from_directory
from flask.json.provider import DefaultJSONProvider
from psycopg2.extras import Range

import consultas
import db
from config import APP_PORT


# ---------- Conversão de dados para JSON ----------

class ProvedorJSON(DefaultJSONProvider):
    """Ensina o Flask a transformar tipos do Postgres em JSON que o JavaScript entende."""

    @staticmethod
    def default(objeto):
        # datas e horas viram texto ISO, ex.: "2026-12-04T08:00:00-03:00"
        # (o JavaScript lê isso direto com new Date(...))
        if isinstance(objeto, (datetime, date)):
            return objeto.isoformat()
        # numeric do Postgres vira número normal
        if isinstance(objeto, Decimal):
            return float(objeto)
        # um tstzrange vira {"inicio": ..., "fim": ...}
        if isinstance(objeto, Range):
            return {"inicio": objeto.lower, "fim": objeto.upper}
        return DefaultJSONProvider.default(objeto)


# static_folder é onde ficam o HTML, CSS e JS
app = Flask(__name__, static_folder="static", static_url_path="")
app.json = ProvedorJSON(app)


# ---------- Funções de apoio para ler o que a página mandou ----------
# Aqui só conferimos se o dado veio no formato certo (número, data...).
# Regra de negócio (conflito, capacidade, limite) NÃO é checada aqui: é o banco que faz.

class PedidoInvalido(Exception):
    """Usada quando a página mandou algum dado faltando ou no formato errado."""

def ler_inteiro(valor, nome):
    try:
        return int(valor)
    except (TypeError, ValueError):
        raise PedidoInvalido(f"O campo '{nome}' precisa ser um número.")


def ler_data(valor, nome):
    """Aceita texto no formato AAAA-MM-DD (é o que o <input type=date> manda)."""
    try:
        return date.fromisoformat(valor)
    except (TypeError, ValueError):
        raise PedidoInvalido(f"O campo '{nome}' precisa ser uma data no formato AAAA-MM-DD.")


def ler_mes(valor, nome):
    """Aceita AAAA-MM (é o que o <input type=month> manda) e devolve o dia 1 desse mês."""
    try:
        return date.fromisoformat(f"{valor}-01")
    except (TypeError, ValueError):
        raise PedidoInvalido(f"O campo '{nome}' precisa ser um mês no formato AAAA-MM.")


def ler_data_hora(valor, nome):
    """Aceita data e hora no formato ISO, ex.: 2026-12-04T08:00 ou 2026-12-04T08:00:00-03:00."""
    try:
        return datetime.fromisoformat(valor.replace("Z", "+00:00"))
    except (AttributeError, TypeError, ValueError):
        raise PedidoInvalido(f"O campo '{nome}' precisa ser uma data e hora válida.")


def corpo_json():
    """Pega o JSON enviado no POST (ou um dicionário vazio se não veio nada)."""
    return request.get_json(silent=True) or {}


# ---------- Tratamento de erros ----------
# Toda resposta de erro tem o formato {"erro": "mensagem"}.
# A página só mostra essa mensagem na tela.

def resposta_erro(mensagem, codigo):
    return jsonify({"erro": mensagem}), codigo


@app.errorhandler(PedidoInvalido)
def tratar_pedido_invalido(erro):
    return resposta_erro(str(erro), 400)


@app.errorhandler(NotImplementedError)
def tratar_nao_implementado(erro):
    # Aparece enquanto o SQL de alguma consulta ainda não foi escrito
    return resposta_erro(str(erro), 501)


@app.errorhandler(psycopg2.Error)
def tratar_erro_do_banco(erro):
    # Banco fora do ar ou senha errada no .env
    if isinstance(erro, psycopg2.OperationalError):
        return resposta_erro("Não foi possível conectar ao banco de dados.", 503)

    mensagem = erro.diag.message_primary or str(erro)

    # P0001 = RAISE EXCEPTION escrito por nós nas functions e triggers.
    # A mensagem já está pronta para o usuário, então só repassamos.
    if erro.pgcode == "P0001":
        return resposta_erro(mensagem, 422)

    # 23xxx = constraint do banco (ex.: 23P01 é o EXCLUDE de horário conflitante)
    if erro.pgcode and erro.pgcode.startswith("23"):
        return resposta_erro(mensagem, 409)

    # Qualquer outro erro: guarda no terminal e mostra algo genérico
    app.logger.exception("Erro inesperado no banco")
    return resposta_erro("Erro inesperado no banco de dados.", 500)


# ---------- Página ----------

@app.route("/")
def pagina_inicial():
    """Entrega a página principal (static/index.html)."""
    return send_from_directory("static", "index.html")


# ---------- API (a página usa essas rotas via fetch) ----------

@app.route("/api/status")
def status():
    """Testa se o servidor e o banco estão funcionando."""
    try:
        db.consultar("SELECT 1")
        return jsonify({"servidor": "ok", "banco": "ok"})
    except Exception as erro:
        # 500 = erro no servidor
        return jsonify({"servidor": "ok", "banco": "erro", "detalhe": str(erro)}), 500


@app.route("/api/salas")
def api_salas():
    """Salas para preencher o <select>. Resposta: [{id, nome, capacidade}]"""
    return jsonify(consultas.listar_salas())


@app.route("/api/usuarios")
def api_usuarios():
    """Usuários para escolher quem reserva. Resposta: [{id, nome}]"""
    return jsonify(consultas.listar_usuarios())


@app.route("/api/agenda")
def api_agenda():
    """
    Funcionalidade 1: agenda de uma sala em um dia.
    Exemplo: /api/agenda?sala_id=1&data=2026-12-04
    Resposta: [{inicio, fim, usuario, status}]
    """
    sala_id = ler_inteiro(request.args.get("sala_id"), "sala_id")
    dia = ler_data(request.args.get("data"), "data")
    return jsonify(consultas.agenda_dia(sala_id, dia))


@app.route("/api/reservas", methods=["POST"])
def api_criar_reserva():
    """
    Funcionalidade 2: criar reserva.
    Corpo (JSON): {usuario_id, sala_id, inicio, fim, num_participantes, finalidade}
    Resposta: {id, mensagem}
    """
    dados = corpo_json()
    novo_id = consultas.criar_reserva(
        usuario_id=ler_inteiro(dados.get("usuario_id"), "usuario_id"),
        sala_id=ler_inteiro(dados.get("sala_id"), "sala_id"),
        inicio=ler_data_hora(dados.get("inicio"), "inicio"),
        fim=ler_data_hora(dados.get("fim"), "fim"),
        num_participantes=ler_inteiro(dados.get("num_participantes"), "num_participantes"),
        finalidade=dados.get("finalidade") or None,
    )
    return jsonify({"id": novo_id, "mensagem": "Reserva criada com sucesso."}), 201


@app.route("/api/reservas/<int:reserva_id>/cancelar", methods=["POST"])
def api_cancelar_reserva(reserva_id):
    """
    Funcionalidade 3: cancelar reserva.
    Corpo (JSON): {usuario_id}
    Resposta: {mensagem}
    """
    dados = corpo_json()
    usuario_id = ler_inteiro(dados.get("usuario_id"), "usuario_id")
    consultas.cancelar_reserva(reserva_id, usuario_id)
    return jsonify({"mensagem": "Reserva cancelada."})


@app.route("/api/usuarios/<int:usuario_id>/reservas")
def api_reservas_do_usuario(usuario_id):
    """Reservas de um usuário (página "Minhas reservas"). Resposta: [{id, sala, inicio, fim, status, finalidade}]"""
    return jsonify(consultas.reservas_do_usuario(usuario_id))


@app.route("/api/ocupacao")
def api_ocupacao():
    """
    Funcionalidade 4: ocupação por sala em um mês.
    Exemplo: /api/ocupacao?mes=2026-12
    Resposta: [{sala, total_reservas, horas_reservadas, taxa_ocupacao}]
    """
    mes = ler_mes(request.args.get("mes"), "mes")
    return jsonify(consultas.ocupacao_mensal(mes))


if __name__ == "__main__":
    # host 0.0.0.0 deixa outros computadores da mesma rede acessarem
    # (ex.: http://IP-DO-SEU-PC:5000)
    app.run(host="0.0.0.0", port=APP_PORT, debug=True)
