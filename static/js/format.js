const formatadorHora = new Intl.DateTimeFormat("pt-BR", { hour: "2-digit", minute: "2-digit" });

export function formatarHora(iso) {
  const data = new Date(iso);
  return formatadorHora.format(data);
}

export function hoje() {
  return new Date().toLocaleDateString("sv-SE");
}
