import {hoje, formatarHora} from "./format.js"

const esperar = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

const usuarios = [
  {id: 1, nome: "Ana Beatriz"},
  {id: 2, nome: "Jose Carlos"},
  {id: 3, nome: "Antonio Josias"},
  {id: 4, nome: "Thays Thaynara"},
  {id: 5, nome: "Matheus Matias"},
]

let proximoId = 7;

export async function listarUsuarios() {
  await esperar(300);
  return usuarios;
}

export async function criarReserva(dados) {
  await esperar(300);

  const salaId = Number(dados.sala_id);
  const inicio = new Date(dados.inicio);
  const fim = new Date(dados.fim);

  const conflito = reservas.find((r) =>
    r.sala_id === salaId &&
    r.status === "ATIVA" &&
    new Date(r.inicio) < fim &&
    inicio < new Date(r.fim)
  );
  if(conflito) {
    throw new Error(`Conflito de horário: a sala já está reservada entre ${formatarHora(conflito.inicio)} e ${formatarHora(conflito.fim)}.`);
  }

  const usuario = usuarios.find((u) => u.id === Number(dados.usuario_id));
  const nova = {
    id: proximoId,
    sala_id: salaId,
    usuario_id: usuario.id,
    usuario: usuario.nome,
    inicio: dados.inicio,
    fim: dados.fim,
    num_participantes: Number(dados.num_participantes),
    finalidade: dados.finalidade,
    status: "ATIVA"
  };
  proximoId++;
  reservas.push(nova);

  return {id: nova.id, mensagem: "Reserva criada com sucesso."}
}

const salas = [
  {id: 1, nome: "Lab 01", capacidade: 25},
  {id: 2, nome: "CI 01", capacidade: 20},
  {id: 3, nome: "CI 02", capacidade: 30},
  {id: 4, nome: "CI 03", capacidade: 25},
  {id: 5, nome: "Lab 02", capacidade: 25},
  {id: 6, nome: "CI 101", capacidade: 20},
  {id: 7, nome: "CI 102", capacidade: 30},
  {id: 8, nome: "CI 103", capacidade: 25},
  {id: 9, nome: "Lab 03", capacidade: 25},
  {id: 10, nome: "CI 201", capacidade: 20},
  {id: 11, nome: "CI 202", capacidade: 30},
  {id: 12, nome: "CI 203", capacidade: 25},
  {id: 13, nome: "Lab 04", capacidade: 25},
  {id: 14, nome: "CI 301", capacidade: 20},
  {id: 15, nome: "CI 302", capacidade: 30},
  {id: 16, nome: "CI 303", capacidade: 25},
]

const dia = hoje();
const reservas = [
  {id: 1, sala_id: 1, usuario_id: 1, usuario: "Ana Beatriz", finalidade: "Aula de Banco de Dados",
        inicio: `${dia}T08:00:00-03:00`, fim: `${dia}T10:00:00-03:00`, status: "ATIVA"},
  {id: 2, sala_id: 1, usuario_id: 2, usuario: "Jose Carlos", finalidade: "Monitoria",
        inicio: `${dia}T10:00:00-03:00`, fim: `${dia}T12:00:00-03:00`, status: "ATIVA"},
  {id: 3, sala_id: 4, usuario_id: 3, usuario: "Antonio Josias", finalidade: "Reunião de grupo",
        inicio: `${dia}T14:00:00-03:00`, fim: `${dia}T16:00:00-03:00`, status: "CANCELADA"},
  {id: 4, sala_id: 3, usuario_id: 1, usuario: "Ana Beatriz", finalidade: "Defesa de TCC",
        inicio: `${dia}T08:00:00-03:00`, fim: `${dia}T10:00:00-03:00`, status: "ATIVA"},
  {id: 5, sala_id: 5, usuario_id: 4, usuario: "Thays Thaynara", finalidade: "Prova de Cálculo",
        inicio: `${dia}T08:00:00-03:00`, fim: `${dia}T10:00:00-03:00`, status: "ATIVA"},
  {id: 6, sala_id: 15, usuario_id: 5, usuario: "Matheus Matias", finalidade: "Estudo em grupo",
        inicio: `${dia}T08:00:00-03:00`, fim: `${dia}T10:00:00-03:00`, status: "CONCLUIDA"},
]

export async function listarSalas() {
  await esperar(300);
  return salas;
}

export async function listarAgenda(salaId, data) {
  await esperar(300);
  //lista baseado no id e na data escolhida na consulta
  return reservas.filter((r) => r.sala_id === Number(salaId) && r.inicio.startsWith(data));
}
export async function listarReservasUsuario(usuarioId) {
  await esperar(300);
  return reservas
    .filter((r) => r.usuario_id === Number(usuarioId))
    .sort((a, b) => new Date(b.inicio) - new Date(a.inicio))
    .map((r) => ({
      id: r.id,
      sala: salas.find((s) => s.id === r.sala_id).nome,
      inicio: r.inicio,
      fim: r.fim,
      status: r.status,
      finalidade: r.finalidade,
    }));
}

// No sistema real essas regras ficam no banco; aqui o mock só imita as mensagens.
export async function cancelarReserva(reservaId, usuarioId) {
  await esperar(300);
  const reserva = reservas.find((r) => r.id === Number(reservaId));
  if (!reserva) {
    throw new Error("Reserva não encontrada.");
  }
  if (reserva.usuario_id !== Number(usuarioId)) {
    throw new Error("Apenas quem criou a reserva pode cancelá-la.");
  }
  if (reserva.status !== "ATIVA") {
    throw new Error("Só é possível cancelar reservas com status ATIVA.");
  }
  reserva.status = "CANCELADA";
  return {mensagem: "Reserva cancelada com sucesso."};
}

// Mock: considera 22 dias úteis de 12 horas por mês como capacidade total de uma sala.
const HORAS_DISPONIVEIS_MES = 22 * 12;

export async function obterOcupacao(mes) {
  await esperar(300);
  return salas.map((sala) => {
    const doMes = reservas.filter((r) =>
      r.sala_id === sala.id &&
      r.status !== "CANCELADA" &&
      new Date(r.inicio).toLocaleDateString("sv-SE").startsWith(mes)
    );
    const horas = doMes.reduce(
      (soma, r) => soma + (new Date(r.fim) - new Date(r.inicio)) / 3600000, 0
    );
    return {
      sala: sala.nome,
      total_reservas: doMes.length,
      horas_reservadas: horas,
      taxa_ocupacao: Math.min(100, (horas / HORAS_DISPONIVEIS_MES) * 100),
    };
  });
}
