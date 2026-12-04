# Aqui ficam as configurações do projeto.
# Os valores vêm do arquivo .env (assim a senha não vai pro GitHub).
import os
from dotenv import load_dotenv

# Lê o arquivo .env e carrega as variáveis
load_dotenv()

# Dados de conexão com o Postgres (o segundo valor é o padrão se não estiver no .env)
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "localhost"),
    "port": os.getenv("DB_PORT", "5432"),
    "dbname": os.getenv("DB_NAME", "consultorio"),
    "user": os.getenv("DB_USER", "postgres"),
    "password": os.getenv("DB_PASSWORD", ""),
}

# Porta do servidor web
APP_PORT = int(os.getenv("APP_PORT", "5000"))
