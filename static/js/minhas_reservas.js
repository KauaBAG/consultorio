import { formatarData, formatarHora } from "./format.js";
import { listarUsuarios, listarReservasUsuario, cancelarReserva } from "./servico.js";
import { criarCelula, criarCelulaStatus, preencherSelect, mostrarAlerta, limparAlerta } from "./ui.js";

const reservasTitulo = document.querySelector("#reservas-titulo");

const form = document.querySelector("#form-usuarios");

const formSelect = document.querySelector("#form-usuario");

const reservasCorpo = document.querySelector("#reservas-corpo");

const reservasResumo = document.querySelector("#reservas-resumo");

const alerta = document.querySelector("#alerta");

const sucesso = document.querySelector("#sucesso");



function criarCelulaAcao(reserva) {
  const td = document.createElement("td");
  // só reserva ATIVA pode ser cancelada
  if(reserva.status === "ATIVA") {
    const botao = document.createElement("button");
    botao.type = "button";
    botao.textContent = "Cancelar";
    botao.addEventListener("click", () => cancelar(reserva, botao));
    td.append(botao);
  }
  return td;
}

function criarLinha(reserva) {
  const {sala, inicio, fim, finalidade, status} = reserva;
  const tr = document.createElement("tr");
  tr.append(
    criarCelula(sala),
    criarCelula(formatarData(inicio)),
    criarCelula(formatarHora(inicio)),
    criarCelula(formatarHora(fim)),
    criarCelula(finalidade),
    criarCelulaStatus(status),
    criarCelulaAcao(reserva),
  );
  return tr;
}

function renderizarReservas(lista) {
  reservasCorpo.replaceChildren(...lista.map(criarLinha));
  if(lista.length === 0) {
    reservasResumo.textContent = "Nenhuma reserva para esse usuario";
  } else {
    reservasResumo.textContent = `Quantidade de reservas: ${lista.length}`
  }
}

async function carregarReservas() {
  try {
    reservasTitulo.textContent = "Reservas de " + formSelect.selectedOptions[0].text;
    const reservas = await listarReservasUsuario(formSelect.value);
    renderizarReservas(reservas);
  } catch (erro){
    reservasCorpo.replaceChildren();
    mostrarAlerta(alerta, erro.message);
    reservasResumo.textContent = "";
  }
}

async function cancelar(reserva, botao) {
  if(!confirm(`Cancelar a reserva da sala ${reserva.sala}?`)) {
    return;
  }
  limparAlerta(alerta);
  limparAlerta(sucesso);
  botao.disabled = true;
  try {
    const resultado = await cancelarReserva(reserva.id, formSelect.value);
    await carregarReservas();
    mostrarAlerta(sucesso, resultado.mensagem);
  } catch (erro) {
    mostrarAlerta(alerta, erro.message);
    botao.disabled = false;
  }
}

form.addEventListener("submit", (evento) => {
  evento.preventDefault();
  limparAlerta(alerta);
  limparAlerta(sucesso);
  carregarReservas();
});

async function iniciar() {
  try {
    const usuarios = await listarUsuarios();
    preencherSelect(formSelect, usuarios);
  } catch (erro) {
    // se não carregar os usuarios, avisa na tela em vez de ficar o select vazio sem explicação
    mostrarAlerta(alerta, erro.message);
  }
}

iniciar();
