# Servidor principal: recebe os pedidos da página e responde com dados do banco.
# Para rodar:  python app.py
from flask import Flask, jsonify, send_from_directory

import db
from config import APP_PORT

# static_folder é onde ficam o HTML, CSS e JS
app = Flask(__name__, static_folder="static", static_url_path="/static")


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


# Modelo de como criar uma rota nova (descomente e adapte quando as tabelas existirem):
#
# @app.route("/api/pacientes")
# def listar_pacientes():
#     linhas = db.consultar("SELECT id, nome FROM pacientes ORDER BY nome")
#     return jsonify(linhas)
#
# @app.route("/api/pacientes/<int:id>")
# def buscar_paciente(id):
#     linhas = db.consultar("SELECT * FROM pacientes WHERE id = %s", (id,))
#     if not linhas:
#         return jsonify({"erro": "Paciente não encontrado"}), 404
#     return jsonify(linhas[0])


if __name__ == "__main__":
    # host 0.0.0.0 deixa outros computadores da mesma rede acessarem
    # (ex.: http://IP-DO-SEU-PC:5000)
    app.run(host="0.0.0.0", port=APP_PORT, debug=True)
