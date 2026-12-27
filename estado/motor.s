; Save state: roda dentro do jogo, no banco $40 (bloco 4), visto em $4000. Chamado a cada aviso de quadro por um desvio de 15 bytes no banco 0.
; SELECT+cima guarda no PCEPLUS/SALVOS.DAT; SELECT+baixo volta; SELECT+lado abre o menu do jogo (no fim deste arquivo). So grava dentro desse arquivo, depois de conferir a marca.
; Vaga do jogo no SALVOS.DAT (384 setores, 352 usados): 0 marca; 1 rascunho; duas copias em 2 e 162: cabecalho, 16 setores de RAM, 128 de VRAM, 2 de cores.
; O cabecalho so vale depois de tudo gravado. A pilha do jogo pode ser curta (no R-Type, 60 bytes): usamos no maximo uns 25.
; Os 512 primeiros bytes da RAM vao para o rascunho antes de qualquer uso, e voltam no fim.
R_SPI   = $E000
R_STATE = $E004
R_KEY1  = $E005
R_CFG   = $E006
R_MAP   = $E007
R_SPICFG= $E008
R_KEY2  = $E00A
PMIN    = 22                    ; pilha livre para comecar, ja com X e Y guardados: gastamos 18 (medido); sobram 4
V       = $20B0                 ; nossas variaveis, livres depois do rascunho
arg     = V                     ; 4
seto    = V+4                   ; 2 setor dentro do arquivo
ps      = V+6
acao    = V+7                   ; 0 guarda, 1 volta, 2 menu
cop     = V+8                   ; copia em uso
seq     = V+9
val0    = V+10                  ; 2 as copias valem?
seq0    = V+12                  ; 2
n       = V+14
pt      = V+15                  ; 2
base    = V+17                  ; 2 primeiro setor da copia
cor     = V+19                  ; 4 cores 0 e 256
mp      = V+23                  ; 4
im      = V+27
; onde o jogo estava escrevendo na VRAM: o console nao deixa ler. Ver acham
ma      = V+60                  ; 2 endereco
mlat    = V+62                  ; byte baixo ja entregue, a espera do alto
mfl     = V+63                  ; "M" = achado
xe      = V+64                  ; 4 "ou exclusivo" das palavras pares e das impares
t1      = V+68                  ; 4 o mesmo, antes da marca
mv      = V+72                  ; 2 a marca
mach    = V+74

        .code
        .bank   0
        .org    $4000
        jmp     rapido                  ; os jogos de "calma" entram direto em quadro: gerar.py troca este endereco
        jmp     curto                   ; $4003: entrada do desvio curto
        jmp     curtov                  ; $4006: e a volta dele. Fica na pilha guardada no ponto: nunca mudar de lugar
        .org    $4010
        db      "PCE-PLUS MOTOR 2"
lugar:  db      0                       ; $4020: setores por bloco do cartao (8 a 128), posto pelo menu
qtema:  db      0                       ; $4021: tema do menu (0 a 2), posto pelo menu
qling:  db      0,0                     ; $4022: 2 = textos em ingles
hc:     db      0                       ; $4024: cartao endereca por setor
amarca: db      0,0,0,0                 ; $4025: parametro pronto para ler a marca
arasc:  db      0,0,0,0                 ; $4029: e para gravar o rascunho
larmem: db      0                       ; $402D: tempos da VRAM deste jogo (registrador 9, 4 bits de baixo), posto por gerar.py
centro: db      0                       ; $402E: colunas a pular para centralizar o menu na largura da tela deste jogo
        .org    $4030                   ; ficha do jogo, como no TRAPACAS.DAT
        ds      16
        .org    $4040
; quase sempre SELECT nao esta apertado sozinho: sai logo. Muitos jogos trocam o cenario no meio da tela, e um atraso de uma linha os faz perder a vez
rapido: stz     $1000
        pha
        pla
        nop
        nop
        lda     $1000
        and     #$0F
        cmp     #$0B
        beq     quadro
        rts
quadro: phx
        phy
        jsr     botoes
        cmp     #$0B                    ; so SELECT
        beq     .lg1
        jmp     qfim
.lg1:
        cpx     #$0E
        beq     .g
        cpx     #$0B
        beq     .lg2
        cpx     #$0D                    ; direita ou esquerda: menu
        beq     .lg4
        cpx     #$07
        beq     .lg4
        jmp     qfim
.lg4:   lda     #2
        bra     .v
.lg2:
        lda     #1
        bra     .v
.g:     lda     #0
.v:     tsx                             ; pilha do jogo quase cheia agora: tenta no proximo quadro
        cpx     #PMIN
        bcs     .pc
        jmp     qfim
.pc:    pha                             ; o que fazer
        lda     #$A5                    ; libera os registradores do cartucho
        sta     R_KEY1
        lda     #$56
        sta     R_KEY2
        stz     R_CFG
        lda     #1
        sta     R_SPICFG
        lda     #$43
        sta     R_MAP
        lda     #3
        sta     R_SPICFG
        jsr     rasc
        beq     .lr
        jmp     mal                     ; nem comecou: avisa e o jogo segue
.lr:
        tsx
        stx     <ps
        lda     $2101,x
        sta     <acao
        jmp     faz
; aqui a RAM e a pilha ja sao as do jogo, na hora em que guardou
certo:  jsr     sincro
        jsr     regs
sai:    lda     $1403                   ; o temporizador correu enquanto guardavamos: recomeca do inicio e esquece o aviso,
        and     #4                      ; senao a musica do jogo, interrompida no meio, seria chamada de novo por cima dela mesma
        beq     .nt
        stz     $0C01
        lda     #1
        sta     $0C01
        sta     $1403
.nt:    pla
        ldx     #13                     ; tranca o cartucho por uma rotina na pilha
.t:     lda     tranca,x
        pha
        dex
        bpl     .t
        tsx
        lda     #high(.volta-1)
        pha
        lda     #low(.volta-1)
        pha
        lda     #$21                    ; rts "volta" para a rotina: endereco dela - 1 = S de antes
        pha
        phx
        rts
.volta: tsx
        txa
        clc
        adc     #14
        tax
        txs
qfim:   ply
        plx
        rts
; desvio curto, para jogos sem 18 bytes livres: pha, tma#2, pha, lda#banco, tam#2, jmp $4003. A saida do jogo e montada na pilha, abaixo de tudo:
; plx, pla, tam#2, pla, jmp interrupcao do jogo. Com as interrupcoes fechadas ninguem escreve por cima
curto:  lda     #$40
        pha
        lda     #$05
        pha
        jmp     $4000
curtov: phx
        lda     #$21
        pha
        pha
        lda     $403B
        pha
        lda     $403A
        pha
        lda     #$4C                    ; de tras para a frente: jmp, pla, tam #2, pla, plx
        pha
        lda     #$68
        pha
        ldx     #$04
        phx
        ldx     #$53
        phx
        pha
        lda     #$FA
        pha
        tsx
        txa
        sta     $2109,x
        clc
        adc     #8
        tax
        txs
        rts
tranca: lda     #3                      ; mesma ordem usada ao abrir um jogo; roda na RAM, como no menu original
        sta     R_CFG
        lda     #$43
        sta     R_MAP
        stz     R_KEY1
        rts

; nao deu nem para comecar: fundo vermelho ate soltar SELECT, so com a pilha
mal:    jsr     .z
        lda     $0404
        pha
        lda     $0405
        pha
        jsr     .z
        lda     #$38
        sta     $0404
        stz     $0405
        jsr     espera
.q:     jsr     botoes
        and     #4
        beq     .q
        jsr     .z
        plx
        pla
        sta     $0404
        stx     $0405
        jmp     sai
.z:     stz     $0402
        stz     $0403
        rts

; confere a marca do arquivo e grava os 512 primeiros bytes da RAM no rascunho. So registradores. Z=1 ok
rasc:   lda     #$51
        clx
        jsr     cmdr
        bne     .f
        cly
.w:     jsr     spi_ff
        cmp     #$FE
        beq     .m
        iny
        bne     .w
.w2:    jsr     spi_ff
        cmp     #$FE
        beq     .m0
        iny
        bne     .w2
        bra     .f
.m0:    cly
.m:     clx
        cly
.m1:    jsr     spi_ff
        cmp     marca,x
        beq     .m2
        iny
.m2:    inx
        cpx     #16
        bne     .m1
        phy
        ldy     #high(496)
        ldx     #low(496)
        jsr     pula
        ply
        cpy     #0
        bne     .f
        lda     #$58
        ldx     #4
        jsr     cmdr
        bne     .f
        jsr     spi_ff
        lda     #$FE
        jsr     spi
        clx
.a:     lda     $2000,x
        jsr     spi
        inx
        bne     .a
.b:     lda     $2100,x
        jsr     spi
        inx
        bne     .b
        jmp     grf
.f:     jsr     solta
        lda     #1
        rts
; A = comando, X = 0 marca, 4 rascunho
cmdr:   pha
        jsr     solta
        lda     R_SPICFG
        and     #$FE
        sta     R_SPICFG
        jsr     spi_ff
        pla
        jsr     spi
        ldy     #4
.a:     lda     amarca,x
        jsr     spi
        inx
        dey
        bne     .a
        lda     #$FF
        jsr     spi
        cly
.r:     jsr     spi_ff
        cmp     #$80
        bcc     .ok
        dey
        bne     .r
.ok:    cmp     #0
        rts

; A = I, II, SELECT, RUN; X = direcoes (0 = apertado). Le duas vezes: o controle de 6 botoes alterna, e o jogo tem de achar a mesma vez
botoes: jsr     .le
        cpx     #0
        beq     .s
        phx
        pha
        jsr     .le
        pla
        plx
        rts
.s:
.le:    lda     #1
        sta     $1000
        lda     #3
        sta     $1000
        lda     #1
        sta     $1000
        pha
        pla
        nop
        nop
        lda     $1000
        and     #$0F
        tax
        stz     $1000
        pha
        pla
        nop
        nop
        lda     $1000
        and     #$0F
        rts

faz:    stz     <mfl
        jsr     abre
        bne     ferr
        lda     <acao
        cmp     #1
        beq     .na
        jsr     acham
.na:    lda     <acao
        cmp     #2
        bcc     .nm
        jsr     mjogo
        cmp     #2
        beq     fcon                    ; continuar
        bcs     ferr
        sta     <acao
.nm:    lda     <acao
        bne     .vo
        jsr     guarda
        bne     ferr
        ldx     #$C0                    ; verde
        lda     #$01
        bra     ffim
.vo:    lda     <val0                   ; nada guardado?
        ora     <val0+1
        beq     ferr
        jsr     volta
; a volta parou no meio: tenta de novo ate dar (o jogo ja nao esta inteiro na memoria)
.de:    jsr     espera
        jsr     volta
        bra     .de
ferr:   ldx     #$38                    ; vermelho
        lda     #$00
ffim:   jsr     mostra
fcon:   jsr     poem
fsem:   lda     #1                      ; o comeco da RAM volta do rascunho
        sta     <seto
        stz     <seto+1
        jsr     final
        jsr     espera
        bra     fsem

; descobre onde o jogo estava escrevendo na VRAM (o endereco e o byte baixo ja entregue nao se leem). Se o jogo foi interrompido no
; meio de uma carga, tem de seguir dali. Escreve duas palavras no lugar, procura a segunda, que nao existia, e repoe as duas pelo "ou exclusivo"
acham:  st0     #5                      ; avanco de 1; o jogo tem o dele de volta em regs
        stz     $0003
        lda     #$C3
        sta     <mv
        lda     #$5A
        sta     <mv+1
.p:     jsr     somav
        bcc     .q
        lda     <mv                     ; esta marca ja existe na VRAM: outra
        adc     #$34
        sta     <mv
        bra     .p
.q:     ldx     #3
.c:     lda     <xe,x
        sta     <t1,x
        dex
        bpl     .c
        st0     #2
        lda     <mv+1                   ; so o byte alto: o baixo e o que o jogo ja tinha entregue
        eor     #$FF
        sta     $0003
        lda     <mv
        sta     $0002
        lda     <mv+1
        sta     $0003
        jsr     somav
        bcs     .a
        stz     <ma                     ; fora da VRAM
        lda     #$80
        sta     <ma+1
.a:     lda     <ma                     ; a primeira palavra
        bne     .a1
        dec     <ma+1
.a1:    dec     <ma
        lda     <ma
        and     #1
        asl     a
        tax
        st0     #1
        jsr     .end
        st0     #2
        lda     $0002
        sta     <mlat
        eor     <t1,x
        eor     <xe,x
        tay
        lda     $0003
        eor     <t1+1,x
        eor     <xe+1,x
        pha
        st0     #0
        jsr     .end
        st0     #2
        sty     $0002
        pla
        sta     $0003
        txa
        eor     #2
        tax
        lda     <mv
        eor     <t1,x
        eor     <xe,x
        sta     $0002
        lda     <mv+1
        eor     <t1+1,x
        eor     <xe+1,x
        sta     $0003
        lda     #'M'
        sta     <mfl
        rts
.end:   lda     <ma
        sta     $0002
        lda     <ma+1
        sta     $0003
        rts
; <xe da VRAM inteira. C=1: a marca <mv esta em <ma
somav:  ldx     #3
.z:     stz     <xe,x
        dex
        bpl     .z
        stz     <mach
        stz     <n
        st0     #1
        st1     #0
        st2     #0
        st0     #2
.g:     ldy     #128
.w:     lda     $0002
        tax
        eor     <xe
        sta     <xe
        lda     $0003
        cmp     <mv+1
        beq     .t0
.r0:    eor     <xe+1
        sta     <xe+1
        lda     $0002
        tax
        eor     <xe+2
        sta     <xe+2
        lda     $0003
        cmp     <mv+1
        beq     .t1
.r1:    eor     <xe+3
        sta     <xe+3
        dey
        bne     .w
        inc     <n
        bpl     .g
        lsr     <mach
        rts
.t0:    cpx     <mv
        bne     .r0
        jsr     .onde
        bra     .r0
.t1:    cpx     <mv
        bne     .r1
        jsr     .onde
        inc     <ma
        bra     .r1
.onde:  lda     #1
        sta     <mach
        lda     <n
        sta     <ma+1
        tya
        eor     #$FF
        sec
        adc     #128
        asl     a
        sta     <ma
        lda     <mv+1
        rts
; o jogo volta a escrever de onde parou. Nada mais pode mexer na VRAM depois daqui
poem:   lda     <mfl
        cmp     #'M'
        bne     .x
        st0     #0
        lda     <ma
        sta     $0002
        lda     <ma+1
        sta     $0003
        st0     #2
        lda     <mlat
        sta     $0002
.x:     rts

espera: ldy     #0
.a:     ldx     #0
.b:     dex
        bne     .b
        dey
        bne     .a
        rts

; cor de aviso no fundo ate soltar SELECT (pelo menos 12 quadros)
mostra: phx
        pha
        jsr     .z
        lda     $0404
        sta     <cor
        lda     $0405
        sta     <cor+1
        jsr     .u
        lda     $0404
        sta     <cor+2
        lda     $0405
        sta     <cor+3
        pla
        sta     <n
        plx
        jsr     .z
        stx     $0404
        lda     <n
        sta     $0405
        jsr     .u
        stx     $0404
        lda     <n
        sta     $0405
        lda     #12
        sta     <n
        st0     #5                      ; o aviso de quadro pode estar desligado pelo jogo agora (Legendary Axe): sem ele a espera nao acaba
        st1     #$C8
.q:     lda     $0000
        and     #$20
        beq     .q
        jsr     botoes
        ldy     <n
        beq     .s
        dec     <n
        bra     .q
.s:     and     #4
        beq     .q
        jsr     .z
        lda     <cor
        sta     $0404
        lda     <cor+1
        sta     $0405
        jsr     .u
        lda     <cor+2
        sta     $0404
        lda     <cor+3
        sta     $0405
        rts
.z:     stz     $0402
        stz     $0403
        rts
.u:     stz     $0402
        lda     #1
        sta     $0403
        rts

; deixa o aviso de quadro recem-chegado e so ele, como o jogo espera
sincro: st0     #6                      ; sem aviso de linha
        st1     #0
        st2     #0
        st0     #5                      ; idem; o valor do jogo volta em regs
        st1     #$C8
.a:     lda     $0000
        and     #$20
        beq     .a
        ldy     #12                     ; passa o fim da copia da camada movel
        clx
.b:     dex
        bne     .b
        dey
        bne     .b
        lda     $0000
.c:     lda     $1403
        and     #2
        beq     .c
        rts

; confere a marca do arquivo e le os dois cabecalhos. Z=1 ok
abre:   stz     <seto
        stz     <seto+1
        jsr     lei
        bne     .x
        clx
        stz     <n
.m:     jsr     spi_ff
        cmp     marca,x
        beq     .m2
        inc     <n
.m2:    inx
        cpx     #16
        bne     .m
        ldy     #high(496)
        ldx     #low(496)
        jsr     pula
        lda     <n
        bne     .x
        lda     #1
        jsr     .cab
        bne     .x
        lda     #0
        jsr     .cab
.x:     rts
.cab:   sta     <cop
        jsr     posic
        jsr     lei
        bne     .y
        ldx     <cop
        stz     <val0,x
        cly
        stz     <n
.c:     jsr     spi_ff
        cmp     mcab,y
        beq     .c2
        inc     <n
.c2:    iny
        cpy     #4
        bne     .c
        jsr     spi_ff
        ldx     <cop
        sta     <seq0,x
        lda     <n
        bne     .c3
        inc     <val0,x
.c3:    ldy     #6
.c4:    jsr     spi_ff
        dey
        bne     .c4
.c5:    jsr     spi_ff                  ; e deste jogo?
        cmp     $4030,y
        beq     .c6
        ldx     <cop
        stz     <val0,x
.c6:    iny
        cpy     #4
        bne     .c5
        ldy     #high(497)
        ldx     #low(497)
        jsr     pula
        lda     #0
.y:     rts
; sec = base = cabecalho da copia <cop
posic:  lda     #2
        ldx     <cop
        beq     .a
        lda     #162
.a:     sta     <seto
        sta     <base
        stz     <seto+1
        rts
prox:   inc     <seto
        bne     .x
        inc     <seto+1
.x:     rts

; guarda na copia mais velha. Z=1 ok
guarda: stz     <cop
        lda     <val0
        beq     .c
        inc     <cop
        lda     <val0+1
        beq     .c
        lda     <seq0+1                 ; as duas valem: a mais velha
        sec
        sbc     <seq0
        bmi     .c
        stz     <cop
.c:     lda     <cop                    ; vez nova = a da outra copia + 1
        eor     #1
        tax
        lda     <seq0,x
        inc     a
        sta     <seq
        jsr     posic
        lda     #0
        jsr     cabec                   ; deixa de valer
        beq     .lg1
        jmp     .x
.lg1:
        jsr     prox                    ; RAM; os primeiros 512 bytes ficam para o fim
        lda     #$22
        sta     <pt+1
        stz     <pt
        lda     #15
        sta     <n
.r:     jsr     prox
        jsr     gri
        beq     .lg3
        jmp     .x
.lg3:
        ldx     #2
.r1:    cly
.r2:    lda     [pt],y
        jsr     spi
        iny
        bne     .r2
        inc     <pt+1
        dex
        bne     .r1
        jsr     grf
        beq     .lg4
        jmp     .x
.lg4:
        dec     <n
        bne     .r
        st0     #5                      ; VRAM de um em um
        stz     $0003
        stz     <n
.v:     jsr     prox
        jsr     gri
        beq     .lg5
        jmp     .x
.lg5:
        st0     #1
        st1     #0
        lda     <n
        sta     $0003
        st0     #2
        cly
.v1:    lda     $0002
        jsr     spi
        lda     $0003
        jsr     spi
        iny
        bne     .v1
        jsr     grf
        beq     .lg6
        jmp     .x
.lg6:
        inc     <n
        bpl     .v
        stz     $0402                   ; cores
        stz     $0403
        lda     #2
        sta     <n
.k:     jsr     prox
        jsr     gri
        bne     .x
        cly
.k1:    lda     $0404
        jsr     spi
        lda     $0405
        jsr     spi
        iny
        bne     .k1
        jsr     grf
        bne     .x
        dec     <n
        bne     .k
        lda     #1                      ; rascunho -> $2200 -> copia; depois $2200 volta
        sta     <seto
        stz     <seto+1
        jsr     leb
        bne     .dv
        lda     <base
        inc     a
        sta     <seto
        jsr     gri
        bne     .dv
        ldx     #$22
        jsr     .bl
        ldx     #$23
        jsr     .bl
        jsr     grf
        bne     .dv
        lda     #0
.dv:    pha
.dv1:   lda     <base
        inc     a
        inc     a
        sta     <seto
        jsr     leb
        beq     .dv2
        jsr     espera
        bra     .dv1
.dv2:   pla
        bne     .fx
        jsr     posic
        lda     #1
        jmp     cabec
.fx:    rts
.bl:    stx     <pt+1
        stz     <pt
        cly
.bl1:   lda     [pt],y
        jsr     spi
        iny
        bne     .bl1
        rts
.x:     rts
; setor <seto para $2200. Z=1 ok
leb:    jsr     lei
        bne     .x
        cly
.a:     jsr     spi_ff
        sta     $2200,y
        iny
        bne     .a
.b:     jsr     spi_ff
        sta     $2300,y
        iny
        bne     .b
        jsr     lef
        lda     #0
.x:     rts
; cabecalho da copia; A=0: apagado
cabec:  sta     <n
        jsr     gri
        bne     .x
        lda     <n
        beq     .z
        clx
.m:     lda     mcab,x
        jsr     spi
        inx
        cpx     #4
        bne     .m
        lda     <seq
        jsr     spi
        lda     <ps
        jsr     spi
        tma     #3
        jsr     spi
        tma     #4
        jsr     spi
        tma     #5
        jsr     spi
        tma     #6
        jsr     spi
        lda     $1402
        jsr     spi
        clx
.i:     lda     $4030,x
        jsr     spi
        inx
        cpx     #4
        bne     .i
        clx
.i2:    lda     <ma,x                   ; e onde o jogo escrevia na VRAM; nos pontos da v0.17 para tras, zeros
        jsr     spi
        inx
        cpx     #4
        bne     .i2
        ldy     #high(493)
        ldx     #low(493)
        bra     .r
.z:     ldy     #2
        clx
.r:     iny                             ; Y:X bytes zero
        cpx     #0
        bne     .r1
        dey
.r1:    lda     #0
        jsr     spi
        dex
        bne     .r1
        dey
        bne     .r1
        jsr     grf
.x:     rts

; devolve a copia mais nova. Z=1 ok
volta:  stz     <cop
        lda     <val0
        beq     .b
        lda     <val0+1
        beq     .c
        lda     <seq0
        sec
        sbc     <seq0+1
        bpl     .c
.b:     inc     <cop
.c:     jsr     posic
        jsr     lei
        beq     .lg2
        jmp     vfal
.lg2:
        ldx     #5
.h:     jsr     spi_ff
        dex
        bne     .h
        jsr     spi_ff
        sta     <ps
.h2:    jsr     spi_ff
        sta     <mp,x
        inx
        cpx     #4
        bne     .h2
        jsr     spi_ff
        sta     <im
        ldx     #4
.h3:    jsr     spi_ff
        dex
        bne     .h3
.h4:    jsr     spi_ff
        sta     <ma,x
        inx
        cpx     #4
        bne     .h4
        ldy     #high(493)
        ldx     #low(493)
        jsr     pula
        st0     #5                      ; imagem apagada
        st1     #$08
        st2     #0
        ldx     #5                      ; som calado: cada canal volta na proxima nota
.s:     stx     $0800
        stz     $0804
        dex
        bpl     .s
        jsr     prox                    ; o setor 0 da RAM (variaveis e pilha) fica para o fim
        lda     #$22
        sta     <pt+1
        stz     <pt
        lda     #15
        sta     <n
.r:     jsr     prox
        jsr     lei
        beq     .lg3
        jmp     vfal
.lg3:
        ldx     #2
.r1:    cly
.r2:    jsr     spi_ff
        sta     [pt],y
        iny
        bne     .r2
        inc     <pt+1
        dex
        bne     .r1
        jsr     lef
        dec     <n
        bne     .r
        stz     <n
.v:     jsr     prox
        jsr     lei
        beq     .lg4
        jmp     vfal
.lg4:
        st0     #0
        st1     #0
        lda     <n
        sta     $0003
        st0     #2
        cly
.v1:    jsr     spi_ff
        sta     $0002
        jsr     spi_ff
        sta     $0003
        iny
        bne     .v1
        jsr     lef
        inc     <n
        bpl     .v
        stz     $0402
        stz     $0403
        lda     #2
        sta     <n
.k:     jsr     prox
        jsr     lei
        beq     .lg7
        jmp     vfal
.lg7:
        cly
.k1:    jsr     spi_ff
        sta     $0404
        jsr     spi_ff
        sta     $0405
        iny
        bne     .k1
        jsr     lef
        dec     <n
        bne     .k
        lda     <mp
        tam     #3
        lda     <mp+1
        tam     #4
        lda     <mp+2
        tam     #5
        lda     <mp+3
        tam     #6
        lda     <im
        sta     $1402
        ldx     #$C0
        lda     #$01
        jsr     mostra
        jsr     poem
        jsr     posic
        jsr     prox
; ultimo passo: o setor <seto vai para o comeco da RAM, a pilha e a de <ps, e segue em "certo". So volta se nao leu
final:  jsr     lei
        bne     vfal
        ldx     <ps
        txs
        cly                             ; daqui ate o fim do setor: nem variavel nem pilha
.a:     lda     #$FF
        sta     R_SPI
.aw:    lda     R_STATE
        and     #1
        beq     .aw
        lda     R_SPI
        sta     $2000,y
        iny
        bne     .a
.d:     lda     #$FF
        sta     R_SPI
.dw:    lda     R_STATE
        and     #1
        beq     .dw
        lda     R_SPI
        sta     $2100,y
        iny
        bne     .d
        jsr     lef
        jmp     certo
vfal:   lda     #1
        rts

; ---- cartao
spi_ff: lda     #$FF
spi:    sta     R_SPI
.w:     lda     R_STATE
        and     #1
        beq     .w
        lda     R_SPI
        rts
; A = comando, no setor <seto do arquivo
cmd:    pha
        lda     <seto                   ; bloco = setor / setores por bloco; o arquivo pode estar em pedacos
        sta     <arg
        lda     <seto+1
        sta     <arg+1
        lda     lugar
.b:     lsr     a
        beq     .b1
        lsr     <arg+1
        ror     <arg
        bra     .b
.b1:    lda     <arg
        asl     a
        asl     a
        tax
        lda     lugar
        dec     a
        and     <seto
        clc
        adc     onde,x
        sta     <arg+3
        lda     onde+1,x
        adc     #0
        sta     <arg+2
        lda     onde+2,x
        adc     #0
        sta     <arg+1
        lda     onde+3,x
        adc     #0
        sta     <arg
        lda     hc
        bne     .h
        asl     <arg+3                  ; cartao antigo: em bytes
        rol     <arg+2
        rol     <arg+1
        lda     <arg+1
        sta     <arg
        lda     <arg+2
        sta     <arg+1
        lda     <arg+3
        sta     <arg+2
        stz     <arg+3
.h:     jsr     solta
        lda     R_SPICFG
        and     #$FE
        sta     R_SPICFG
        jsr     spi_ff
        pla
        jsr     spi
        clx
.a:     lda     <arg,x
        jsr     spi
        inx
        cpx     #4
        bne     .a
        lda     #$FF
        jsr     spi
        cly
.r:     jsr     spi_ff
        cmp     #$80
        bcc     .ok
        dey
        bne     .r
.ok:    cmp     #0
        rts
solta:  lda     R_SPICFG
        ora     #1
        sta     R_SPICFG
        jmp     spi_ff
; comeca a ler o setor. Z=1 ok
lei:    lda     #$51
        jsr     cmd
        bne     .x
        clx
        cly
.w:     jsr     spi_ff
        cmp     #$FE
        beq     .x
        dex
        bne     .w
        dey
        bne     .w
        jsr     solta
        lda     #1
.x:     rts
; Y:X bytes sem uso e o fim do setor
pula:   iny
        cpx     #0
        bne     .a
        dey
.a:     jsr     spi_ff
        dex
        bne     .a
        dey
        bne     .a
lef:    jsr     spi_ff
        jsr     spi_ff
        jmp     solta
; comeca a gravar o setor. Z=1 ok
gri:    lda     #$58
        jsr     cmd
        bne     .x
        jsr     spi_ff
        lda     #$FE
        jsr     spi
        lda     #0
.x:     rts
; termina: Z=1 se o cartao aceitou e acabou
grf:    jsr     spi_ff
        jsr     spi_ff
        ldx     #16
.r:     jsr     spi_ff
        cmp     #$FF
        bne     .rr
        dex
        bne     .r
        bra     .f
.rr:    and     #$1F
        cmp     #5
        bne     .f
        lda     #6
        sta     <arg
        clx
        cly
.o:     jsr     spi_ff
        cmp     #$FF
        beq     .ok
        dex
        bne     .o
        dey
        bne     .o
        dec     <arg
        bne     .o
.f:     jsr     solta
        lda     #1
        rts
.ok:    jsr     solta
        lda     #0
        rts
marca:  db      "PCE-PLUS SALVO 1"
mcab:   db      "EST1"
fim:
        .if     fim > $4A00
        .fail   Motor grande demais
        .endif
regs    = $4A00                   ; rotina que devolve os registradores de video, feita por gerar.py; so usa A; ate 512 bytes
onde    = $4C00                   ; primeiro setor de cada bloco do SALVOS.DAT, 4 bytes cada, ate 44; posto pelo menu ($4C00 a $4DFF)

; ================================================ menu dentro do jogo
; O jogo esta parado e os 512 primeiros bytes da RAM ja estao no rascunho. Aqui guardamos a parte da VRAM que vamos usar (14 setores,
; a partir do 310, livres na vaga) e 8 cores; tudo volta antes de seguir. Nao mexe nos tempos horizontais nem em $0400: nao se leem.
GUA     = 310
NGUA    = 14                    ; $0000 a $07FF (mapa de 64x32) e $1000 a $15FF (letras)
mc      = V+32                  ; 16 cores do jogo
sel     = V+54
bot     = V+55
ant     = V+56
sai1    = V+57                  ; 1 = falta confirmar a saida
npt     = V+48                  ; 0 = nenhum ponto guardado
cp      = V+49                  ; 2 paleta
pag     = V+51
ln      = V+52
res     = V+53
        .org    $4E00
; volta A: 0 guardar, 1 voltar ao ponto, 2 continuar, 3 nao deu
mjogo:  st0     #5                      ; imagem apagada, avanco de 1
        st1     #$08
        st2     #0
        ldx     #5                      ; som calado: cada canal volta na proxima nota
.s:     stx     $0800
        stz     $0804
        dex
        bpl     .s
        jsr     inigua
.g:     jsr     gri
        bne     .err
        jsr     pagv
        st0     #1
        st1     #0
        sta     $0003
        st0     #2
        cly
.g1:    lda     $0002
        jsr     spi
        lda     $0003
        jsr     spi
        iny
        bne     .g1
        jsr     grf
        bne     .err
        jsr     prox
        inc     <n
        lda     <n
        cmp     #NGUA
        bne     .g
        bra     .cor
.err:   lda     #3
        rts
.cor:   clx                             ; cores do jogo
.c1:    jsr     qcor
        lda     $0404
        sta     <mc,x
        lda     $0405
        sta     <mc+1,x
        inx
        inx
        cpx     #16
        bne     .c1
        lda     qtema                   ; e as nossas
        cmp     #3
        bcc     .t1
        cla
.t1:    asl     a
        asl     a
        asl     a
        sta     <cp
        clx
.c2:    jsr     qcor
        phx
        txa
        lsr     a
        tax
        lda     qual,x
        clc
        adc     <cp
        tax
        lda     cores,x
        sta     $0404
        lda     cores+1,x
        sta     $0405
        plx
        inx
        inx
        cpx     #16
        bne     .c2
        jsr     vazio
        st0     #0                      ; letras: 2 no fundo, 3 no traco
        st1     #0
        st2     #$10
        st0     #2
        lda     #low(letras)
        sta     <pt
        lda     #high(letras)
        sta     <pt+1
        ldx     #96
.l:     cly
.l1:    lda     [pt],y
        sta     $0002
        st2     #$FF
        iny
        cpy     #8
        bne     .l1
        st1     #0
.l2:    st2     #0
        dey
        bne     .l2
        clc
        lda     <pt
        adc     #8
        sta     <pt
        bcc     .l3
        inc     <pt+1
.l3:    dex
        bne     .l
        st0     #6
        st1     #0
        st2     #0
        st0     #7
        st1     #0
        st2     #0
        st0     #8
        st1     #0
        st2     #0
        st0     #9                      ; mapa de 64 colunas: jogos de imagem larga nao repetem o texto
        lda     larmem
        ora     #$10
        sta     $0002
        st2     #0
        lda     <val0
        ora     <val0+1
        sta     <npt
        stz     <sel
        stz     <sai1
        lda     #$FF
        sta     <ant
        ldy     #6                      ; titulo
        clx
        jsr     lin3
        ldy     #6
        jsr     bordas
        ldy     #21
        ldx     #6
        jsr     lin2
        ldy     #23
        ldx     #7
        jsr     lin2
        jsr     itens
        st0     #5
        st1     #$88
        st2     #0
.q:     jsr     quad
        lda     <bot
        beq     .q
        bit     #$10
        bne     .ci
        bit     #$40
        bne     .ba
        lsr     a                       ; I
        bcs     .i
        and     #$05                    ; II ou RUN: continua
        beq     .q
.con:   lda     #2
        bra     .fim
.ci:    lda     <sel
        dec     a
        bra     .mv
.ba:    lda     <sel
        inc     a
.mv:    and     #3
        sta     <sel
        stz     <sai1
.re:    jsr     itens
        bra     .q
.i:     lda     <sel
        beq     .con
        dec     a
        beq     .fim                    ; 0 guardar
        dec     a
        bne     .sa
        lda     <npt
        beq     .q
        lda     #1
        bra     .fim
.sa:    lda     <sai1
        bne     .vai
        inc     <sai1
        bra     .re
.vai:   jsr     sair                    ; so volta se nao der
        lda     #3
.fim:   sta     <res
.so:    jsr     quad                    ; espera soltar tudo: o jogo nao pode receber este aperto
        lda     <ant
        bne     .so
        st0     #5
        st1     #$08
        st2     #0
        jsr     inigua                  ; a VRAM volta
.v:     jsr     lei
        beq     .v0
        jsr     espera
        bra     .v
.v0:    jsr     pagv
        st0     #0
        st1     #0
        sta     $0003
        st0     #2
        cly
.v1:    jsr     spi_ff
        sta     $0002
        jsr     spi_ff
        sta     $0003
        iny
        bne     .v1
        jsr     lef
        jsr     prox
        inc     <n
        lda     <n
        cmp     #NGUA
        bne     .v
        clx                             ; e as cores
.v2:    jsr     qcor
        lda     <mc,x
        sta     $0404
        lda     <mc+1,x
        sta     $0405
        inx
        inx
        cpx     #16
        bne     .v2
        lda     <res
        rts

vazio:  st0     #0                      ; mapa vazio
        st1     #0
        st2     #0
        st0     #2
        ldy     #8
        clx
.m:     st1     #$00
        st2     #$21
        dex
        bne     .m
        dey
        bne     .m
        rts
inigua: lda     #low(GUA)
        sta     <seto
        lda     #high(GUA)
        sta     <seto+1
        stz     <n
        rts
; A = parte alta do endereco da VRAM do setor <n
pagv:   lda     <n
        cmp     #8
        bcc     .x
        adc     #7
.x:     rts
; aponta a cor X/2 da tabela
qcor:   lda     ondec,x
        sta     $0402
        lda     ondec+1,x
        sta     $0403
        rts
ondec:  dw      $0000,$0022,$0023,$0032,$0033,$0042,$0043,$0100
qual:   db      0,0,2,4,6,0,4,0         ; fundo; fundo e texto; destaque e o texto dele; fundo e destaque (bordas da barra); borda da tela
cores:  dw      $1FF,$000,$071,$1FF     ; PCE Plus. Cores do console: verde, vermelho, azul, 3 bits cada
        dw      $000,$1FF,$071,$1FF     ; Noite
        dw      $049,$1FF,$0F8,$000     ; Turbo

; um quadro: botoes novos em <bot, apertados em <ant
quad:   lda     $0000
        and     #$20
        beq     quad
        jsr     botoes
        eor     #$0F
        sta     <bot
        txa
        eor     #$0F
        asl     a
        asl     a
        asl     a
        asl     a
        ora     <bot
        tax
        eor     <ant
        sta     <bot
        txa
        and     <bot
        sta     <bot
        stx     <ant
        rts

; as quatro opcoes, nas linhas 10, 12, 14 e 16
itens:  stz     <n
        ldy     #9                      ; entre as linhas: nada; depois, as bordas da escolhida
.b:     lda     #' '
        jsr     fita
        iny
        iny
        cpy     #19
        bne     .b
        lda     <sel
        asl     a
        clc
        adc     #10
        tay
        jsr     bordas
.l:     lda     <n
        asl     a
        clc
        adc     #10
        tay
        ldx     <n
        inx
        cpx     #3
        bne     .a
        lda     <npt
        bne     .c
        ldx     #5
        bra     .c
.a:     cpx     #4
        bne     .c
        lda     <sai1
        beq     .c
        ldx     #8
.c:     lda     <n
        cmp     <sel
        bne     .n
        jsr     lin3
        bra     .p
.n:     jsr     lin2
.p:     inc     <n
        lda     <n
        cmp     #4
        bne     .l
        rts
; texto X na linha Y, com 26 letras; lin3: escolhido
lin3:   lda     #$31
        bra     lin
lin2:   lda     #$21
lin:    sta     <pag
        sty     <ln
        txa
        asl     a
        tax
        lda     qling
        cmp     #2
        bne     .pt
        txa
        adc     #19                     ; com o C ligado: 20
        tax
.pt:    lda     textos,x
        sta     <pt
        lda     textos+1,x
        sta     <pt+1
        jsr     pos
        ldx     #26
        cly
.l:     lda     [pt],y
        beq     .z
        iny
        sec
        sbc     #32
        bra     .e
.z:     cla                             ; o resto da linha
.e:     sta     $0002
        lda     <pag
        sta     $0003
        dex
        bne     .l
        rts
; em volta da linha Y: borda de cima e de baixo da barra
bordas: dey
        lda     #'{'
        jsr     fita
        iny
        iny
        lda     #'}'
; a linha Y inteira com a letra A
fita:   pha
        sty     <ln
        jsr     pos
        pla
        sec
        sbc     #32
        ldx     #26
.l:     sta     $0002
        st2     #$41
        dex
        bne     .l
        rts
; aponta o comeco da linha <ln
pos:    st0     #0
        lda     <ln
        and     #3
        lsr     a
        ror     a
        ror     a
        clc
        adc     centro
        adc     #3
        sta     $0002
        lda     <ln
        lsr     a
        lsr     a
        sta     $0003
        st0     #2
        rts
textos: dw      x0,x1,x2,x3,x4,x5,x6,x7,x8,x9
        dw      x0,y1,y2,y3,y4,y5,y6,y7,y8,y9
x0:     db      "  PCE-PLUS",0
x1:     db      "  Continuar o jogo",0
x2:     db      "  Guardar save state",0
x3:     db      "  Voltar ao save state",0
x4:     db      "  Sair para o menu",0
x5:     db      "  Nenhum save state ainda",0
x6:     db      "I escolhe    II continua",0
x7:     db      "O jogo est` parado.",0
x8:     db      "  Sair mesmo? Aperte I",0
x9:     db      "  Abrindo o menu...",0
y1:     db      "  Continue the game",0
y2:     db      "  Save state",0
y3:     db      "  Load state",0
y4:     db      "  Exit to the menu",0
y5:     db      "  No save state yet",0
y6:     db      "I select    II continue",0
y7:     db      "The game is paused.",0
y8:     db      "  Really exit? Press I",0
y9:     db      "  Opening the menu...",0

; o menu deixou uma copia dele nos quatro bancos depois deste. A rotina que o poe de volta no lugar do jogo e dele (volram, em menu.s)
sair:   tma     #3
        pha
        tma     #2
        inc     a
        tam     #3
        ldx     #7
.c:     lda     $6000,x
        cmp     $4010,x                 ; "PCE-PLUS"
        bne     .x
        dex
        bpl     .c
        jsr     vazio                   ; dai em diante, mapa de 32 colunas, como o da mensagem de falha do menu
        st0     #9
        lda     larmem
        sta     $0002
        st2     #0
        ldy     #5                      ; no mapa de 32, linha 10
        ldx     #9
        jsr     lin2
        lda     #7
        sta     $1402
        stz     $0C01
        tii     $6200,$2200,$0E00
        ldx     #$FF
        txs
        ldx     qling
        tma     #3
        jmp     [$61FC]
.x:     pla
        tam     #3
        rts
letras: .incbin "letras.bin"          ; 96 letras, feitas por gerar.py; o acento grave virou "a" com acento; as chaves, bordas da barra
fim2:
        .if     fim2 > $5600
        .fail   Menu do jogo grande demais
        .endif
