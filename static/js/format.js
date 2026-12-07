const formatadorHora = new Intl.DateTimeFormat("pt-BR", { hour: "2-digit", minute: "2-digit" });

export function formatarHora(instante) {
  const hora = new Date(instante);
  return formatadorHora.format(hora);
}

export function hoje() {
  return new Date().toLocaleDateString("sv-SE");
}

const formatadorData = new Intl.DateTimeFormat("pt-BR");

export function formatarData(instante) {
  const data = new Date(instante);
  return formatadorData.format(data);
}

export function dataFormatBanco(data, hora) {
  return new Date(`${data}T${hora}`).toISOString();
}

const formatadorNumero = new Intl.NumberFormat("pt-BR", { maximumFractionDigits: 1 });

export function formatarNumero(valor) {
  return formatadorNumero.format(valor);
}
