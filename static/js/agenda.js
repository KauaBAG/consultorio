import { formatarHora, hoje } from "./format.js";
import { listarSalas, listarAgenda } from "./servico.js";
import { criarCelula, criarCelulaStatus, preencherSelect, mostrarAlerta, limparAlerta } from "./ui.js";

const agendaTitulo = document.querySelector("#agenda-titulo");

const form = document.querySelector("#form-agenda");

const formSelect = document.querySelector("#form-salas");

const formData = document.querySelector("#form-data");

const agendaCorpo = document.querySelector("#agenda-corpo");

const agendaResumo = document.querySelector("#agenda-resumo");

const alerta = document.querySelector("#alerta");



function criarLinha({inicio, fim, usuario, status}) {
  const tr = document.createElement("tr");
  tr.append(
    criarCelula(formatarHora(inicio)),
    criarCelula(formatarHora(fim)),
    criarCelula(usuario),
    criarCelulaStatus(status),
  );
  return tr;
}

function renderizarAgenda(lista) {
  agendaCorpo.replaceChildren(...lista.map(criarLinha));
  if(lista.length === 0) {
    agendaResumo.textContent = "Nenhuma reserva nesse dia";
  } else {
    agendaResumo.textContent = `Quantidade de reservas: ${lista.length}`
  }
}

form.addEventListener("submit", async (evento) => {
  evento.preventDefault();
  limparAlerta(alerta);
  try {
    agendaTitulo.textContent = "Sala " + formSelect.selectedOptions[0].text;
    const reservas = await listarAgenda(formSelect.value, formData.value);
    renderizarAgenda(reservas);
  } catch (erro){
    agendaCorpo.replaceChildren();
    mostrarAlerta(alerta, erro.message);
    agendaResumo.textContent = "";
  }
});

async function iniciar() {
  formData.value = hoje();
  try {
    const salas = await listarSalas();
    preencherSelect(formSelect, salas);
  } catch (erro) {
    // se não carregar as salas, avisa na tela em vez de ficar o select vazio sem explicação
    mostrarAlerta(alerta, erro.message);
  }
}

iniciar();


