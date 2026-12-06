// Aqui ficam as funções que conversam com o servidor Python (app.py).
// As páginas não usam fetch direto: chamam as funções daqui.
// Se o servidor responder com erro, a função lança um Error com a mensagem
// que veio do banco, e a página só precisa mostrar o erro.message.

async function pedir(url, opcoes) {
  let resposta;
  try {
    resposta = await fetch(url, opcoes);
  } catch {
    // servidor desligado ou sem rede
    throw new Error("Não foi possível falar com o servidor.");
  }

  // o servidor sempre responde JSON; se não vier, usamos um objeto vazio
  const dados = await resposta.json().catch(() => ({}));

  if (!resposta.ok) {
    throw new Error(dados.erro || "Algo deu errado. Tente de novo.");
  }
  return dados;
}

function enviarJson(dados) {
  return {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(dados),
  };
}

// [{ id, nome, capacidade }]
export function listarSalas() {
  return pedir("/api/salas");
}

// [{ id, nome }]
export function listarUsuarios() {
  return pedir("/api/usuarios");
}

// [{ inicio, fim, usuario, status }]   (data no formato AAAA-MM-DD)
export function listarAgenda(salaId, data) {
  const params = new URLSearchParams({ sala_id: salaId, data });
  return pedir(`/api/agenda?${params}`);
}

// dados: { usuario_id, sala_id, inicio, fim, num_participantes, finalidade }
// devolve { id, mensagem }
export function criarReserva(dados) {
  return pedir("/api/reservas", enviarJson(dados));
}

// devolve { mensagem }
export function cancelarReserva(reservaId, usuarioId) {
  return pedir(`/api/reservas/${reservaId}/cancelar`, enviarJson({ usuario_id: usuarioId }));
}

// [{ id, sala, inicio, fim, status, finalidade }]
export function listarReservasUsuario(usuarioId) {
  return pedir(`/api/usuarios/${usuarioId}/reservas`);
}

// mes no formato AAAA-MM
// [{ sala, total_reservas, horas_reservadas, taxa_ocupacao }]
export function obterOcupacao(mes) {
  return pedir(`/api/ocupacao?mes=${mes}`);
}
