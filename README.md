# Consultório

Trabalho da faculdade: backend em Python (Flask) ligado a um banco PostgreSQL, que entrega os dados para uma página HTML/CSS/JS.

## Como rodar

1. Instale as dependências:
   ```
   pip install -r requirements.txt
   ```
2. Copie `.env.example` para `.env` e preencha com os dados do seu Postgres.
3. Inicie o servidor:
   ```
   python app.py
   ```
4. Abra `http://localhost:5000`. Outros computadores da rede acessam por `http://IP-DO-SEU-PC:5000`.

## Estrutura

- `app.py` – servidor e rotas da API
- `db.py` – conexão e funções de consulta ao banco
- `config.py` – configurações (lidas do `.env`)
- `static/` – página (HTML, CSS e JS)
