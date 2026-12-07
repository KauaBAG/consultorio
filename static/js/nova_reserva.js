import { hoje, dataFormatBanco, formatarData, formatarHora } from "./format.js";
import { listarUsuarios, listarSalas, criarReserva } from "./servico.js";
import { preencherSelect, mostrarAlerta, limparAlerta } from "./ui.js";

const form = document.querySelector("#form-reserva");
const formUsuario = document.querySelector("#form-usuario");
const formSala = document.querySelector("#form-sala");
const formData = document.querySelector("#form-data");
const formInicio = document.querySelector("#form-inicio");
const formFim = document.querySelector("#form-fim");
const formParticipantes = document.querySelector("#form-participantes");
const formFinalidade = document.querySelector("#form-finalidade");
const botao = document.querySelector("#botao-reservar");
const alerta = document.querySelector("#alerta");
const sucesso = document.querySelector("#sucesso");

form.addEventListener("submit", async (evento) => {
  evento.preventDefault();
  limparAlerta(alerta);
  limparAlerta(sucesso);
  botao.disabled = true;

  try {
    // data + hora (texto do formulário) -> instante ISO que o servidor entende
    const inicio = dataFormatBanco(formData.value, formInicio.value);
    const fim = dataFormatBanco(formData.value, formFim.value);

    const resultado = await criarReserva({
      usuario_id: formUsuario.value,
      sala_id: formSala.value,
      inicio,
      fim,
      num_participantes: Number(formParticipantes.value),
      finalidade: formFinalidade.value.trim(),
    });

    mostrarAlerta(
      sucesso,
      `Reserva #${resultado.id} criada para ${formatarData(inicio)}, das ${formatarHora(inicio)} às ${formatarHora(fim)}.`
    );
  } catch (erro) {
    // a mensagem vem do banco (via servidor); o front só mostra
    mostrarAlerta(alerta, erro.message);
  } finally {
    botao.disabled = false;
  }
});

form.addEventListener("reset", () => {
  limparAlerta(alerta);
  limparAlerta(sucesso);
});

async function iniciar() {
  // defaultValue é o valor que o "Limpar" (reset) restaura
  formData.defaultValue = hoje();
  formData.value = hoje();

  try {
    const [usuarios, salas] = await Promise.all([listarUsuarios(), listarSalas()]);
    preencherSelect(formUsuario, usuarios);
    preencherSelect(formSala, salas);
  } catch (erro) {
    mostrarAlerta(alerta, erro.message);
  }
}

iniciar();
