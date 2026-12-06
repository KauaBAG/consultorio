import { listarSalas, listarAgenda } from "./api.js";

const agendaTitulo = document.querySelector("#agenda-titulo");

const form = document.querySelector("#form-agenda");

const formSelect = document.querySelector("#form-salas");

const formData = document.querySelector("#form-data");

const agendaCorpo = document.querySelector("#agenda-corpo");

const agendaResumo = document.querySelector("#agenda-resumo");

const alerta = document.querySelector("#alerta");


function criarCelula(texto) {
  const td = document.createElement("td");
  td.textContent = texto;
  return td;
}

function criarLinha({inicio, fim, usuario, status}) {
  const tr = document.createElement("tr");
  tr.append(
    criarCelula(formatarHora(inicio)),
    criarCelula(formatarHora(fim)),
    criarCelula(usuario),
    criarCelula(status),
  );
  return tr;
}

const formatadorHora = new Intl.DateTimeFormat("pt-BR", { hour: "2-digit", minute: "2-digit" });

function formatarHora(iso) {
  const data = new Date(iso);
  return formatadorHora.format(data);
}

function renderizarAgenda(lista) {
  agendaCorpo.replaceChildren(...lista.map(criarLinha));
  if(lista.length === 0) {
    agendaResumo.textContent = "Nenhuma reserva nesse dia"
  } else {
    agendaResumo.textContent = `Quantidade de reservas eh ${lista.length}`
  }
}

function preencherSalas(lista) {
  formSelect.replaceChildren(
    ...lista.map((sala) => new Option(sala.nome, sala.id))
  );
}

form.addEventListener("submit", async (evento) => {
  evento.preventDefault();
  limparErro();
  try {
    agendaTitulo.textContent = "Sala " + formSelect.selectedOptions[0].text;
    const reservas = await listarAgenda(formSelect.value, formData.value);
    renderizarAgenda(reservas);
  } catch (erro){
    agendaCorpo.replaceChildren();
    mostrarErro(erro.message);
    agendaResumo.textContent = "";
  }
});

async function iniciar() {
  formData.value = new Date().toLocaleDateString("sv-SE");
  try {
    const salas = await listarSalas();
    preencherSalas(salas);
  } catch (erro) {
    // se não carregar as salas, avisa na tela em vez de ficar o select vazio sem explicação
    mostrarErro(erro.message);
  }
}

iniciar();



function mostrarErro(mensagem) {
  alerta.textContent = mensagem;
  alerta.hidden = false;
}

function limparErro() {
  alerta.textContent = "";
  alerta.hidden = true;
}


