/* A pagina carrega o .COM original. Toda a logica do jogo fica no Assembly. */
"use strict";
const VERSAO_PACOTE = "3073c52869ee26cf";

const tela = document.querySelector("#tela");
const emulador = document.querySelector("#emulador");
const capa = document.querySelector("#capa");
const tituloCapa = document.querySelector("#capa-titulo");
const textoCapa = document.querySelector("#capa-texto");
const botaoIniciar = document.querySelector("#iniciar");
const botaoReiniciar = document.querySelector("#reiniciar");
const botaoTelaCheia = document.querySelector("#tela-cheia");
const estado = document.querySelector("#estado");
const teclasVirtuais = [...document.querySelectorAll("[data-tecla]")];
let reprodutor = null;
let interfaceDos = null;
let carregando = false;
let promessaRuntime = null;
let geracao = 0;
let tempoCarregamento = null;
let tempoPrograma = null;

async function acompanharPrograma(ci, atual, executou = false) {
  try {
    const programa = (await ci.getRunningProgram()).toUpperCase();
    if (atual !== geracao || !interfaceDos) return;
    const jogoAtivo = programa.includes("VELHA");
    if (executou && programa && !jogoAtivo) {
      exibirFim(atual);
      await ci.exit();
      return;
    }
    tempoPrograma = setTimeout(() => acompanharPrograma(ci, atual, executou || jogoAtivo), 750);
  } catch {
    // Reiniciar ou fechar a pagina pode interromper uma consulta pendente.
  }
}

function exibirFim(atual) {
  if (atual !== geracao || !interfaceDos) return;
  interfaceDos = null;
  clearTimeout(tempoPrograma);
  habilitarControles(false);
  capa.hidden = false;
  tituloCapa.textContent = "Até a próxima partida.";
  textoCapa.textContent = "O programa foi encerrado. Você pode iniciar novamente.";
  botaoIniciar.textContent = "Jogar novamente →";
  estado.textContent = "Execução encerrada";
}

function exibirFalha(mensagem, atual) {
  if (atual !== geracao) return;
  clearTimeout(tempoCarregamento);
  clearTimeout(tempoPrograma);
  geracao++; // Ignora eventos de uma inicializacao que falhou.
  carregando = false;
  capa.hidden = false;
  habilitarControles(false);
  estado.textContent = "Não foi possível iniciar";
  tituloCapa.textContent = "Vamos tentar de novo?";
  textoCapa.textContent = mensagem;
  botaoIniciar.disabled = false;
  botaoIniciar.textContent = "Tentar novamente →";
}

function habilitarControles(habilitar) {
  botaoReiniciar.disabled = !habilitar;
  botaoTelaCheia.disabled = !habilitar;
  for (const botao of teclasVirtuais) botao.disabled = !habilitar;
}

function focarJogo() {
  const destino = emulador.querySelector("canvas") || emulador;
  destino.tabIndex = 0;
  destino.focus({ preventScroll: true });
}

function carregarRuntime() {
  if (typeof window.Dos === "function") return Promise.resolve();
  if (promessaRuntime) return promessaRuntime;
  promessaRuntime = new Promise((resolver, rejeitar) => {
    const script = document.createElement("script");
    script.src = "https://cdn.jsdelivr.net/npm/js-dos@8.5.4/dist/js-dos.js";
    script.onload = () => resolver();
    script.onerror = () => {
      script.remove();
      promessaRuntime = null;
      rejeitar(new Error("Nao foi possivel carregar o emulador. Confira a conexao e tente novamente."));
    };
    document.head.append(script);
  });
  return promessaRuntime;
}

async function iniciarJogo() {
  if (carregando) return;
  carregando = true;
  const atual = ++geracao;
  clearTimeout(tempoPrograma);
  interfaceDos = null;
  habilitarControles(false);
  capa.hidden = false;
  tituloCapa.textContent = "Preparando o seu 8086…";
  textoCapa.textContent = "O primeiro carregamento baixa o emulador. Aguarde alguns instantes.";
  estado.textContent = "Carregando emulador…";
  botaoIniciar.disabled = true;
  botaoIniciar.textContent = "Carregando…";
  clearTimeout(tempoCarregamento);
  tempoCarregamento = setTimeout(() => exibirFalha("O carregamento demorou mais que o esperado. Confira sua conexão e tente novamente.", atual), 60000);
  try {
    if (reprodutor) {
      await reprodutor.stop();
      reprodutor = null;
    }
    emulador.replaceChildren();
    await carregarRuntime();
    reprodutor = window.Dos(emulador, {
      url: new URL(`jogo.jsdos?v=${VERSAO_PACOTE}`, document.baseURI).href,
      pathPrefix: "https://cdn.jsdelivr.net/npm/emulators@8.5.3/dist/",
      backend: "dosbox",
      backendLocked: true,
      autoStart: true,
      kiosk: true,
      theme: "dark",
      lang: "en",
      imageRendering: "pixelated",
      renderBackend: "canvas",
      renderAspect: "4/3",
      mouseCapture: false,
      autoSave: false,
      quickSave: false,
      fsChanges: { local: false },
      volume: 0,
      onEvent: (evento, argumento) => {
        if (atual !== geracao) return;
        if (evento === "ci-ready") {
          clearTimeout(tempoCarregamento);
          interfaceDos = argumento;
          carregando = false;
          capa.hidden = true;
          estado.textContent = "Jogo ativo · clique na tela para usar o teclado";
          botaoIniciar.disabled = false;
          habilitarControles(true);
          focarJogo();
          interfaceDos.events().onExit(() => exibirFim(atual));
          // Detecta o retorno do .COM ao shell usando a API publica do
          // emulador; nenhum codigo do jogo precisa ser alterado.
          acompanharPrograma(interfaceDos, atual);
        }
      },
    });
    reprodutor.setNoCloud(true);
  } catch (erro) {
    exibirFalha(erro.message, atual);
  }
}

botaoIniciar.addEventListener("click", iniciarJogo);
botaoReiniciar.addEventListener("click", iniciarJogo);
emulador.addEventListener("click", () => { if (interfaceDos) focarJogo(); });
botaoTelaCheia.addEventListener("click", async () => {
  try {
    if (document.fullscreenElement) await document.exitFullscreen();
    else if (tela.requestFullscreen) await tela.requestFullscreen();
    else reprodutor.setFullScreen(true);
    focarJogo();
  } catch {
    estado.textContent = "Tela cheia indisponível neste navegador. O jogo continua ativo.";
  }
});
for (const botao of teclasVirtuais) {
  botao.addEventListener("click", () => {
    if (!interfaceDos) return;
    interfaceDos.simulateKeyPress(Number(botao.dataset.tecla));
    focarJogo();
  });
}

emulador.addEventListener("keydown", (evento) => {
  if (interfaceDos && ["ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight", " "].includes(evento.key)) {
    evento.preventDefault();
  }
});
