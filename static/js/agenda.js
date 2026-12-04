const agendaTitulo = document.querySelector("#agenda-titulo");

const form = document.querySelector("#form-agenda");

const formSelect = document.querySelector("#form-salas");

const formData = document.querySelector("#form-data");

const agendaCorpo = document.querySelector("#agenda-corpo");

const agendaResumo = document.querySelector("#agenda-resumo");

const alerta = document.querySelector("#alerta");


const salasFalsas = [{ id: 1, nome: 101 }, 
  { id: 2, nome: 102 }, 
  { id: 3, nome: 103 }];
  const reservasFalsas = [/* TODO: 3 objetos { inicio, fim, usuario, status } */
    {inicio: "2026-12-04T08:00:00-03:00", fim: "2026-12-04T10:00:00-03:00", usuario: "Ana", status: "ATIVA"},
    {inicio: "2026-12-04T10:00:00-03:00", fim: "2026-12-04T12:00:00-03:00", usuario: "Carlos", status: "ATIVA"},
    {inicio: "2026-12-04T15:30:00-03:00", fim: "2026-12-04T17:00:00-03:00", usuario: "Jose", status: "CANCELADA"},
  ];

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

const esperar = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

const formatadorHora = new Intl.DateTimeFormat("pt-BR", { hour: "2-digit", minute: "2-digit" });

function formatarHora(iso) {
  const data = new Date(iso);
  return formatadorHora.format(data);
}

async function listarSalas() {
  await esperar(500);
  return salasFalsas;
}

async function listarAgenda(salaId, data) {
  await esperar(500);
  if (salaId === "3") {
    throw new Error("Sala indisponível neste dia");
  }
  if (salaId === "2") {
    return [];
  }
  return reservasFalsas;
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
  const salas = await listarSalas();
  preencherSalas(salas);
  formData.value = new Date().toLocaleDateString("sv-SE");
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


