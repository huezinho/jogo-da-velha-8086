# Jogo da Velha em Assembly 8086

Jogo completo para DOS, escrito exclusivamente em Assembly Intel 8086 de 16 bits, com sintaxe MASM/TASM. A interface usa modo texto colorido de 80 colunas por 25 linhas e escreve diretamente no segmento de vídeo `B800h`.

**Jogar no navegador:** [huezinho.github.io/jogo-da-velha-8086](https://huezinho.github.io/jogo-da-velha-8086/). Abra o link, clique em **Iniciar jogo** e use o teclado. Não é preciso instalar um emulador ou entrar em uma conta.

**Repositório:** [huezinho/jogo-da-velha-8086](https://github.com/huezinho/jogo-da-velha-8086).

## Arquivos

| Arquivo | Conteúdo |
| --- | --- |
| `JogoDaVelha.asm` | Fonte completo e comentado, sem bibliotecas ou macros. |
| `JogoDaVelha.com` | Executável DOS montado a partir do fonte. |
| `README.md` | Montagem, execução, controles e validação. |
| `Explicacao.md` | Material de estudo e roteiro para apresentação. |
| `index.html`, `site.css`, `site.js` | Página de apresentação e integração do emulador; não implementam as regras do jogo. |
| `jogo.jsdos` | Pacote ZIP com o mesmo `.COM` e a configuração de inicialização do DOSBox. |
| `Preparar-Web.ps1` | Ferramenta para atualizar o pacote web após uma nova montagem. |

## Versão web

A página roda o executável original por meio de **js-dos 8.5.4** e **emulators 8.5.3**, com versões fixas carregadas pelo CDN jsDelivr. A lógica do jogo permanece exclusivamente em Assembly; HTML/CSS/JavaScript pertencem à apresentação e ao emulador externo. O pacote contém `VELHA.COM`, idêntico a `JogoDaVelha.com`, e `.jsdos/dosbox.conf`.

O GitHub Pages hospeda os arquivos estáticos. Não é necessário manter o computador do autor ligado. O navegador precisa de JavaScript, WebAssembly e conexão para carregar os arquivos do emulador. A página também oferece botões de teclado na seção **Usar controles na tela**.

**Enter após uma partida** mantém o placar. O botão **Reiniciar programa** reinicia o emulador e zera toda a sessão, incluindo o placar. **Tela cheia** amplia a área do jogo. Se as teclas não responderem, clique na tela do emulador. A tecla Esc pode primeiro fechar o modo de tela cheia do próprio navegador.

Para atualizar a publicação depois de alterar o Assembly:

```powershell
jwasm -0 -bin -FoJogoDaVelha.com JogoDaVelha.asm
.\Preparar-Web.ps1
git add JogoDaVelha.asm JogoDaVelha.com jogo.jsdos site.js
git commit -m "Atualiza o jogo Assembly e o pacote web"
git push
```

O Pages está configurado para publicar a raiz da branch `master`. Mudanças na página precisam incluir seus respectivos arquivos no commit. O pacote web usa datas fixas nas entradas do ZIP, permitindo reconstruí-lo sem diferenças causadas somente pelo horário de empacotamento. O script atualiza em `site.js` a versão derivada do hash do pacote, impedindo que o emulador reutilize uma configuração antiga em cache.

Para testar a página localmente, sirva a pasta por HTTP (em vez de abrir `index.html` por `file://`):

```powershell
python -m http.server 8000 --bind 127.0.0.1
```

Abra `http://127.0.0.1:8000/`. Python é apenas uma opção de servidor local; não participa da implementação nem da execução do jogo publicado.

## Requisitos

- DOS em PC compatível com 8086 e vídeo colorido CGA/EGA/VGA, ou emulador com BIOS, teclado e memória de vídeo de texto.
- Para executar em um computador atual: DOSBox, DOSBox Staging, DOSBox-X ou EMU8086.
- Para montar: JWasm, TASM ou MASM de 16 bits. O executável fornecido dispensa a montagem.

Um Windows de 64 bits precisa do emulador para executar o `.COM`. O jogo não depende de arquivos de dados, rede, bibliotecas ou rotinas de outras linguagens.

## Montagem e execução

### JWasm no Windows — montagem validada

Na pasta do projeto, com `jwasm.exe` disponível no `PATH`:

```powershell
jwasm -0 -bin -FoJogoDaVelha.com JogoDaVelha.asm
```

`-0` seleciona o 8086 e `-bin` produz diretamente o binário `.COM`, sem um ligador. O fonte também declara `.8086`, `.model tiny` e `org 100h`. O rótulo `entrada`, usado em `end entrada`, aponta para a primeira instrução em `0100h`. O [JWasm](https://github.com/Baron-von-Riedesel/JWasm) é um montador compatível com MASM com suporte a saída binária.

Para executar no DOSBox, crie primeiro uma cópia com nome DOS curto, no PowerShell:

```powershell
Copy-Item .\JogoDaVelha.com .\VELHA.COM
```

Abra o DOSBox e digite:

```text
mount c "C:\Jogos\JogoDaVelha"
c:
VELHA.COM
```

Se mudar o projeto de lugar, ajuste o caminho do comando `mount`. `VELHA.COM` evita depender do nome abreviado que o emulador atribui a `JogoDaVelha.com`.

### TASM em DOS/DOSBox

No Windows, copie o fonte para um nome 8.3:

```powershell
Copy-Item .\JogoDaVelha.asm .\VELHA.ASM
```

Com TASM/TLINK disponíveis no ambiente DOS:

```text
tasm VELHA.ASM
tlink /t VELHA.OBJ
VELHA.COM
```

O TASM deve estar no modo de compatibilidade MASM, que é seu modo padrão. Não use `IDEAL`.

### MASM 6.x de 16 bits em DOS/DOSBox

Use a mesma cópia `VELHA.ASM` e o `LINK` de 16 bits distribuído com esse MASM:

```text
ml /c /AT VELHA.ASM
link /TINY VELHA.OBJ,VELHA.COM;
VELHA.COM
```

O `link.exe` atual do Visual Studio não substitui esse ligador DOS. A opção `/TINY` produz um `.COM`; o [manual do MASM 6.1](https://www.bitsavers.org/pdf/microsoft/masm/Microsoft_MASM_6.1_1992/MASM_6.1_Environment_and_Tools_1992.pdf) documenta essa opção.

### EMU8086

É possível carregar o `.COM` fornecido como programa compilado e executar, acompanhando os registradores e a memória. Para montar pelo editor, abra `JogoDaVelha.asm` como programa COM. Se a versão do montador interno rejeitar diretivas MASM de configuração (`.8086`, `.model tiny`, `.code`), use uma cópia sem essas três linhas, mantendo `org 100h`, `entrada` e todas as instruções. Não é preciso adicionar `emu8086.inc`.

A janela de tela emulada precisa estar disponível para ver o conteúdo de `B800h`; dê foco ao teclado do emulador. A montagem no próprio EMU8086 não foi verificada nesta entrega. Seu [manual de referência](https://content.ctcd.edu/courses/cosc2325/m22/docs/emu8086ins.pdf) descreve a entrada de programas COM em `0100h`.

## Menu e modos

```text
1 - Jogador contra jogador
2 - Jogador contra computador
3 - Como jogar
4 - Sair
```

No modo de dois jogadores, X começa e O joga em seguida. No modo contra o computador, escolha `X`/`1` ou `O`/`2`, aceitando também letras minúsculas. X sempre começa; se você escolher O, o computador realiza a primeira jogada no centro.

O computador procura, nesta ordem: vitória imediata, bloqueio de vitória adversária, centro, cantos `0, 2, 6, 8` e primeira casa livre. Não usa Minimax nem aleatoriedade; pode perder para estratégias com ameaças duplas.

## Controles

| Situação | Tecla | Ação |
| --- | --- | --- |
| Partida em andamento | Setas | Move a seleção, sem atravessar as bordas. |
| Partida em andamento | Enter | Joga na casa selecionada, se estiver vazia. |
| Partida/seleção de símbolo/ajuda | Esc | Volta ao menu. |
| Resultado final | Enter | Inicia outra partida com o mesmo modo e símbolo. |
| Menu | 1 a 4 | Seleciona a opção correspondente. |
| Menu | Esc | Sai do programa. |

A seleção começa no centro. X aparece em ciano claro e O em amarelo; a seleção usa fundo azul e a sequência vencedora usa fundo verde. Jogada em casa ocupada exibe um aviso e mantém o turno. Após o resultado, somente Enter e Esc são aceitos.

O placar contabiliza vitórias de X, vitórias de O e empates durante toda a execução, inclusive ao trocar de modo. Abandonar uma partida não soma pontos. Reiniciar não apaga o placar; sair do programa o apaga. Cada contador é um `DW`, com saturação em 65535.

## Conceitos e organização

- `DB`: tabuleiro de nove bytes, combinações vencedoras, textos e estado da partida.
- `DW`: placar e informações anteriores do cursor.
- Registradores de 8 e 16 bits, aritmética, operações lógicas, comparações, saltos e `LOOP`.
- Matriz 3×3 em vetor, com endereçamento direto e indireto por `BX`/`SI`.
- Procedimentos `PROC NEAR`, `CALL`, `RET`, `PUSH` e `POP`, com contratos de registradores nos comentários.
- `SI` percorre dados/textos, `DI` endereça o vídeo, `BX` indexa dados e fornece atributos.
- `INT 10h` configura o vídeo e o cursor, `INT 16h` recebe teclas e `INT 21h/4Ch` encerra no DOS.
- `LODSB` lê textos/tabelas; `REP STOSB` limpa os vetores; `STOSW` e `REP STOSW` escrevem caracteres com atributos.

O fonte é dividido em dados, fluxo principal, vídeo/texto, menus, estado da partida, computador e desenho. As regras trabalham com valores `0/1/2`; somente as rotinas visuais os convertem em espaços, X e O. Veja os contratos e explicações em [Explicacao.md](Explicacao.md).

## Validação realizada

Montagem com **JWasm 2.21**, opção `-0`, sem erros nem avisos. O binário entregue contém **3528 bytes**, incluindo dados e a pilha reservada. Os testes executaram as instruções do próprio `.COM` com **Unicorn 2.1.4 em modo x86 de 16 bits**, simulando os serviços de BIOS/DOS e a entrada do teclado. Ferramentas de validação ficaram fora do projeto; o jogo entregue contém somente código Assembly.

| Cenário | Evidência |
| --- | --- |
| Três horizontais, três verticais e duas diagonais | As oito combinações foram verificadas para X e O, incluindo as três marcas de destaque: 16 casos. |
| Vitória, ausência de vitória e tabuleiro cheio | Comparados com uma referência independente em todos os 5478 estados legais alcançáveis. |
| Prioridades do computador e casas disponíveis | Verificadas nos 4520 estados legais ainda em andamento; as simulações não alteraram o estado. |
| Setas e limites | Todas as quatro direções em cada uma das nove casas: 36 casos. |
| Alternância, jogada ocupada e encerramento | Partidas com vitória de X, de O, empate e vitória na nona jogada; novas marcações rejeitadas após o fim. |
| Escolha de X/O, início do computador, ajuda e menu | Roteiros completos por teclas BIOS, incluindo letras minúsculas, alternativas 1/2 e cancelamento. |
| Reinício e placar | Reinício limpa a partida e mantém os pontos; redesenhar/teclar após o fim não duplica a pontuação. Saturação dos três contadores verificada. |
| Formatação decimal | 11 valores entre 0 e 65535, sem ultrapassar o campo de cinco posições. |
| Vídeo e cores | Conteúdo de `B800h`, posições dos símbolos, fundos de seleção/vitória e escritas dentro dos 4000 bytes da tela. |
| Encerramento | Saída por `INT 21h/4Ch`, com restauração do modo, página e configuração/posição do cursor. O conteúdo antigo da tela não é salvo. |
| Compatibilidade 8086 | Montagem em modo 8086 e auditoria das instruções geradas: sem registradores de 32 bits, prefixos de tamanho ou instruções de CPUs posteriores. |
| Pilha | Conferência de retorno e preservação dos registradores nas chamadas testadas; 54 bytes de uso máximo observado nos roteiros completos, de 512 reservados. |

Também foi executado o **mesmo `.COM`, sem alterações, no DOSBox Staging 0.83.1**, com seus serviços de vídeo e DOS. Um lançador temporário escrito em Assembly forneceu teclas por um interceptador de `INT 16h` e salvou quatro capturas dos 4000 bytes de `B800h`. O roteiro confirmou ajuda, cancelamento da escolha de símbolo, casa ocupada com manutenção do turno, vitória de X, bloqueio de setas após o fim, revanche, empate, preservação do placar, retorno ao menu e início do computador como X quando o humano escolhe O. As capturas mostraram os símbolos, mensagens e contadores esperados, e o filho DOS terminou com código zero. O lançador e as ferramentas não integram o jogo entregue.

Na **página web**, foram testados no navegador: carregamento do emulador, partida completa com vitória e placar usando eventos de teclado, modo contra o computador com humano O, botões de teclado virtual, saída com retorno à capa e novo início, e reinício do programa. O `.COM` dentro do pacote foi comparado byte a byte com o original. A reconstrução do ZIP também foi conferida para produzir o mesmo hash. O modo de tela cheia depende da permissão e do suporte do navegador; quando indisponível, a página informa isso e mantém o jogo ativo.

**Limites:** os testes exaustivos com Unicorn usam serviços de BIOS/DOS simulados; os 54 bytes não incluem a execução interna de uma BIOS real. No roteiro DOSBox, as teclas foram injetadas pelo lançador, sem teste manual do teclado físico ou da janela gráfica. A montagem com MASM/TASM, a montagem/execução no EMU8086 e o uso em um PC 8086 físico não foram realizados. Os comandos desses montadores são alternativas de uso, não resultados de testes.

## Roteiro manual para conferir no emulador

Selecione o modo 1. Considere os índices abaixo e, para cada sequência, use as setas e Enter para ocupar as casas na ordem indicada. Os índices são uma referência para o teste; não são teclas de atalho.

```text
0 | 1 | 2
--+---+--
3 | 4 | 5
--+---+--
6 | 7 | 8
```

| Resultado esperado | Sequência de casas, alternando X e O |
| --- | --- |
| X: horizontal superior | 0, 3, 1, 4, 2 |
| X: horizontal central | 3, 0, 4, 1, 5 |
| X: horizontal inferior | 6, 0, 7, 1, 8 |
| X: vertical esquerda | 0, 1, 3, 2, 6 |
| X: vertical central | 1, 0, 4, 2, 7 |
| X: vertical direita | 2, 0, 5, 1, 8 |
| X: diagonal principal | 0, 1, 4, 2, 8 |
| X: diagonal secundária | 2, 0, 4, 1, 6 |
| O: horizontal central | 0, 3, 1, 4, 8, 5 |
| Empate | 0, 1, 2, 4, 3, 5, 7, 6, 8 |
| X vence na nona jogada | 0, 1, 2, 3, 4, 5, 7, 6, 8 |

Entre partidas, pressione Enter para reiniciar. Tente confirmar duas vezes uma mesma casa e mover a seleção para fora das quatro bordas. Após uma vitória, confirme que as setas não mudam o tabuleiro e que somente uma vitória foi adicionada.

Para observar o bloqueio, escolha X contra o computador e jogue nas casas 0 e 1: o computador ocupa primeiro o centro e depois bloqueia em 2. Para observar a vitória imediata, escolha X e jogue 0, 8 e 7: o computador joga 4, 2 e então 6, completando a diagonal `2,4,6` antes de tentar bloquear outra ameaça.
