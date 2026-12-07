import { hoje, formatarNumero } from "./format.js";
import { obterOcupacao } from "./servico.js";
import { criarCelula, mostrarAlerta, limparAlerta } from "./ui.js";

const ocupacaoTitulo = document.querySelector("#ocupacao-titulo");

const form = document.querySelector("#form-ocupacao");

const formMes = document.querySelector("#form-mes");

const ocupacaoCorpo = document.querySelector("#ocupacao-corpo");

const ocupacaoResumo = document.querySelector("#ocupacao-resumo");

const alerta = document.querySelector("#alerta");



function criarCelulaTaxa(taxa) {
  const td = document.createElement("td");
  const barra = document.createElement("progress");
  barra.max = 100;
  barra.value = taxa;
  const texto = document.createElement("span");
  texto.textContent = ` ${formatarNumero(taxa)}%`;
  td.append(barra, texto);
  return td;
}

function criarLinha({sala, total_reservas, horas_reservadas, taxa_ocupacao}, posicao) {
  const tr = document.createElement("tr");
  tr.append(
    criarCelula(posicao + 1),
    criarCelula(sala),
    criarCelula(total_reservas),
    criarCelula(formatarNumero(horas_reservadas)),
    criarCelulaTaxa(taxa_ocupacao),
  );
  return tr;
}

function renderizarOcupacao(lista) {
  // ranking: maior taxa primeiro (copia a lista para não alterar a original)
  const ordenada = [...lista].sort((a, b) => b.taxa_ocupacao - a.taxa_ocupacao);
  ocupacaoCorpo.replaceChildren(...ordenada.map(criarLinha));
  if(ordenada.length === 0) {
    ocupacaoResumo.textContent = "Nenhuma sala encontrada";
  } else {
    ocupacaoResumo.textContent = `Salas no relatorio: ${ordenada.length}`
  }
}

async function consultar() {
  limparAlerta(alerta);
  try {
    ocupacaoTitulo.textContent = "Ocupacao em " + formMes.value;
    const ocupacao = await obterOcupacao(formMes.value);
    renderizarOcupacao(ocupacao);
  } catch (erro){
    ocupacaoCorpo.replaceChildren();
    mostrarAlerta(alerta, erro.message);
    ocupacaoResumo.textContent = "";
  }
}

form.addEventListener("submit", (evento) => {
  evento.preventDefault();
  consultar();
});

// mês atual (AAAA-MM) = os 7 primeiros caracteres de AAAA-MM-DD
formMes.value = hoje().slice(0, 7);
consultar();
