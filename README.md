# Jogo da Velha em Assembly 8086

## Jogar

**[Abrir o jogo no navegador](https://huezinho.github.io/jogo-da-velha-8086/)**

Clique em **Iniciar jogo**. Use o teclado ou os botões abaixo da tela. Não é preciso instalar nada.

## Controles

| Tecla | Ação |
| --- | --- |
| Setas | Mover a seleção no tabuleiro. |
| Enter | Confirmar a jogada; após o resultado, iniciar nova partida. |
| Esc | Voltar ao menu. No menu principal, sair do programa. |
| 1 | No menu, jogar contra outro jogador. |
| 2 | No menu, jogar contra o computador. |
| 3 | No menu, abrir as instruções. |
| 4 | No menu, sair do programa. |
| X ou 1 | Na escolha de símbolo, jogar com X. |
| O ou 2 | Na escolha de símbolo, jogar com O. |

X sempre começa. O placar é mantido entre partidas. **Reiniciar programa** zera a sessão e o placar; **Tela cheia** amplia o jogo quando o navegador permite. Se o teclado não responder, clique na tela do jogo.

## Arquivos

- [Código-fonte Assembly](JogoDaVelha.asm)
- [Executável DOS](JogoDaVelha.com)
- [PDF para o professor: links de acesso e controles](output/pdf/Acesso-Professor.pdf)

O site executa o programa Assembly original em um emulador js-dos/DOSBox. Os dois modos, as regras, o computador e o placar estão implementados no arquivo `.asm`.
