export function criarCelula(texto) {
  const td = document.createElement("td");
  td.textContent = texto;
  return td;
}

export function criarCelulaStatus(status) {
  const td = document.createElement("td");
  const badge = document.createElement("span");
  badge.className = `badge badge-${status.toLowerCase()}`;
  badge.textContent = status;
  td.append(badge);
  return td;
}

export function preencherSelect(select, lista) {
  select.replaceChildren(
    ...lista.map((item) => new Option(item.nome, item.id))
  );
}

export function mostrarAlerta(elemento, mensagem) {
  elemento.textContent = mensagem;
  elemento.hidden = false;
}

export function limparAlerta(elemento) {
  elemento.textContent = "";
  elemento.hidden = true;
}
