# Explicação para a apresentação acadêmica

## 1. Ideia geral e fluxo completo

O jogo tem duas representações separadas. A representação lógica é o vetor `tabuleiro`, com nove bytes que valem 0, 1 ou 2. A representação visual é a tela de caracteres e cores em `B800h`. Desenhar a tela nunca altera as regras nem soma pontos.

```text
entrada (0100h): salta os dados
  -> inicio: configura DS, SS:SP, DF e vídeo
  -> menu
       1 -> dois jogadores ----------------------+
       2 -> escolher símbolo (ESC cancela) -------+-> iniciar partida
       3 -> instruções -> ESC -> menu             |       |
       4 ou ESC -> restaurar vídeo -> DOS         |       v
                                                 |  desenhar interface
                                                 |       |
                                                 |  resultado final?
                                                 |   sim -> Enter: reiniciar
                                                 |          Esc: menu
                                                 |   não -> turno do computador?
                                                 |          sim: escolher casa
                                                 |          não: ler teclado
                                                 |            setas: mover
                                                 |            Esc: menu
                                                 |            Enter: validar casa
                                                 |       |
                                                 |  jogada válida: marcar e contar
                                                 |       |
                                                 |  verificar vitória PRIMEIRO
                                                 |       |
                                                 |  se não venceu, verificar empate
                                                 |       |
                                                 |  fim: destacar/somar placar
                                                 |  continua: alternar jogador
                                                 +-------+-> redesenhar
```

O retorno ao menu e a revanche usam saltos e retornos normais. Não se chama uma nova partida recursivamente dentro da anterior. Assim, reiniciar muitas vezes não acumula endereços de retorno na pilha.

## 2. Formato COM e segmentos

`.model tiny` descreve um programa pequeno com código e dados em um único segmento. `org 100h` informa que o DOS carrega o primeiro byte do programa no deslocamento `0100h`, após o PSP de 256 bytes. `ORG` não escreve esses 256 bytes no arquivo.

`entrada` está exatamente em `0100h` e contém `jmp inicio`. Esse salto evita que o processador execute os dados declarados com `DB` e `DW`. `end entrada` também informa o ponto de entrada correto aos ligadores MASM/TASM.

Na inicialização:

```assembly
mov ax,cs
mov ds,ax
cli
mov ss,ax
mov sp,offset topo_pilha
sti
cld
```

`DS` passa a apontar para os dados do programa. A pilha usa o mesmo segmento, em uma área própria de 512 bytes. `CLI` e `STI` delimitam a troca de `SS:SP`. `CLD` limpa o flag de direção: as instruções de sequência avançam os índices. Depois, `ES` recebe `B800h` e aponta para a memória de vídeo.

## 3. Variáveis e tabelas

| Nome | Tipo | Função |
| --- | --- | --- |
| `tabuleiro` | 9 `DB` | Matriz lógica: 0 vazio, 1 X, 2 O. |
| `marcas_vitoria` | 9 `DB` | Máscara: 1 nas casas da sequência vencedora, 0 nas outras. |
| `combinacoes` | 24 bytes | Oito trios de índices das possíveis vitórias. |
| `cantos` | 4 `DB` | Ordem de preferência dos cantos: 0, 2, 6, 8. |
| `modo_jogo` | `DB` | 1 para dupla, 2 para computador. |
| `simbolo_humano` | `DB` | Símbolo escolhido pelo usuário: 1 ou 2. |
| `jogador_atual` | `DB` | Símbolo que deve realizar a próxima jogada. |
| `posicao_selecionada` | `DB` | Índice de 0 a 8, inicialmente 4. |
| `total_jogadas` | `DB` | Número de marcações válidas, de 0 a 9. |
| `resultado` | `DB` | 0 em andamento, 1 vitória de X, 2 de O, 3 empate. |
| `linha_vencedora` | `DB` | Número da combinação encontrada, de 0 a 7, ou 255. |
| `aviso_ocupada` | `DB` | Solicita a mensagem de tentativa inválida. |
| `vitorias_x`, `vitorias_o`, `empates` | 3 `DW` | Placar da sessão, com limite de 65535 por contador. |
| `modo_video_anterior`, `pagina_anterior` | 2 `DB` | Estado de vídeo obtido antes de configurar o modo 03h. |
| `cursor_anterior`, `posicao_cursor_anterior` | 2 `DW` | Forma e posição do cursor anteriores ao jogo. |
| `numero_texto` | 6 `DB` | Cinco caracteres para um número decimal e um terminador zero. |
| `texto_*` | Sequências de `DB` | Textos da interface, terminados em zero. |
| `borda_*`, `linha_celulas` | Sequências de `DB` | Grade com caracteres CP437 declarados numericamente. |
| `base_pilha` até `topo_pilha` | 512 bytes | Reserva interna da pilha; `topo_pilha` é um rótulo. |

`total_jogadas` permite acompanhar a partida e facilita a apresentação, mas o empate é conferido percorrendo a própria matriz. Assim, a detecção de tabuleiro cheio não depende exclusivamente do contador.

## 4. Matriz 3×3 armazenada em vetor

```text
          coluna
           0 1 2
linha 0    0 1 2
      1    3 4 5
      2    6 7 8
```

O índice é `linha * 3 + coluna`. Como cada elemento é um byte, `tabuleiro[bx]` acessa diretamente o elemento de índice `BX`, sem multiplicação por dois. Por exemplo, `BX=4` representa o centro.

Para transformar um índice em coordenadas, divide-se por três:

```assembly
xor ah,ah
mov bl,3
div bl
```

Na divisão de 8 bits, o dividendo é `AX`, o quociente fica em `AL` e o resto em `AH`. Portanto, `AL` passa a ser a linha e `AH` a coluna. A condição inicial `AH=0` garante que o dividendo seja o índice esperado.

As rotinas usam `BX` e `SI` como índices; esses registradores são modos de endereçamento válidos no 8086. `tabuleiro[4]` é um acesso direto usado quando o computador consulta o centro.

## 5. Memória de vídeo e desenho

O modo BIOS `03h` oferece uma tela colorida de 80×25 caracteres. Na página zero, cada posição ocupa dois bytes:

```text
primeiro byte: código do caractere
segundo byte: atributo de cor
```

O deslocamento de uma posição é:

```text
deslocamento = 2 × (linha × 80 + coluna)
endereço físico = B800h × 10h + deslocamento
```

Exemplo: linha 7 e coluna 31, o centro da primeira casa, resultam em `2 × (7 × 80 + 31) = 1182 = 049Eh`. A posição é `B800:049E`, fisicamente `B849Eh`.

`CALCULAR_ENDERECO` recebe linha em `DH` e coluna em `DL`. Usa `MUL BL` para multiplicar a linha por 80; essa forma devolve o produto em `AX` sem alterar `DX`. Soma a coluna e faz `SHL AX,1` para considerar os dois bytes de cada posição. O resultado vai para `DI`.

`ESCREVER_TEXTO` lê o texto por `DS:SI`, usando `LODSB`. `AH` guarda o atributo, enquanto `AL` guarda o caractere. `STOSW` grava a palavra `AX` em `ES:DI` e avança `DI` dois bytes. Como o 8086 usa little-endian, a memória recebe primeiro `AL` e depois `AH`, exatamente a ordem do vídeo.

`LIMPAR_TELA` usa `AX=0720h`: caractere espaço (`20h`) com atributo `07h`. `REP STOSW`, com `CX=2000`, preenche os 4000 bytes da tela. O último deslocamento inicial de uma palavra é 3998.

Os bits baixos do atributo definem a cor do caractere; os bits 4–6 definem o fundo. O jogo utiliza:

| Atributo | Significado |
| --- | --- |
| `0Bh` | X em ciano claro sobre preto. |
| `0Eh` | O em amarelo sobre preto. |
| `1Bh` / `1Eh` | Mesmas cores sobre fundo azul, na seleção. |
| `2Bh` / `2Eh` | Mesmas cores sobre fundo verde, na vitória. |

O bit de piscar não é usado. As bordas são bytes CP437 como `218`, `196` e `179`; o fonte não depende da codificação de caracteres acentuados do editor.

O tabuleiro vai da coluna 27 à 51 e da linha 5 à 17, com dimensões 25×13. Cada casa tem área interna de 7×3 caracteres. `PINTAR_CASA` calcula `topo = 6 + 4*linha` e `esquerda = 28 + 8*coluna`; o símbolo fica uma linha e três colunas depois. Para avançar uma linha depois de pintar sete palavras, soma `160 - 14 = 146` a `DI`.

`ESCREVER_CENTRALIZADO` mede o texto e calcula `(80-tamanho)/2`. Em larguras ímpares, a divisão inteira deixa uma coluna de diferença entre as margens, que é o alinhamento possível nessa grade.

## 6. Teclado, validação e turnos

`LER_TECLADO` usa `INT 16h`, função `AH=00h`. A BIOS espera uma tecla e devolve o ASCII em `AL` e o código de varredura em `AH`, sem imprimir o caractere.

| Tecla | Valor utilizado |
| --- | --- |
| Cima | `AH=48h` |
| Baixo | `AH=50h` |
| Esquerda | `AH=4Bh` |
| Direita | `AH=4Dh` |
| Enter | `AL=0Dh` |
| Esc | `AL=1Bh` |

Não é necessário fazer uma segunda leitura para obter a seta: o par ASCII/varredura já vem na mesma chamada BIOS. Setas são reconhecidas pelo código de varredura.

Para cima, só se subtrai três quando o índice é pelo menos três. Para baixo, só se soma três quando o índice é menor que seis. Esquerda e direita dependem da coluna obtida pelo resto da divisão por três; isso impede passar da casa 2 para a 3 ou da 3 para a 2.

`VALIDAR_JOGADA` confere, nesta ordem: partida em andamento, índice abaixo de nove e casa vazia. Usa `CF=0` para sucesso e `CF=1` para rejeição. Os `POP` executados antes do `RET` não alteram o carry, preservando a resposta.

`REALIZAR_JOGADA` só marca após essa validação. Se a casa estiver ocupada, ativa o aviso e retorna sem trocar o jogador nem aumentar o contador. Após uma marcação válida, verifica vitória, depois empate e, se a partida continua, alterna com `3-jogador_atual`. Essa expressão troca 1 por 2 e 2 por 1.

## 7. Vitória, empate e pontuação

A tabela `combinacoes` contém os oito trios:

```text
0,1,2    3,4,5    6,7,8
0,3,6    1,4,7    2,5,8
0,4,8    2,4,6
```

`VERIFICAR_VITORIA` usa `SI` para percorrer a tabela de três em três e `CX=8` como contador. Para cada trio, acessa a matriz por `BX`. Se a primeira casa vale zero, a combinação é descartada. Caso contrário, compara as outras duas com a primeira.

Retorna o vencedor em `AL` e o número da combinação em `AH`. Sem vencedor, retorna `AL=0` e `AH=255`. A rotina não muda o tabuleiro nem qualquer contador. Se uma última jogada completar duas linhas, a primeira encontrada na tabela será a sequência de três casas destacada.

`VERIFICAR_EMPATE` percorre os nove bytes e informa se todos estão ocupados. Uma matriz cheia também pode conter uma vitória: por isso, o chamador só usa essa resposta para declarar empate depois de descartar vitória. Isso trata corretamente uma vitória na nona jogada.

Ao terminar, `resultado` deixa de ser zero. `DESTACAR_VITORIA` usa a combinação encontrada para marcar três bytes de `marcas_vitoria`; não troca os valores 1/2 do tabuleiro por atributos gráficos. O desenho consulta essa máscara para aplicar o fundo verde.

`ATUALIZAR_PLACAR` incrementa o `DW` correspondente ao resultado. Só é chamada na transição de uma partida em andamento para um resultado final; `EXIBIR_RESULTADO` apenas escreve a mensagem. Os contadores saturam em 65535. O fluxo de fim bloqueia marcações e só aguarda Enter ou Esc.

## 8. Decisão do computador

`JOGADA_COMPUTADOR` recebe implicitamente o símbolo em `jogador_atual` e devolve uma casa livre em `AL`. O valor 255 significa que não encontrou vaga. Em uma partida normal em andamento sempre haverá uma posição disponível.

1. Chama `BUSCAR_JOGADA_DECISIVA` com seu próprio símbolo.
2. Se não houver vitória imediata, chama a mesma rotina com o símbolo adversário, calculado por `3-jogador_atual`.
3. Consulta o centro, índice 4.
4. Percorre o vetor `cantos` na ordem 0, 2, 6, 8.
5. Percorre todas as casas na ordem 0 a 8, procurando uma vaga.

`BUSCAR_JOGADA_DECISIVA` recebe o símbolo de teste em `DL`. Para cada casa vazia, escreve temporariamente esse símbolo, chama `VERIFICAR_VITORIA` e restaura a casa para zero **antes** de comparar o resultado ou retornar. Se o símbolo ganhou, devolve o índice simulado.

Essa rotina não chama `REALIZAR_JOGADA`: a simulação não deve contar jogadas, alternar turnos, marcar destaques ou somar pontos. `VERIFICAR_VITORIA` preserva `DX`, permitindo comparar o vencedor com `DL` após o retorno.

Exemplo: se o computador é O e vê `O O vazio` em uma linha, escolhe a vaga para vencer. Mesmo que X tenha outra ameaça, a vitória do próprio computador tem prioridade. Se só X tem `X X vazio`, a segunda busca retorna essa vaga para bloqueá-la.

Essa estratégia olha apenas uma jogada à frente e pode perder para ameaças duplas. Ela cumpre a ordem pedida sem árvore de busca, recursão ou Minimax.

## 9. Contratos dos procedimentos

Regra geral: registradores gerais e de segmento são preservados; `FLAGS` podem mudar. As exceções de saída estão abaixo e nos comentários do fonte. `DS=CS`, `ES=B800h` e `DF=0` são os pressupostos das rotinas visuais. Alterar uma variável global é um efeito descrito, distinto de alterar um registrador.

| Procedimento | Entrada | Retorno ou efeito; registradores alterados |
| --- | --- | --- |
| `INICIALIZAR_VIDEO` | Nenhuma | Salva o estado anterior, configura modo 03h e oculta cursor; altera `ES`. |
| `LIMPAR_TELA` | `ES=B800h` | Limpa 2000 posições; preserva registradores. |
| `CALCULAR_ENDERECO` | `DH` linha, `DL` coluna | Deslocamento em `DI`; só `DI` é alterado. |
| `ESCREVER_TEXTO` | `DS:SI` texto, `DH/DL` posição, `BL` atributo | Escreve texto terminado em zero; preserva registradores. |
| `ESCREVER_CENTRALIZADO` | `DS:SI` texto, `DH` linha, `BL` atributo | Calcula coluna e escreve; preserva registradores. |
| `DESENHAR_MOLDURA` | Nenhuma | Limpa tela e desenha moldura/cabeçalho; preserva registradores. |
| `ESCREVER_NUMERO` | `AX` valor, `DH/DL` posição, `BL` atributo | Cinco posições decimais; preserva registradores. |
| `LER_TECLADO` | Nenhuma | Tecla em `AX`; altera `AX` e flags da BIOS. |
| `EXIBIR_MENU` | Nenhuma | Opção ASCII em `AL`; altera `AX`. |
| `EXIBIR_INSTRUCOES` | Nenhuma | Aguarda Esc; preserva registradores. |
| `SELECIONAR_MODO` | `AL='1'/'2'` | Atualiza modo/símbolo; `CF=1` se cancelado; preserva registradores. |
| `LIMPAR_TABULEIRO` | Nenhuma | Zera matriz e máscara adjacentes; preserva inclusive `ES`. |
| `INICIALIZAR_PARTIDA` | Modo/símbolo já escolhidos | Reinicia estado, mantendo placar; preserva registradores. |
| `JOGAR_PARTIDA` | Modo/símbolo já escolhidos | Controla partida e revanche até Esc; preserva registradores. |
| `MOVER_SELECAO` | `AH` varredura | Move seleção se permitido; preserva registradores. |
| `VALIDAR_JOGADA` | `AL` índice | `CF=0` válida, `CF=1` inválida; preserva registradores. |
| `REALIZAR_JOGADA` | `AL` índice | Valida, marca, verifica fim e alterna; preserva registradores. |
| `ALTERNAR_JOGADOR` | Estado atual | Troca 1/2; preserva registradores. |
| `VERIFICAR_VITORIA` | Matriz | `AL=0/1/2`, `AH=0..7/255`; altera `AX`. |
| `VERIFICAR_EMPATE` | Matriz | `AL=0/1` para existência de vaga/lotação; altera `AX`. |
| `DESTACAR_VITORIA` | `linha_vencedora=0..7` | Marca três casas da máscara; preserva registradores. |
| `ATUALIZAR_PLACAR` | `resultado=1/2/3` | Incrementa contador com saturação; preserva registradores. |
| `BUSCAR_JOGADA_DECISIVA` | `DL` símbolo | `AL` índice ou 255; altera `AX`; desfaz simulações. |
| `JOGADA_COMPUTADOR` | `jogador_atual` | `AL` índice ou 255; altera `AX`. |
| `PINTAR_CASA` | `AL` índice, `BL` atributo | Pinta interior e símbolo; preserva registradores. |
| `DESENHAR_TABULEIRO` | Estado da partida | Grade, símbolos, seleção e vitória; preserva registradores. |
| `DESENHAR_INTERFACE` | Estado/placar | Tela completa; preserva registradores. |
| `EXIBIR_RESULTADO` | Estado/modo/turno | Mensagem de turno ou resultado; preserva registradores. |
| `FINALIZAR_PROGRAMA` | Estado anterior salvo | Restaura vídeo/cursor e encerra no DOS; não retorna. |

O destaque da seleção é parte de `DESENHAR_TABULEIRO`, e a atualização visual é feita por `DESENHAR_INTERFACE`. Não há procedimentos vazios só para reproduzir os nomes sugeridos no enunciado.

## 10. Pilha e preservação de registradores

`CALL NEAR` empilha o endereço da próxima instrução, de 16 bits, em `SS:SP`. `RET` retira esse endereço e continua o chamador. No 8086, `PUSH` decrementa `SP` em dois e grava uma palavra; `POP` lê essa palavra e incrementa `SP` em dois.

Exemplo de preservação:

```assembly
push ax
push bx
; trabalho da rotina
pop bx
pop ax
ret
```

Os valores saem na ordem inversa à de entrada. Todos os caminhos de saída devem realizar os mesmos desempilhamentos necessários. Um registrador de retorno, como `AX` em `VERIFICAR_VITORIA`, não é restaurado, pois seu novo conteúdo é a resposta da rotina.

`LIMPAR_TABULEIRO` salva `ES`, transfere temporariamente `DS` para `ES` com `PUSH DS`/`POP ES` e usa `REP STOSB` nos 18 bytes adjacentes de matriz e máscara. Depois restaura `ES=B800h`, para que as próximas escritas voltem ao vídeo. Se esses vetores deixarem de ser adjacentes, essa limpeza precisa ser ajustada.

`ESCREVER_NUMERO` também salva temporariamente as coordenadas e a cor, porque a divisão de 16 bits usa `DX:AX` e `BX` como divisor. Antes de cada `DIV BX`, zera `DX`, evitando que um resto anterior passe a fazer parte do próximo dividendo. O número é preenchido da direita para a esquerda, deixando espaços à esquerda.

Interrupções reais também empilham estado, e a BIOS pode usar a pilha durante seu atendimento. Foram reservados 512 bytes. A validação observou até 54 bytes nos roteiros completos com interrupções simuladas; esse número não mede o consumo interno de uma BIOS física.

## 11. Interrupções utilizadas

| Interrupção/função | Uso |
| --- | --- |
| `INT 10h`, `AH=0Fh` | Consulta modo de vídeo e página ativa. |
| `INT 10h`, `AH=03h` | Consulta forma e posição do cursor. |
| `INT 10h`, `AH=00h` | Seleciona modo 03h e, na saída, restaura o modo anterior. |
| `INT 10h`, `AH=01h` | Oculta e depois restaura a forma do cursor. |
| `INT 10h`, `AH=05h` | Restaura a página ativa anterior. |
| `INT 10h`, `AH=02h` | Restaura a posição anterior do cursor. |
| `INT 16h`, `AH=00h` | Espera e lê uma tecla. |
| `INT 21h`, `AH=4Ch` | Termina o processo DOS, com código de saída zero em `AL`. |

A saída de textos é feita pelo acesso direto a `B800h`; `INT 21h/09h` não é necessária. A tela que existia antes do jogo não é copiada: restauram-se modo, página e cursor, mas não seu conteúdo anterior.

## 12. Principais instruções e compatibilidade

| Grupo | Instruções e finalidade |
| --- | --- |
| Transferência | `MOV` copia valores entre registradores e memória. |
| Pilha/rotinas | `PUSH`, `POP`, `CALL`, `RET` preservam contexto e controlam sub-rotinas. |
| Aritmética | `ADD`, `SUB`, `INC`, `DEC`, `MUL`, `DIV` calculam índices, endereços, placar e decimal. |
| Lógica | `XOR` zera registradores; `OR` testa zero ou acrescenta o fundo; `AND` normaliza letras. |
| Comparação | `CMP` atualiza flags sem alterar os operandos. |
| Desvios | `JMP`, `JE`, `JNE`, `JB`, `JAE`, `JA`, `JC`, `JNC` escolhem caminhos. |
| Repetição | `LOOP` decrementa `CX`; `REP` repete instruções de sequência. |
| Sequências | `LODSB`, `STOSB`, `STOSW` percorrem dados e preenchem memória. |
| Bits/controle | `SHL`, `SHR`, `CLD`, `CLC`, `STC`, `CLI`, `STI` apoiam cálculos e convenções. |
| Serviços | `INT` chama BIOS e DOS. |

O programa usa deslocamentos por um bit repetidos para multiplicar por quatro e oito. No 8086, deslocamentos permitem contagem imediata de um ou contagem em `CL`; a forma imediata maior que um pertence a CPUs posteriores. Não se usam `PUSHA`, `POPA`, `PUSH` de imediato, `ENTER`, `LEAVE`, registradores de 32 bits ou multiplicação com dois/três operandos.

`.8086`, `.model`, `DB`, `DW`, `DUP`, `PROC`, `ENDP`, `ORG` e `END` são diretivas do montador, não instruções executadas pela CPU. A auditoria deve considerar também os bytes gerados, pois diretivas e nomes simbólicos não demonstram sozinhos a compatibilidade.

## 13. Como os testes sustentam o resultado

O fonte foi montado com JWasm em modo 8086, e as instruções do binário foram executadas em um emulador x86 de 16 bits. A verificação comparou as regras com uma implementação de referência externa ao projeto, visitando todos os 5478 estados legais do jogo. A expansão para quando encontra vitória ou tabuleiro cheio, portanto não considera jogadas realizadas depois do fim.

Nos 4520 estados não terminais, foi conferida a escolha do computador, a ordem das prioridades e a restauração da matriz após a simulação. Os testes também percorreram cada direção em cada casa, executaram partidas e roteiros de menu, verificaram preservação de registradores/pilha e examinaram as palavras da memória de vídeo.

Como complemento, o mesmo executável foi carregado como um processo DOS no DOSBox Staging 0.83.1. Um lançador temporário em Assembly injetou as teclas e capturou a memória de vídeo em quatro momentos: tentativa em casa ocupada, vitória, empate e primeira jogada do computador. O programa completou o roteiro e retornou código zero ao DOS. Essa execução utilizou os serviços de vídeo/DOS do emulador, enquanto o lançador controlou a leitura do teclado.

Esses testes usam ferramentas auxiliares; nenhuma rotina de outra linguagem faz parte do jogo. A seção de validação do [README.md](README.md) informa os cenários, os limites e sequências manuais para repetir a conferência em outro ambiente.

## 14. Perguntas possíveis do professor

**Por que usar um vetor se o jogo é uma matriz?**

Memória é linear. A fórmula `linha*3+coluna` permite representar as nove posições em nove bytes e percorrê-las com um índice.

**Por que a posição vazia precisa ser descartada antes de comparar três casas?**

Três zeros são iguais, mas não representam uma vitória. A primeira casa da combinação precisa ter símbolo 1 ou 2.

**Por que verificar vitória antes de empate?**

A nona jogada pode preencher a última vaga e completar uma linha. Nesse caso, o resultado correto é vitória.

**Como o programa sabe a vez de quem joga?**

`jogador_atual` vale 1 ou 2. A troca usa `3-jogador_atual`, somente após uma jogada válida que não terminou a partida.

**Por que não pode somar o placar dentro do desenho?**

A tela é redesenhada várias vezes para um mesmo resultado. Somar ali contaria a mesma partida repetidamente.

**O computador é invencível?**

Não. Ele segue cinco prioridades locais, sem prever ameaças duplas. Isso atende à exigência de uma lógica simples sem Minimax.

**Como a simulação evita corromper a partida?**

Ela só testa casas vazias, restaura cada uma para zero e chama uma rotina de vitória que apenas consulta dados. Não usa a rotina de jogada real.

**Qual a diferença entre DS e ES neste programa?**

DS aponta para dados/código do jogo. ES normalmente aponta para o vídeo; só muda temporariamente durante a limpeza dos vetores, sendo restaurado depois.

**Por que cada posição do vídeo ocupa dois bytes?**

Um byte guarda o caractere, e o outro, a cor. Por isso, o deslocamento calculado é multiplicado por dois.

**Por que usar STOSW?**

Uma palavra contém o caractere em AL e a cor em AH. STOSW grava os dois juntos em ES:DI, avançando para a próxima posição.

**Para que serve CLD?**

Garante que as instruções de sequência incrementem SI/DI. Com DF ligado, elas caminhariam para trás.

**O que ocorreria com PUSH sem o POP correspondente?**

SP ficaria deslocado e RET poderia usar um dado salvo como endereço de retorno, desviando a execução para um lugar incorreto.

**Por que há PUSH DX em DESTACAR_VITORIA?**

Essa rotina usa MUL de 16 bits, que devolve o produto em DX:AX. Mesmo que a parte alta seja zero, DX é alterado e precisa ser preservado.

**Por que não usar MOVSB neste projeto?**

Não há uma cópia de sequência que o exija. LODSB e STOSB/STOSW já têm funções claras para ler tabelas/textos e preencher dados/vídeo.

**Como demonstrar a compatibilidade com 8086?**

Montar com `.8086` e `-0`, conferir as formas das instruções e examinar o código de máquina. A execução em um emulador x86 moderno, isoladamente, não prova que não houve instruções posteriores.

**O que acontece ao pressionar Esc no meio do jogo?**

A rotina da partida retorna ao menu, sem pontuar a partida abandonada. Uma nova escolha inicia uma matriz vazia.

**Por que os textos não têm acentos?**

O fonte é ASCII para não depender da página de códigos do editor ou montador antigo. As bordas CP437 são declaradas por números.

**Quais testes ainda dependem de outro ambiente?**

A montagem nos próprios MASM/TASM/EMU8086 e a execução em um 8086 físico. A validação exaustiva usa BIOS/DOS simulados, e o roteiro DOSBox injeta as teclas. Nenhum deles reproduz a temporização ou todas as características elétricas de um PC real; o uso manual da janela e do teclado físico também não foi verificado.

## 15. Sugestão de apresentação

1. Execute o menu e mostre os dois modos, incluindo a escolha de O para o computador começar.
2. Mostre `tabuleiro`, `combinacoes` e a relação entre índices e casas.
3. Faça uma jogada ocupada e uma tentativa de ultrapassar uma borda.
4. Complete uma vitória e explique a máscara verde e a atualização única do placar.
5. Demonstre o bloqueio do computador e acompanhe uma simulação pelo depurador.
6. Mostre o cálculo de `B800:DI`, uma palavra de caractere/atributo e um par PUSH/POP.
7. Reinicie, volte ao menu e encerre; apresente os testes realizados e seus limites.
