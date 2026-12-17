; JOGO DA VELHA - Intel 8086 original, DOS, modo texto 80 x 25.
; Sintaxe MASM/TASM; programa .COM, sem bibliotecas e sem macros.
; Fonte em ASCII: as bordas CP437 sao declaradas por seus valores numericos.
;
; Convencao: DS = CS (dados/codigo), ES = B800h (video), DF = 0.
; Salvo indicacao expressa, os procedimentos preservam os registradores
; gerais e de segmento. FLAGS nao sao preservados. CALL/RET sao proximos.

.8086
.model tiny
.code
org 100h

entrada:
    jmp inicio

; ---------------------------- DADOS ---------------------------------
tabuleiro          db 9 dup (0)   ; matriz: 0=vazio, 1=X, 2=O
marcas_vitoria     db 9 dup (0)   ; mascara visual, separada da matriz
combinacoes        db 0,1,2, 3,4,5, 6,7,8
                   db 0,3,6, 1,4,7, 2,5,8
                   db 0,4,8, 2,4,6
cantos             db 0,2,6,8
modo_jogo          db 1           ; 1=dupla, 2=computador
simbolo_humano     db 1
jogador_atual      db 1
posicao_selecionada db 4
total_jogadas      db 0
resultado          db 0           ; 0=andamento, 1=X, 2=O, 3=empate
linha_vencedora    db 255         ; 0..7; 255=nenhuma
aviso_ocupada      db 0
vitorias_x         dw 0           ; placar da sessao, compartilhado pelos modos
vitorias_o         dw 0
empates            dw 0
modo_video_anterior db 3
pagina_anterior    db 0
cursor_anterior    dw 0
posicao_cursor_anterior dw 0
numero_texto       db 5 dup (' '),0 ; decimal de 16 bits, alinhado a direita

texto_titulo       db 'JOGO DA VELHA',0
texto_subtitulo    db 'ASSEMBLY 8086  |  ORGANIZACAO DE COMPUTADORES',0
texto_menu_1       db '1 - Jogador contra jogador',0
texto_menu_2       db '2 - Jogador contra computador',0
texto_menu_3       db '3 - Como jogar',0
texto_menu_4       db '4 - Sair',0
texto_menu_rodape  db 'Escolha uma opcao de 1 a 4',0
texto_escolha      db 'ESCOLHA SEU SIMBOLO',0
texto_escolha_x    db 'X ou 1 - Jogar com X (voce comeca)',0
texto_escolha_o    db 'O ou 2 - Jogar com O (computador comeca)',0
texto_voltar      db 'ESC: voltar ao menu',0
texto_dupla        db 'JOGADOR X  VS  JOGADOR O',0
texto_humano_x     db 'VOCE: X  |  COMPUTADOR: O',0
texto_humano_o     db 'VOCE: O  |  COMPUTADOR: X',0
texto_vez_x        db 'VEZ DO JOGADOR X',0
texto_vez_o        db 'VEZ DO JOGADOR O',0
texto_vez_voce     db 'SUA VEZ',0
texto_vez_maquina  db 'VEZ DO COMPUTADOR',0
texto_ocupada      db 'Posicao ocupada! Escolha outra casa.',0
texto_controles    db 'SETAS: mover   ENTER: jogar   ESC: menu',0
texto_fim_controles db 'ENTER: nova partida   ESC: menu',0
texto_ganhou_x     db 'VITORIA DO JOGADOR X!',0
texto_ganhou_o     db 'VITORIA DO JOGADOR O!',0
texto_voce_ganhou  db 'VOCE VENCEU!',0
texto_voce_perdeu  db 'VOCE PERDEU! O COMPUTADOR VENCEU.',0
texto_empate       db 'EMPATE! NINGUEM VENCEU.',0
texto_placar_x     db 'VITORIAS X:',0
texto_placar_o     db 'VITORIAS O:',0
texto_placar_e     db 'EMPATES:',0
texto_ajuda_titulo db 'COMO JOGAR',0
texto_ajuda_1      db 'Forme uma linha de tres simbolos iguais.',0
texto_ajuda_2      db 'Valem as horizontais, verticais e diagonais.',0
texto_ajuda_3      db 'X sempre comeca. Depois, os turnos se alternam.',0
texto_ajuda_4      db 'Use as SETAS para selecionar e ENTER para jogar.',0
texto_ajuda_5      db 'Uma casa ocupada nao pode ser usada novamente.',0
texto_ajuda_6      db 'Contra o computador, escolha X ou O antes de jogar.',0
texto_ajuda_7      db 'A selecao tem fundo azul; a vitoria, fundo verde.',0
texto_ajuda_8      db 'Ao terminar: ENTER reinicia; ESC retorna ao menu.',0
texto_ajuda_9      db 'O placar dura ate sair. Partidas abandonadas nao contam.',0

; Cada linha do desenho tem 25 caracteres. Celulas: 7 x 3 caracteres.
borda_superior     db 218,7 dup (196),194,7 dup (196),194,7 dup (196),191,0
borda_intermediaria db 195,7 dup (196),197,7 dup (196),197,7 dup (196),180,0
borda_inferior     db 192,7 dup (196),193,7 dup (196),193,7 dup (196),217,0
linha_celulas      db 179,7 dup (' '),179,7 dup (' '),179,7 dup (' '),179,0

; ----------------------- FLUXO PRINCIPAL ----------------------------
inicio:
    mov ax,cs
    mov ds,ax
    cli                          ; SS:SP sao trocados como um par
    mov ss,ax
    mov sp,offset topo_pilha
    sti
    cld                          ; LODSB/STOSB/STOSW avancam os indices
    call INICIALIZAR_VIDEO

voltar_menu:
    call EXIBIR_MENU
    cmp al,'4'
    jne menu_ver_ajuda
    jmp FINALIZAR_PROGRAMA
menu_ver_ajuda:
    cmp al,'3'
    jne menu_jogar
    call EXIBIR_INSTRUCOES
    jmp voltar_menu
menu_jogar:
    call SELECIONAR_MODO
    jc voltar_menu
    call JOGAR_PARTIDA
    jmp voltar_menu

; ------------------------- VIDEO E TEXTO ----------------------------
; Entrada: nenhuma. Saida: ES=B800h. Modifica ES; preserva os demais.
; INT 10h/0Fh consulta modo/pagina; 03h consulta cursor; 00h muda modo;
; 01h configura cursor (bit 5 de CH oculta o cursor de hardware).
INICIALIZAR_VIDEO proc near
    push ax
    push bx
    push cx
    push dx
    mov ah,0Fh
    int 10h
    mov modo_video_anterior,al
    mov pagina_anterior,bh
    mov ah,03h
    int 10h
    mov cursor_anterior,cx
    mov posicao_cursor_anterior,dx
    mov ax,0003h
    int 10h
    mov ah,01h
    mov cx,2607h
    int 10h
    mov ax,0B800h
    mov es,ax
    pop dx
    pop cx
    pop bx
    pop ax
    ret
INICIALIZAR_VIDEO endp

; Entrada: nenhuma. Preenche 2000 palavras (caractere + atributo).
; Preserva todos os registradores; usa ES:DI e REP STOSW.
LIMPAR_TELA proc near
    push ax
    push cx
    push di
    xor di,di
    mov ax,0720h                 ; espaco, cinza sobre preto
    mov cx,2000
    rep stosw
    pop di
    pop cx
    pop ax
    ret
LIMPAR_TELA endp

; Entrada: DH=linha (0..24), DL=coluna (0..79). Saida: DI=deslocamento.
; Modifica somente DI. Endereco fisico = B8000h + 2*(linha*80+coluna).
CALCULAR_ENDERECO proc near
    push ax
    push bx
    push dx
    xor ax,ax
    mov al,dh
    mov bl,80
    mul bl                       ; AX = AL * BL; DX nao e alterado
    xor dh,dh
    add ax,dx
    shl ax,1                     ; 8086: deslocamento imediato somente 1
    mov di,ax
    pop dx
    pop bx
    pop ax
    ret
CALCULAR_ENDERECO endp

; Entrada: DS:SI=texto terminado em zero, DH=linha, DL=coluna, BL=cor.
; Preserva todos. O chamador garante que o texto cabe na linha.
ESCREVER_TEXTO proc near
    push ax
    push si
    push di
    call CALCULAR_ENDERECO
    mov ah,bl
escrever_proximo:
    lodsb                        ; AL <- DS:[SI]; SI <- SI+1
    or al,al
    jz escrever_fim
    stosw                        ; ES:[DI] <- AX; DI <- DI+2
    jmp escrever_proximo
escrever_fim:
    pop di
    pop si
    pop ax
    ret
ESCREVER_TEXTO endp

; Entrada: DS:SI=texto (ate 78 caracteres), DH=linha, BL=cor.
; Calcula coluna=(80-tamanho)/2. Preserva todos os registradores.
ESCREVER_CENTRALIZADO proc near
    push ax
    push cx
    push dx
    push di
    mov di,si
    xor cx,cx
medir_texto:
    cmp byte ptr [di],0
    je centralizar_texto
    inc di
    inc cx
    jmp medir_texto
centralizar_texto:
    mov ax,80
    sub ax,cx
    shr ax,1
    mov dl,al
    call ESCREVER_TEXTO
    pop di
    pop dx
    pop cx
    pop ax
    ret
ESCREVER_CENTRALIZADO endp

; Entrada: nenhuma. Desenha moldura de 80 x 25, titulo e subtitulo.
; Preserva todos. As escritas extremas ficam entre offsets 0 e 3998.
DESENHAR_MOLDURA proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    call LIMPAR_TELA
    xor di,di
    mov ax,09C9h                 ; canto superior esquerdo (201)
    stosw
    mov al,205
    mov cx,78
    rep stosw
    mov al,187
    stosw
    mov di,3840                  ; linha 24 * 160
    mov al,200
    stosw
    mov al,205
    mov cx,78
    rep stosw
    mov al,188
    stosw
    mov di,160
    mov cx,23
    mov al,186
moldura_laterais:
    mov es:[di],ax
    mov es:[di+158],ax
    add di,160
    loop moldura_laterais
    mov si,offset texto_titulo
    mov dh,1
    mov bl,0Fh
    call ESCREVER_CENTRALIZADO
    mov si,offset texto_subtitulo
    mov dh,2
    mov bl,08h
    call ESCREVER_CENTRALIZADO
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
DESENHAR_MOLDURA endp

; Entrada: AX=numero sem sinal, DH=linha, DL=coluna, BL=cor.
; Escreve cinco casas decimais, inclusive 65535. Preserva todos.
ESCREVER_NUMERO proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push dx                      ; coordenadas sobrevivem ao DIV
    push bx                      ; atributo sobrevive ao divisor BX
    mov di,offset numero_texto
    mov cx,5
numero_limpar:
    mov byte ptr [di],' '
    inc di
    loop numero_limpar
    dec di
    mov bx,10
numero_converter:
    xor dx,dx
    div bx                       ; AX=quociente, DX=resto (0..9)
    add dl,'0'
    mov [di],dl
    dec di
    or ax,ax
    jnz numero_converter
    pop bx
    pop dx
    mov si,offset numero_texto
    call ESCREVER_TEXTO
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
ESCREVER_NUMERO endp

; ---------------------------- MENUS --------------------------------
; Entrada: nenhuma. Saida: AX=tecla BIOS (AL=ASCII, AH=varredura).
; INT 16h/AH=00h espera uma tecla, sem eco. Preserva BX,CX,DX,SI,DI,BP.
LER_TECLADO proc near
    mov ah,00h
    int 16h
    ret
LER_TECLADO endp

; Entrada: nenhuma. Saida: AL='1'..'4'; ESC equivale a '4'. Modifica AX.
EXIBIR_MENU proc near
    push bx
    push dx
    push si
    call DESENHAR_MOLDURA
    mov bl,0Bh
    mov dh,7
    mov si,offset texto_menu_1
    call ESCREVER_CENTRALIZADO
    mov dh,10
    mov si,offset texto_menu_2
    call ESCREVER_CENTRALIZADO
    mov dh,13
    mov si,offset texto_menu_3
    call ESCREVER_CENTRALIZADO
    mov dh,16
    mov si,offset texto_menu_4
    call ESCREVER_CENTRALIZADO
    mov dh,22
    mov bl,07h
    mov si,offset texto_menu_rodape
    call ESCREVER_CENTRALIZADO
menu_esperar:
    call LER_TECLADO
    cmp al,27
    jne menu_validar
    mov al,'4'
menu_validar:
    cmp al,'1'
    jb menu_esperar
    cmp al,'4'
    ja menu_esperar
    pop si
    pop dx
    pop bx
    ret
EXIBIR_MENU endp

; Entrada: nenhuma. Saida: nenhuma. Preserva todos.
EXIBIR_INSTRUCOES proc near
    push ax
    push bx
    push cx
    push dx
    push si
    call DESENHAR_MOLDURA
    mov dh,4
    mov bl,0Eh
    mov si,offset texto_ajuda_titulo
    call ESCREVER_CENTRALIZADO
    mov si,offset texto_ajuda_1
    mov dh,7
    mov bl,07h
    mov cx,9
ajuda_linha:
    call ESCREVER_CENTRALIZADO
ajuda_proximo_texto:
    lodsb
    or al,al
    jnz ajuda_proximo_texto
    inc dh
    loop ajuda_linha
    mov si,offset texto_voltar
    mov dh,22
    call ESCREVER_CENTRALIZADO
ajuda_esperar:
    call LER_TECLADO
    cmp al,27
    jne ajuda_esperar
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
EXIBIR_INSTRUCOES endp

; Entrada: AL='1' ou '2'. Saida: CF=1 se ESC, CF=0 se confirmado.
; Atualiza modo_jogo e simbolo_humano. Preserva todos os registradores.
SELECIONAR_MODO proc near
    push ax
    push bx
    push dx
    push si
    sub al,'0'
    mov modo_jogo,al
    mov simbolo_humano,1
    cmp al,1
    je simbolo_confirmado
    call DESENHAR_MOLDURA
    mov bl,0Fh
    mov dh,6
    mov si,offset texto_escolha
    call ESCREVER_CENTRALIZADO
    mov bl,0Bh
    mov dh,10
    mov si,offset texto_escolha_x
    call ESCREVER_CENTRALIZADO
    mov bl,0Eh
    mov dh,13
    mov si,offset texto_escolha_o
    call ESCREVER_CENTRALIZADO
    mov bl,07h
    mov dh,22
    mov si,offset texto_voltar
    call ESCREVER_CENTRALIZADO
simbolo_esperar:
    call LER_TECLADO
    cmp al,27
    je simbolo_cancelado
    cmp al,'1'
    je simbolo_confirmado
    cmp al,'2'
    je simbolo_o
    and al,0DFh                  ; converte letras ASCII para maiusculas
    cmp al,'X'
    je simbolo_confirmado
    cmp al,'O'
    jne simbolo_esperar
simbolo_o:
    mov simbolo_humano,2
simbolo_confirmado:
    clc
    jmp simbolo_retorno
simbolo_cancelado:
    stc
simbolo_retorno:
    pop si
    pop dx
    pop bx
    pop ax
    ret
SELECIONAR_MODO endp

; ----------------------- ESTADO DA PARTIDA --------------------------
; Entrada: nenhuma. Zera os dois vetores adjacentes. Preserva todos.
LIMPAR_TABULEIRO proc near
    push ax
    push cx
    push di
    push es
    push ds
    pop es                       ; STOSB agora escreve nos dados
    mov di,offset tabuleiro
    xor ax,ax
    mov cx,18
    rep stosb
    pop es                       ; restaura ES=B800h
    pop di
    pop cx
    pop ax
    ret
LIMPAR_TABULEIRO endp

; Entrada: nenhuma. Reinicia a partida, mantendo modo/simbolo/placar.
; Preserva todos os registradores.
INICIALIZAR_PARTIDA proc near
    call LIMPAR_TABULEIRO
    mov jogador_atual,1
    mov posicao_selecionada,4
    mov total_jogadas,0
    mov resultado,0
    mov linha_vencedora,255
    mov aviso_ocupada,0
    ret
INICIALIZAR_PARTIDA endp

; Entrada: nenhuma. Loop da partida, incluindo revanche; ESC retorna.
; Preserva todos os registradores usados. Nao existe recursao.
JOGAR_PARTIDA proc near
    push ax
    call INICIALIZAR_PARTIDA
partida_atualizar:
    call DESENHAR_INTERFACE
    cmp resultado,0
    jne partida_encerrada
    cmp modo_jogo,2
    jne partida_ler
    mov al,jogador_atual
    cmp al,simbolo_humano
    je partida_ler
    call JOGADA_COMPUTADOR
    cmp al,255
    je partida_sem_casa          ; protecao; estado normal sempre tem vaga
    mov posicao_selecionada,al
    call REALIZAR_JOGADA
    jmp partida_atualizar
partida_sem_casa:
    call VERIFICAR_EMPATE
    cmp al,1
    jne partida_ler
    mov resultado,3
    call ATUALIZAR_PLACAR
    jmp partida_atualizar
partida_ler:
    call LER_TECLADO
    cmp al,27
    je partida_retornar
    cmp al,13
    je partida_confirmar
    call MOVER_SELECAO
    jmp partida_atualizar
partida_confirmar:
    mov al,posicao_selecionada
    call REALIZAR_JOGADA
    jmp partida_atualizar
partida_encerrada:
    call LER_TECLADO
    cmp al,27
    je partida_retornar
    cmp al,13
    jne partida_encerrada        ; setas nao alteram o jogo encerrado
    call INICIALIZAR_PARTIDA
    jmp partida_atualizar
partida_retornar:
    pop ax
    ret
JOGAR_PARTIDA endp

; Entrada: AH=varredura BIOS. Saida: atualiza selecao se for uma seta.
; Nao ha contorno entre linhas. Preserva todos os registradores.
MOVER_SELECAO proc near
    push ax
    push bx
    push dx
    mov dl,ah
    mov al,posicao_selecionada
    cmp dl,48h                   ; cima
    je mover_cima
    cmp dl,50h                   ; baixo
    je mover_baixo
    xor ah,ah
    mov bl,3
    div bl                       ; AL=linha, AH=coluna da selecao
    cmp dl,4Bh
    je mover_esquerda
    cmp dl,4Dh
    jne mover_fim
    cmp ah,2
    je mover_fim
    inc posicao_selecionada
    jmp mover_valido
mover_esquerda:
    cmp ah,0
    je mover_fim
    dec posicao_selecionada
    jmp mover_valido
mover_cima:
    cmp al,3
    jb mover_fim
    sub posicao_selecionada,3
    jmp mover_valido
mover_baixo:
    cmp al,6
    jae mover_fim
    add posicao_selecionada,3
mover_valido:
    mov aviso_ocupada,0
mover_fim:
    pop dx
    pop bx
    pop ax
    ret
MOVER_SELECAO endp

; Entrada: AL=indice. Saida: CF=0 se livre, CF=1 se invalido/encerrado.
; Preserva todos os registradores. O indice so e usado apos o limite.
VALIDAR_JOGADA proc near
    push bx
    cmp resultado,0
    jne jogada_invalida
    cmp al,9
    jae jogada_invalida
    xor bx,bx
    mov bl,al
    cmp tabuleiro[bx],0
    jne jogada_invalida
    clc
    pop bx
    ret
jogada_invalida:
    stc
    pop bx
    ret
VALIDAR_JOGADA endp

; Entrada: AL=indice. Atualiza matriz, verifica fim e alterna se preciso.
; Preserva todos os registradores. Placar atualizado somente nesta
; transicao para resultado final; redesenhar a tela nunca soma pontos.
REALIZAR_JOGADA proc near
    push ax
    push bx
    call VALIDAR_JOGADA
    jnc jogada_aceita
    mov aviso_ocupada,1
    jmp jogada_retorno
jogada_aceita:
    xor bx,bx
    mov bl,al
    mov al,jogador_atual
    mov tabuleiro[bx],al
    inc total_jogadas
    mov aviso_ocupada,0
    call VERIFICAR_VITORIA
    or al,al
    jz jogada_ver_empate
    mov resultado,al
    mov linha_vencedora,ah
    call DESTACAR_VITORIA
    call ATUALIZAR_PLACAR
    jmp jogada_retorno
jogada_ver_empate:
    call VERIFICAR_EMPATE
    cmp al,1
    jne jogada_alternar
    mov resultado,3
    call ATUALIZAR_PLACAR
    jmp jogada_retorno
jogada_alternar:
    call ALTERNAR_JOGADOR
jogada_retorno:
    pop bx
    pop ax
    ret
REALIZAR_JOGADA endp

; Entrada: nenhuma. Troca 1 por 2 e 2 por 1. Preserva todos.
ALTERNAR_JOGADOR proc near
    push ax
    mov al,3
    sub al,jogador_atual
    mov jogador_atual,al
    pop ax
    ret
ALTERNAR_JOGADOR endp

; Entrada: tabuleiro. Saida: AL=0 ou vencedor (1/2), AH=linha (0..7)
; ou 255 se nao houver vencedor. Modifica AX; preserva os demais.
; Esta rotina apenas consulta a matriz: tambem serve para as simulacoes.
VERIFICAR_VITORIA proc near
    push bx
    push cx
    push dx
    push si
    mov si,offset combinacoes
    mov cx,8
    xor dx,dx                    ; DL = numero da combinacao
vitoria_proxima:
    xor bx,bx
    mov bl,[si]
    mov al,tabuleiro[bx]
    or al,al
    jz vitoria_avancar
    mov bl,[si+1]
    cmp al,tabuleiro[bx]
    jne vitoria_avancar
    mov bl,[si+2]
    cmp al,tabuleiro[bx]
    jne vitoria_avancar
    mov ah,dl
    jmp vitoria_retorno
vitoria_avancar:
    add si,3
    inc dl
    loop vitoria_proxima
    mov ax,0FF00h
vitoria_retorno:
    pop si
    pop dx
    pop cx
    pop bx
    ret
VERIFICAR_VITORIA endp

; Entrada: tabuleiro. Saida: AL=1 se todas ocupadas; AL=0 se ha vaga.
; Modifica AX; preserva os demais. Chamado sempre depois da vitoria.
VERIFICAR_EMPATE proc near
    push cx
    push si
    mov si,offset tabuleiro
    mov cx,9
empate_proxima:
    cmp byte ptr [si],0
    je empate_nao
    inc si
    loop empate_proxima
    mov al,1
    jmp empate_retorno
empate_nao:
    xor al,al
empate_retorno:
    pop si
    pop cx
    ret
VERIFICAR_EMPATE endp

; Entrada: linha_vencedora valida (0..7). Marca suas tres casas.
; Preserva todos. A mascara evita alterar a representacao 0/1/2.
DESTACAR_VITORIA proc near
    push ax
    push bx
    push cx
    push dx
    push si
    xor ax,ax
    mov al,linha_vencedora
    mov bx,3
    mul bx
    mov si,offset combinacoes
    add si,ax
    mov cx,3
destacar_proxima:
    lodsb
    xor bx,bx
    mov bl,al
    mov marcas_vitoria[bx],1
    loop destacar_proxima
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
DESTACAR_VITORIA endp

; Entrada: resultado=1,2,3. Soma uma vez; saturacao em 65535 evita
; que um placar de 16 bits volte a zero. Preserva todos.
ATUALIZAR_PLACAR proc near
    push bx
    mov bx,offset vitorias_x
    cmp resultado,1
    je placar_incrementar
    mov bx,offset vitorias_o
    cmp resultado,2
    je placar_incrementar
    cmp resultado,3
    jne placar_fim
    mov bx,offset empates
placar_incrementar:
    cmp word ptr [bx],0FFFFh
    je placar_fim
    inc word ptr [bx]
placar_fim:
    pop bx
    ret
ATUALIZAR_PLACAR endp

; ---------------------- COMPUTADOR SEM MINIMAX ----------------------
; Entrada: DL=simbolo a testar (1/2). Saida: AL=indice que ganha ou 255.
; Modifica AX; preserva os demais. Simula SO em vagas e desfaz antes
; de sair; nao altera turno, contador, resultado, destaque nem placar.
BUSCAR_JOGADA_DECISIVA proc near
    push cx
    push si
    xor si,si
    mov cx,9
buscar_simular:
    cmp tabuleiro[si],0
    jne buscar_avancar
    mov tabuleiro[si],dl
    call VERIFICAR_VITORIA
    mov tabuleiro[si],0
    cmp al,dl
    je buscar_encontrada
buscar_avancar:
    inc si
    loop buscar_simular
    mov al,255
    jmp buscar_retorno
buscar_encontrada:
    mov ax,si
buscar_retorno:
    pop si
    pop cx
    ret
BUSCAR_JOGADA_DECISIVA endp

; Entrada: jogador_atual=computador. Saida: AL=indice livre, ou 255.
; Modifica AX; preserva os demais. Prioridade deterministica:
; ganhar -> bloquear -> centro -> cantos 0,2,6,8 -> primeira vaga.
JOGADA_COMPUTADOR proc near
    push bx
    push cx
    push dx
    push si
    mov dl,jogador_atual
    call BUSCAR_JOGADA_DECISIVA
    cmp al,255
    jne computador_retorno
    mov dl,3
    sub dl,jogador_atual
    call BUSCAR_JOGADA_DECISIVA
    cmp al,255
    jne computador_retorno
    cmp tabuleiro[4],0
    jne computador_cantos
    mov al,4
    jmp computador_retorno
computador_cantos:
    mov si,offset cantos
    mov cx,4
computador_proximo_canto:
    lodsb
    xor bx,bx
    mov bl,al
    cmp tabuleiro[bx],0
    je computador_retorno
    loop computador_proximo_canto
    xor bx,bx
    mov cx,9
computador_vaga:
    cmp tabuleiro[bx],0
    je computador_vaga_encontrada
    inc bx
    loop computador_vaga
    mov al,255
    jmp computador_retorno
computador_vaga_encontrada:
    mov ax,bx
computador_retorno:
    pop si
    pop dx
    pop cx
    pop bx
    ret
JOGADA_COMPUTADOR endp

; ----------------------- DESENHO DA PARTIDA -------------------------
; Entrada: AL=indice, BL=atributo. Pinta area 7 x 3 da casa e seu
; simbolo central. Preserva todos. Divisao por 3 converte indice em
; linha/coluna: topo=6+4*linha; esquerda=28+8*coluna.
PINTAR_CASA proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    xor ah,ah
    mov si,ax                    ; guarda indice logico
    mov cl,3
    div cl                       ; AL=linha, AH=coluna
    mov dl,ah
    shl al,1
    shl al,1
    add al,6
    mov dh,al
    shl dl,1
    shl dl,1
    shl dl,1
    add dl,28
    call CALCULAR_ENDERECO
    push di                      ; inicio da primeira linha da casa
    mov ah,bl
    mov al,' '
    mov dx,3
pintar_linha:
    mov cx,7
    rep stosw
    add di,146                   ; 160 - 7*2: mesma coluna, linha seguinte
    dec dx
    jnz pintar_linha
    pop di
    add di,166                   ; linha seguinte + tres colunas
    mov al,tabuleiro[si]
    cmp al,1
    je pintar_x
    cmp al,2
    jne pintar_fim
    mov al,'O'
    jmp pintar_simbolo
pintar_x:
    mov al,'X'
pintar_simbolo:
    stosw
pintar_fim:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
PINTAR_CASA endp

; Entrada: estado da partida. Preserva todos. Desenha grade e nove casas.
DESENHAR_TABULEIRO proc near
    push ax
    push bx
    push cx
    push dx
    push si
    mov dl,27
    mov dh,5
    mov bl,07h
    mov si,offset borda_superior
    call ESCREVER_TEXTO
    mov dh,6
    mov cx,11
tabuleiro_linha:
    mov si,offset linha_celulas
    cmp dh,9
    je tabuleiro_divisoria
    cmp dh,13
    jne tabuleiro_escrever
tabuleiro_divisoria:
    mov si,offset borda_intermediaria
tabuleiro_escrever:
    call ESCREVER_TEXTO
    inc dh
    loop tabuleiro_linha
    mov si,offset borda_inferior
    call ESCREVER_TEXTO          ; DH=17
    xor si,si
tabuleiro_casa:
    mov bl,0Bh                   ; X: ciano claro
    cmp tabuleiro[si],2
    jne tabuleiro_cor_fundo
    mov bl,0Eh                   ; O: amarelo
tabuleiro_cor_fundo:
    cmp marcas_vitoria[si],0
    je tabuleiro_ver_selecao
    or bl,20h                    ; verde: sequencia vencedora
    jmp tabuleiro_pintar
tabuleiro_ver_selecao:
    cmp resultado,0
    jne tabuleiro_pintar
    mov ax,si
    cmp al,posicao_selecionada
    jne tabuleiro_pintar
    or bl,10h                    ; azul: selecao atual
tabuleiro_pintar:
    mov ax,si
    call PINTAR_CASA
    inc si
    cmp si,9
    jb tabuleiro_casa
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
DESENHAR_TABULEIRO endp

; Entrada: estado. Desenha interface inteira; preserva todos.
; A tela e pequena: redesenhar simplifica a separacao logica/visual.
DESENHAR_INTERFACE proc near
    push ax
    push bx
    push dx
    push si
    call DESENHAR_MOLDURA
    mov si,offset texto_dupla
    cmp modo_jogo,1
    je interface_modo
    mov si,offset texto_humano_x
    cmp simbolo_humano,1
    je interface_modo
    mov si,offset texto_humano_o
interface_modo:
    mov dh,3
    mov bl,0Eh
    call ESCREVER_CENTRALIZADO
    call DESENHAR_TABULEIRO
    call EXIBIR_RESULTADO
    mov dh,21
    mov bl,07h
    mov dl,10
    mov si,offset texto_placar_x
    call ESCREVER_TEXTO
    mov dl,21
    mov ax,vitorias_x
    call ESCREVER_NUMERO
    mov dl,31
    mov si,offset texto_placar_o
    call ESCREVER_TEXTO
    mov dl,42
    mov ax,vitorias_o
    call ESCREVER_NUMERO
    mov dl,52
    mov si,offset texto_placar_e
    call ESCREVER_TEXTO
    mov dl,61
    mov ax,empates
    call ESCREVER_NUMERO
    mov si,offset texto_controles
    cmp resultado,0
    je interface_controles
    mov si,offset texto_fim_controles
interface_controles:
    mov dh,23
    mov bl,07h
    call ESCREVER_CENTRALIZADO
    pop si
    pop dx
    pop bx
    pop ax
    ret
DESENHAR_INTERFACE endp

; Entrada: resultado/modo/turno. Mostra status na linha 19 e eventual
; aviso na 20. Preserva todos; nao altera resultado nem placar.
EXIBIR_RESULTADO proc near
    push ax
    push bx
    push dx
    push si
    mov bl,0Fh
    mov dh,19
    cmp resultado,0
    jne resultado_final
    mov si,offset texto_vez_x
    cmp jogador_atual,1
    je resultado_ver_modo
    mov si,offset texto_vez_o
resultado_ver_modo:
    cmp modo_jogo,1
    je resultado_escrever
    mov si,offset texto_vez_voce
    mov al,jogador_atual
    cmp al,simbolo_humano
    je resultado_escrever
    mov si,offset texto_vez_maquina
    jmp resultado_escrever
resultado_final:
    mov bl,0Ah
    mov si,offset texto_empate
    cmp resultado,3
    je resultado_escrever
    mov si,offset texto_ganhou_x
    cmp resultado,1
    je resultado_final_modo
    mov si,offset texto_ganhou_o
resultado_final_modo:
    cmp modo_jogo,1
    je resultado_escrever
    mov si,offset texto_voce_ganhou
    mov al,resultado
    cmp al,simbolo_humano
    je resultado_escrever
    mov si,offset texto_voce_perdeu
    mov bl,0Ch
resultado_escrever:
    call ESCREVER_CENTRALIZADO
    cmp aviso_ocupada,0
    je resultado_retorno
    mov dh,20
    mov bl,0Ch
    mov si,offset texto_ocupada
    call ESCREVER_CENTRALIZADO
resultado_retorno:
    pop si
    pop dx
    pop bx
    pop ax
    ret
EXIBIR_RESULTADO endp

; Entrada: nenhuma. Nao retorna. Restaura modo/pagina e cursor anteriores
; (o conteudo antigo da tela nao e salvo). INT 21h/4Ch termina no DOS.
FINALIZAR_PROGRAMA proc near
    xor ah,ah
    mov al,modo_video_anterior
    int 10h
    mov ah,05h
    mov al,pagina_anterior
    int 10h
    mov ah,01h
    mov cx,cursor_anterior
    int 10h
    mov ah,02h
    mov bh,pagina_anterior
    mov dx,posicao_cursor_anterior
    int 10h
    mov ax,4C00h
    int 21h
FINALIZAR_PROGRAMA endp

; Pilha interna de 512 bytes. Nao e necessario reservar outro segmento
; em um .COM. O fluxo termina antes desta area; ela nunca e executada.
    even
base_pilha db 512 dup (0)
topo_pilha label word

end entrada
