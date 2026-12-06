# Este arquivo cuida só da conexão com o banco.
# Todas as consultas SQL passam pelas funções daqui.
import psycopg2
from psycopg2.extras import RealDictCursor

from config import DB_CONFIG


def get_connection():
    """Abre uma conexão nova com o Postgres."""
    return psycopg2.connect(**DB_CONFIG)


def consultar(sql, params=None, salvar=False):
    """
    Roda um SELECT e devolve uma lista de dicionários.
    Exemplo de retorno: [{"id": 1, "nome": "Maria"}, {"id": 2, "nome": "João"}]

    Use %s no SQL para passar valores (em vez de colar texto na mão):
        consultar("SELECT * FROM pacientes WHERE id = %s", (5,))

    salvar=True serve para quando o SELECT chama uma function que grava dados
    (ex.: SELECT criar_reserva(...)). Aí a alteração é confirmada (commit) no fim.
    """
    conn = get_connection()
    try:
        # RealDictCursor faz cada linha vir como dicionário (fica fácil de virar JSON)
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(sql, params)
            linhas = cur.fetchall()
        if salvar:
            conn.commit()  # confirma o que a function gravou
        return linhas
    except Exception:
        conn.rollback()  # deu erro? desfaz tudo
        raise
    finally:
        # Sempre fecha a conexão, mesmo se der erro
        conn.close()


def executar(sql, params=None):
    """
    Roda um INSERT, UPDATE ou DELETE e salva (commit) a alteração.
    Devolve quantas linhas foram afetadas.
    """
    conn = get_connection()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            afetadas = cur.rowcount
        conn.commit()  # confirma a alteração no banco
        return afetadas
    except Exception:
        conn.rollback()  # se deu erro, desfaz tudo
        raise
    finally:
        conn.close()
