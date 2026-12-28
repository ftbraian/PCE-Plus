; Instala, atualiza e liga ou desliga ao ligar o console o PCE-PLUS que mora na memoria interna do cartucho v1 (bloco 2).
; So para cartuchos com o menu original v4 no bloco 1 e um menu de fabrica conhecido no bloco 0 (somas CRC32 em montar.py). TESTE.
; Travas:
; - nunca usa $E006=$08. So apaga um setor: $100000-$10FFFF, onde mora o PCE-PLUS ($E007=$23);
; - no menu original ($E007=$13) so grava bytes, nunca apaga, e so em dois lugares: a area vazia do desvio ($098B7E-$099FFF) e o byte
;   de ativacao ($096B7A);
; - antes de tudo confere este arquivo, o menu de fabrica, o menu original (fora do desvio), o proprio desvio e o resto do bloco 2 vazio;
; - depois de cada acao, confere os menus de novo; cada acao pede o botao apertado por 3 segundos.
; O desvio: "jmp $AB7E" em $AB78 vira "jmp $8B7E" (AB -> 8B). La, um interruptor de 3 bytes:
;   CC 7E AB  cpy $AB7E, nao faz nada: segue e abre o PCE-PLUS (ligado)
;   4C 7E AB  jmp $AB7E: menu original (desligado)
;   44 7E AB  bsr: vai a uma vaga nova, $80 depois do interruptor (religado), que tira o retorno da pilha, tem outro interruptor e
;             volta ao corpo do primeiro desvio. CC -> 4C -> 44 so troca 1 por 0: nada se apaga. Cabem umas 40 vagas.
; Nao usa o microSD.

VDC_AR  = $0000
VDC_DL  = $0002
VDC_DH  = $0003
R_STATE = $E004
R_KEY1  = $E005
R_CFG   = $E006
R_MAP   = $E007
R_SPICFG= $E008
R_KEY2  = $E00A

ptr     = $2010
cor     = $2012
t0      = $201D
t1      = $201E
tmp     = $2028     ; 4
src     = $2030     ; 2
crc     = $2032     ; 4
banco   = $2036     ; 0 a 5
estado  = $2037     ; bit 0: diferente do novo; bit 1: nao vazio; bit 2: sem o nome PCE-PLUS
letra   = $2038
quer    = $2039     ; botao esperado
seg     = $203A
lido    = $203B
esper   = $203C
lugar   = $203D     ; 3
st      = $2040
tent    = $2041
bl      = $2042
col     = $2043
okmenu  = $2044
gravou  = $2045
val     = $2049
D_PAG   = $6B7E     ; o desvio, na janela com o banco $4C
A_PAG   = $6B7A     ; a ativacao, na janela com o banco $4B
ativ    = $204A     ; 1 = ativacao feita
ligado  = $204B     ; 1 = abre ao ligar
parc    = $204C     ; 1 = vaga incompleta
sw      = $204D     ; interruptor lido
swp     = $204E     ; 2 onde esta o interruptor que vale
prox    = $2050     ; 2 a vaga seguinte
lim     = $2052     ; 2
tp      = $2054     ; 2 como a vaga tem de ser
tam_    = $2056
isw     = $2057     ; lugar do interruptor na vaga
ha      = $2058     ; 1 = ha vaga seguinte
cI      = $2059
cII     = $205A
crcb    = $205C     ; 4 soma do resto do bloco 1, da primeira vez
ja      = $2060
grv     = $2061     ; byte a gravar no desvio
fez     = $2062
VAGA    = 8

M_AREA  = $23
SECTOR  = $3A00     ; 256 bytes da pagina a gravar
TAB     = $3C00     ; 4 tabelas do CRC32

DIZ     .macro                  ; linha, coluna, paleta, texto
        lda     #\3
        sta     <cor
        lda     #\1
        ldx     #\2
        jsr     setpos
        lda     #low(\4)
        ldx     #high(\4)
        jsr     puts
        .endm

SENAO0  .macro                  ; para com erro se Z=0
        beq     .\@
        jmp     erro
.\@:
        .endm

        .code
        .bank   0
        .org    $E000
assin:  db      "PCE-PLUS INSTA01"      ; 16 bytes que os registradores encobrem

        .org    $E100
reset:  sei
        csh
        cld
        ldx     #$FF
        txs
        lda     #$FF
        tam     #0
        lda     #$F8
        tam     #1
        lda     #1
        tam     #2
        lda     #7
        sta     $1402                   ; sem interrupcoes
        stz     $0C01
        clx                             ; som mudo
.psg:   stx     $0800
        stz     $0804
        inx
        cpx     #6
        bne     .psg
        ; video
        stz     $0400
        clx
.vid:   lda     vtab,x
        cmp     #$FF
        beq     .vdone
        sta     VDC_AR
        inx
        lda     vtab,x
        sta     VDC_DL
        inx
        lda     vtab,x
        sta     VDC_DH
        inx
        bra     .vid
.vdone: ; limpa os 64 KB... basta os primeiros 32 KB
        st0     #0
        st1     #0
        st2     #0
        st0     #2
        ldy     #$80
        clx
        st1     #0
.clr:   st2     #0
        dex
        bne     .clr
        dey
        bne     .clr
        ; fundo com espacos
        st0     #0
        st1     #0
        st2     #0
        st0     #2
        ldy     #4
        clx
        st1     #$20
.bat:   st2     #$01
        dex
        bne     .bat
        dey
        bne     .bat
        ; letras em $1200
        st0     #0
        st1     #$00
        st2     #$12
        st0     #2
        lda     #low(font)
        sta     <ptr
        lda     #high(font)
        sta     <ptr+1
        ldx     #96
.ch:    cly
.l1:    lda     [ptr],y
        sta     VDC_DL
        st2     #0
        iny
        cpy     #8
        bne     .l1
        st1     #0
.l2:    st2     #0
        dey
        bne     .l2
        clc
        lda     <ptr
        adc     #8
        sta     <ptr
        bcc     .nc
        inc     <ptr+1
.nc:    dex
        bne     .ch
        ; cores
        clx
.col:   lda     ctab,x
        sta     $0402
        stz     $0403
        inx
        lda     ctab,x
        sta     $0404
        inx
        lda     ctab,x
        sta     $0405
        inx
        cpx     #15
        bne     .col
        lda     #$42                    ; o banco 1 veio inteiro? (o menu original le errado um arquivo partido no cartao)
        sta     <ptr+1
        stz     <ptr
        stz     <t0
        stz     <t1
        cly
.som:   clc
        lda     [ptr],y
        adc     <t0
        sta     <t0
        clc
        adc     <t1
        sta     <t1
        iny
        bne     .som
        inc     <ptr+1
        lda     <ptr+1
        cmp     #$5A
        bne     .som
        lda     <t0
        cmp     v_som
        bne     .mau
        lda     <t1
        cmp     v_som+1
        beq     .bom
.mau:   stz     $0402                   ; nao: tela vermelha, parado, sem tocar em nada
        stz     $0403
        lda     #$38
        sta     $0404
        stz     $0405
.fica:  bra     .fica
.bom:   tii     $4200,$2200,$1800       ; programa (banco 1) para a RAM
        jmp     main

vtab:   db      5,$00,$00
        db      6,0,0
        db      7,0,0
        db      8,0,0
        db      9,$00,$00
        db      10,$02,$02
        db      11,$1F,$04
        db      12,$02,$0F
        db      13,$EF,$00
        db      14,$03,$00
        db      15,$00,$00
        db      5,$88,$00                ; bit 3: aviso de quadro, lido por programa
        db      $FF

        ;       indice, cor (GGGRRRBBB)
ctab:   db      $00,$02,$00             ; fundo azul escuro
        db      $01,$FF,$01             ; branco
        db      $11,$C2,$01             ; verde
        db      $21,$79,$00             ; vermelho claro
        db      $31,$F8,$01             ; amarelo

font:   .incbin "fonte.bin"

nada:   rti
        .org    $FFD0
v_som:  dw      0                       ; preenchidos por montar.py
v_crcp: db      0,0,0,0                 ; CRC32 dos bancos 1 a 7 deste arquivo
v_crc0: db      0,0,0,0                 ; da memoria interna, bloco 0 (fabrica)
v_crc1: db      0,0,0,0                 ; bloco 1, 128 KB (menu original v4, sem o desvio)
        .org    $FFF6
        dw      nada,nada,nada,nada,reset

        .bank   1
        .org    $2200
main:   stz     <gravou
        stz     <ja
        stz     <fez
        DIZ     1,2,3,s_tit
        lda     #'A'                    ; registradores
        sta     <letra
        jsr     abre
        SENAO0
        DIZ     3,2,0,s_c1
        jsr     tabela
        lda     #'P'                    ; este arquivo
        sta     <letra
        stz     <bl
        jsr     crcini
        lda     #1
        ldx     #8
        jsr     crcbn
        ldy     #0
        jsr     crcok
        SENAO0
        lda     #'S'                    ; a janela mostra o que pedimos? bloco 3 = este programa
        sta     <letra
        lda     #$33
        sta     R_MAP
        lda     #$40
        tam     #3
        clx
.as:    lda     $6000,x
        cmp     s_ass,x
        SENAO0
        inx
        cpx     #16
        bne     .as
        DIZ     3,26,1,s_ok
        DIZ     4,2,0,s_c2
        DIZ     5,2,0,s_c3
        lda     #8
        jsr     menus
        SENAO0
        DIZ     4,26,1,s_ok
        DIZ     5,26,1,s_ok
        DIZ     6,2,0,s_c4
        DIZ     7,2,0,s_c5

; ---- como esta e o que da para fazer
painel: lda     #'D'                    ; o desvio
        sta     <letra
        jsr     olha
        SENAO0
        lda     #'O'                    ; o resto do bloco 2 tem de estar vazio
        sta     <letra
        jsr     area
        SENAO0
        ldx     #6
        jsr     limpal
        ldx     #7
        jsr     limpal
        DIZ     6,2,0,s_c4
        DIZ     7,2,0,s_c5
        lda     <estado
        bit     #1
        bne     .p1
        DIZ     6,26,1,s_ver
        bra     .pd
.p1:    bit     #2
        bne     .p2
        DIZ     6,24,3,s_vaz
        bra     .pd
.p2:    bit     #4
        bne     .p3
        DIZ     6,19,3,s_out
        bra     .pd
.p3:    DIZ     6,21,3,s_inc
.pd:    lda     <ligado
        beq     .d0
        DIZ     7,28,1,s_sim
        bra     .ac
.d0:    DIZ     7,28,3,s_nao
.ac:    ldx     #8
.lp:    phx
        jsr     limpal
        plx
        inx
        cpx     #24
        bne     .lp
        lda     <fez
        beq     .a0
        DIZ     10,2,1,s_fez
.a0:    lda     <estado
        and     #1
        beq     .a1
        DIZ     12,2,3,s_i1
        lda     <estado
        and     #2
        beq     .ins
        DIZ     13,2,0,s_atu
        bra     .a2
.ins:   DIZ     13,2,0,s_ins
        bra     .a2
.a1:    lda     <ligado
        bne     .a2
        lda     <ha
        beq     .a2
        DIZ     12,2,3,s_i1
        DIZ     13,2,0,s_lig
.a2:    lda     <ligado
        beq     .a3
        DIZ     15,2,3,s_i2
        DIZ     16,2,0,s_des
.a3:    lda     <estado
        and     #1
        bne     .a4
        DIZ     18,2,3,s_run
.a4:    lda     #$0F                    ; so vale depois de soltar tudo
        sta     <quer
.solta: jsr     botao
        bne     .solta
        stz     <cI
        stz     <cII
.q:     lda     VDC_AR                  ; um passo por quadro
        and     #$20
        beq     .q
        lda     <estado                 ; RUN abre o PCE-PLUS, se for esta versao
        and     #1
        bne     .i
        lda     #7
        sta     <quer
        jsr     botao
        bne     .i
        lda     #$0F
        sta     <quer
.larga: jsr     botao
        bne     .larga
        jmp     liga
.i:     lda     #$0E
        sta     <quer
        jsr     botao
        beq     .i1
        stz     <cI
        bra     .ii
.i1:    inc     <cI
        lda     <cI
        cmp     #180
        bne     .q
        stz     <cI
        lda     <estado
        and     #1
        beq     .i2
        jsr     faz_p
        jmp     feito
.i2:    lda     <ligado
        bne     .q
        lda     <ha
        beq     .q
        jsr     faz_l
        bra     feito
.ii:    lda     #$0D
        sta     <quer
        jsr     botao
        beq     .ii1
        stz     <cII
        bra     .q
.ii1:   inc     <cII
        lda     <cII
        cmp     #180
        bne     .q
        stz     <cII
        lda     <ligado
        beq     .q
        jsr     faz_d
feito:  ldx     #12                     ; a acao terminou: os menus continuam iguais?
        jsr     limpal
        DIZ     12,2,0,s_conf
        lda     #13
        jsr     menus
        SENAO0
        lda     #1
        sta     <fez
        jmp     painel

; apaga as linhas das instrucoes e avisa
avisa:  ldx     #10
.l:     phx
        jsr     limpal
        plx
        inx
        cpx     #20
        bne     .l
        DIZ     10,2,3,s_gra
        rts
limpal: txa
        ldx     #2
        jsr     setpos
        ldx     #30
        lda     #0
        sta     <cor
.l:     lda     #' '
        jsr     putc
        dex
        bne     .l
        rts

; ---------------------------------------------------------------- instalar ou atualizar
faz_p:  jsr     avisa
        lda     <estado
        and     #2
        beq     .limpo
        lda     #'I'                    ; invalida e apaga
        sta     <letra
        jsr     zera
        SENAO0
        lda     #'E'
        sta     <letra
        jsr     apaga
        SENAO0
.limpo: lda     #'G'
        sta     <letra
        lda     #1                      ; bancos 1 a 5 e, por ultimo, o 0
        sta     <banco
.gb:    jsr     grbanco
        bcc     .g3
        jmp     erro
.g3:    lda     <banco
        beq     .fg
        inc     a
        cmp     #6
        bne     .g2
        cla
.g2:    sta     <banco
        bra     .gb
.fg:    jsr     area                    ; tudo de novo, lendo
        SENAO0
        lda     <estado
        and     #1
        SENAO0
        rts

; ---------------------------------------------------------------- ligar e desligar
faz_l:  jsr     avisa
        lda     #'G'
        sta     <letra
        lda     <ativ
        beq     .prim
        lda     <prox                   ; religar: a vaga nova e, por ultimo, o interruptor
        sta     <src
        lda     <prox+1
        sta     <src+1
        lda     #low(vaga)
        ldx     #high(vaga)
        ldy     #VAGA
        jsr     grvaga
        jsr     olha
        SENAO0
        lda     <parc
        SENAO0
        lda     #$44
        bra     .sw
.prim:  lda     #low(D_PAG)
        sta     <src
        lda     #high(D_PAG)
        sta     <src+1
        lda     #low(cod)
        ldx     #high(cod)
        ldy     #NCOD
        jsr     grvaga
        jsr     olha
        SENAO0
        lda     <parc
        SENAO0
        lda     #low(A_PAG)
        sta     <src
        lda     #high(A_PAG)
        sta     <src+1
        lda     #$8B
        sta     <grv
        jsr     grdes
        SENAO0
        bra     .ver
.sw:    jsr     grsw
.ver:   jsr     olha
        SENAO0
        lda     <ligado
        eor     #1
        SENAO0
        rts
faz_d:  jsr     avisa
        lda     #'G'
        sta     <letra
        lda     #$4C
        jsr     grsw
        jsr     olha
        SENAO0
        lda     <ligado
        SENAO0
        rts
grsw:   sta     <grv
        lda     <swp
        sta     <src
        lda     <swp+1
        sta     <src+1
        jsr     grdes
        SENAO0
        rts
; grava a vaga que comeca em src: A, X = os bytes; Y = quantos
grvaga: sta     <tp
        stx     <tp+1
        sty     <tam_
.l:     lda     [tp]
        sta     <grv
        jsr     grdes
        SENAO0
        inc     <tp
        bne     .a
        inc     <tp+1
.a:     inc     <src
        bne     .b
        inc     <src+1
.b:     dec     <tam_
        bne     .l
        rts

; janela no menu original, no banco que contem [src]: a ativacao fica no banco 11 e o desvio no 12. So existem esses lugares
lugarb: lda     #$13
        sta     R_MAP
        lda     <src+1
        cmp     #high(A_PAG)
        bcc     .nao
        cmp     #$80
        bcs     .nao
        cmp     #high(A_PAG)
        bne     .d
        lda     <src
        cmp     #low(A_PAG)
        beq     .a
        cmp     #low(D_PAG)
        bcc     .nao
.d:     lda     #$4C
        tam     #3
        rts
.a:     lda     #$4B
        tam     #3
        rts
.nao:   bra     .nao                    ; nunca acontece: para tudo

; grava <grv em [src], no menu original. Z=1 se ficou certo
grdes:  lda     #3
        sta     <tent
.de:    jsr     lugarb
        lda     [src]
        cmp     <grv
        beq     .ok
        and     <grv                    ; so da para trocar 1 por 0
        cmp     <grv
        bne     .mal
        lda     <tent
        beq     .mal
        dec     <tent
        lda     #1
        sta     <gravou
        lda     #$AA
        sta     $6AAA
        lda     #$55
        sta     $6555
        lda     #$A0
        sta     $6AAA
        lda     <grv
        sta     [src]
        clx
        stz     <t0
.w:     lda     R_STATE
        and     #2
        bne     .de
        dex
        bne     .w
        dec     <t0
        bne     .w
.mal:   lda     #$F0
        sta     $6000
        cly
        lda     <grv
        jsr     anotad
        lda     #1
        rts
.ok:    lda     #0
        rts
; anota [src]+Y do menu original; A = o que devia ser
anotad: sta     <esper
        lda     [src],y
        sta     <lido
        tya
        clc
        adc     <src
        sta     <lugar
        lda     <src+1
        adc     #0
        and     #$1F
        sta     <lugar+1
        tma     #3                      ; banco $4B: $096000; banco $4C: $098000
        cmp     #$4B
        beq     .b
        lda     #$80
        bra     .c
.b:     lda     #$60
.c:     ora     <lugar+1
        sta     <lugar+1
        lda     #$09
        sta     <lugar+2
        rts

; ---------------------------------------------------------------- le o desvio, vaga por vaga. Z=0: ha outra coisa la
; <ativ, <ligado, <swp (interruptor que vale), <prox e <ha (vaga para religar), <parc (vaga a gravar ainda incompleta)
olha:   stz     <ativ
        stz     <ligado
        stz     <ha
        lda     #low(A_PAG)
        sta     <src
        lda     #high(A_PAG)
        sta     <src+1
        jsr     lugarb
        cly
        lda     [src]
        cmp     #$AB
        beq     .a0
        cmp     #$8B
        beq     .a1
        lda     #$AB
        jmp     .mal
.a1:    inc     <ativ
.a0:    lda     #low(D_PAG)             ; primeira vaga
        sta     <src
        lda     #high(D_PAG)
        sta     <src+1
        jsr     lugarb
        lda     #low(cod)
        sta     <tp
        lda     #high(cod)
        sta     <tp+1
        lda     #NCOD
        sta     <tam_
        stz     <isw
        jsr     vaga1
        beq     .v0
        rts
.v0:    lda     <ativ
        bne     .vale
        lda     #1                      ; sem ativacao: ainda nao foi ligado; o resto tem de estar vazio
        sta     <ha
        lda     <parc
        bne     .r0
        lda     <sw
        cmp     #$CC
        beq     .r0
        cly
        lda     #$CC
        jmp     .mal
.r0:    jmp     .resto
.vale:  lda     <parc                   ; vaga que vale: tem de estar inteira
        beq     .v1
        cly
        lda     [tp],y
        jmp     .mal
.v1:    clc                             ; onde esta o interruptor, e a vaga que o "bsr" alcanca
        lda     <src
        adc     <isw
        sta     <swp
        lda     <src+1
        adc     #0
        sta     <swp+1
        clc
        lda     <swp
        adc     #$80
        sta     <prox
        lda     <swp+1
        adc     #0
        sta     <prox+1
        lda     <sw
        cmp     #$CC
        bne     .v2
        inc     <ligado
        jmp     .resto
.v2:    pha
        clc                             ; cabe outra vaga antes do fim do banco?
        lda     <prox
        adc     #VAGA
        lda     <prox+1
        adc     #0
        cmp     #$80
        bcc     .v3
        pla
        cmp     #$4C                    ; acabaram as vagas: so se estiver desligado
        beq     .resto
        cly
        lda     #$4C
        jmp     .mal
.v3:    lda     <prox                   ; o que ha entre as duas
        sta     <lim
        lda     <prox+1
        sta     <lim+1
        jsr     vazio
        beq     .v4
        pla
        lda     #1
        rts
.v4:    lda     <prox
        sta     <src
        lda     <prox+1
        sta     <src+1
        lda     #low(vaga)
        sta     <tp
        lda     #high(vaga)
        sta     <tp+1
        lda     #VAGA
        sta     <tam_
        lda     #2
        sta     <isw
        jsr     vaga1
        beq     .v5
        pla
        lda     #1
        rts
.v5:    pla
        cmp     #$44
        beq     .vale
        inc     <ha                     ; desligado: a seguinte pode estar vazia, pela metade ou pronta
        lda     <parc
        bne     .resto
        lda     <sw
        cmp     #$CC
        beq     .resto
        cly
        lda     #$CC
        jmp     .mal
.resto: stz     <lim
        lda     #$80
        sta     <lim+1
        jmp     vazio
.mal:   jsr     anotad
        lda     #1
        rts

; compara a vaga em src com [tp]. <parc = 1 se falta algo; <sw = interruptor. Z=0: outra coisa
vaga1:  stz     <parc
        cly
.b:     lda     [src],y
        cpy     <isw
        bne     .c
        sta     <sw
        cmp     #$4C
        beq     .nx
        cmp     #$44
        beq     .nx
.c:     cmp     [tp],y
        beq     .nx
        and     [tp],y
        cmp     [tp],y
        bne     .mal
        lda     #1
        sta     <parc
.nx:    iny
        cpy     <tam_
        bne     .b
        lda     #0
        rts
.mal:   lda     [tp],y
        jsr     anotad
        lda     #1
        rts
; do fim da vaga em src ate <lim, tudo $FF? Mexe em ptr. Z=1: sim
vazio:  clc
        lda     <src
        adc     <tam_
        sta     <ptr
        lda     <src+1
        adc     #0
        sta     <ptr+1
.l:     lda     <ptr
        cmp     <lim
        bne     .v
        lda     <ptr+1
        cmp     <lim+1
        beq     .ok
.v:     lda     [ptr]
        cmp     #$FF
        bne     .mal
        inc     <ptr
        bne     .l
        inc     <ptr+1
        bra     .l
.ok:    lda     #0
        rts
.mal:   lda     <ptr
        sta     <src
        lda     <ptr+1
        sta     <src+1
        cly
        lda     #$FF
        jsr     anotad
        lda     #1
        rts

; parado, com a letra e os dados do erro
erro:   lda     R_STATE
        sta     <st
        lda     <gravou                 ; cartucho diferente, e nada gravado: explica que da para usar sem instalar
        bne     .nor
        ldx     #5
.dif:   lda     t_dif,x
        cmp     <letra
        beq     .nc
        dex
        bpl     .dif
.nor:   DIZ     17,2,2,s_err
        jmp     .let
.nc:    DIZ     10,2,3,s_nc1
        DIZ     11,2,3,s_nc2
        DIZ     13,2,1,s_nc3
        DIZ     14,2,0,s_nc4
        DIZ     15,2,0,s_nc5
        DIZ     17,2,0,s_cod
.let:   lda     <letra
        jsr     putc
        lda     <letra
        cmp     #'G'
        beq     .g
        cmp     #'E'
        beq     .g
        cmp     #'I'
        beq     .g
        cmp     #'D'
        beq     .det
        cmp     #'O'
        beq     .det
        cmp     #'M'
        beq     .crc
        cmp     #'V'
        beq     .crc
        cmp     #'X'
        bne     .msg
.crc:   DIZ     18,2,0,s_lug            ; a soma encontrada
        ldx     #3
.c4:    lda     <crc,x
        eor     #$FF
        phx
        jsr     hex
        plx
        dex
        bpl     .c4
        bra     .msg
.g:
.det:   DIZ     18,2,0,s_lug
        lda     <lugar+2
        jsr     hex
        lda     <lugar+1
        jsr     hex
        lda     <lugar
        jsr     hex
        lda     #' '
        jsr     putc
        lda     <esper
        jsr     hex
        lda     #' '
        jsr     putc
        lda     <lido
        jsr     hex
        lda     #' '
        jsr     putc
        lda     <st
        jsr     hex
.msg:   lda     <gravou
        bne     .ja
        DIZ     20,2,0,s_nada
        bra     .m2
.ja:    lda     <letra
        cmp     #'X'
        beq     .xx
        lda     #21
        jsr     menus
        bne     .xx
        DIZ     22,2,1,s_int
        bra     .m2
.xx:    DIZ     22,2,2,s_mud
.m2:    DIZ     24,2,3,s_foto
        jsr     tranca
.stop:  bra     .stop

; ---------------------------------------------------------------- gravar o PCE-PLUS
; escolhe a janela da area livre. Mantem A
so_area:pha
        lda     #M_AREA
        sta     R_MAP
        lda     <banco
        cmp     #6
        bcs     .nao
        ora     #$40
        tam     #3
        pla
        rts
.nao:   bra     .nao                    ; nunca acontece: para tudo

; zera o primeiro byte do bloco 2. Z=1 se zerou
zera:   stz     <banco
        stz     <src
        lda     #$60
        sta     <src+1
        stz     SECTOR
        cly
        jsr     so_area
        lda     $6000
        beq     .ok
        lda     #1
        sta     <gravou
        jsr     fcmd
        stz     $6000
        jsr     pronta
        lda     $6000
        beq     .ok
        jsr     anota
        lda     #1
.ok:    rts

; apaga o setor de 64 KB em $100000, como o PCE-PLUS faz na area de jogos, e confere. Z=1 se ficou todo $FF
apaga:  stz     <banco
        lda     #1
        sta     <gravou
        jsr     so_area
        lda     #$AA
        sta     $6AAA
        lda     #$55
        sta     $6555
        lda     #$80
        sta     $6AAA
        lda     #$AA
        sta     $6AAA
        lda     #$55
        sta     $6555
        lda     #$40
.l:     tam     #3
        pha
        lda     #$30
        sta     $6000
        pla
        inc     a
        cmp     #$48
        bne     .l
        lda     #$40
        tam     #3
        jsr     pronta
        lda     #$FF
        sta     SECTOR
        lda     #$40
.bk:    tam     #3
        pha
        stz     <src
        lda     #$60
        sta     <src+1
        cly
.v:     lda     [src],y
        cmp     #$FF
        bne     .mal
        iny
        bne     .v
        inc     <src+1
        lda     <src+1
        cmp     #$80
        bne     .v
        pla
        inc     a
        cmp     #$48
        bne     .bk
        lda     #0
        rts
.mal:   sta     <val
        pla
        jsr     anota
        lda     <val
        sta     <lido
        lda     #$FF
        sta     <esper
        rts
; espera a flash ate uns 7 segundos
pronta: stz     <t0
        stz     <t1
        lda     #40
        sta     <val
.l:     lda     R_STATE
        and     #2
        bne     .ok
        inc     <t0
        bne     .l
        inc     <t1
        bne     .l
        dec     <val
        bne     .l
        lda     #$F0
        sta     $6000
.ok:    rts

; inicia o comando de gravar um byte
fcmd:   jsr     so_area
        lda     #$AA
        sta     $6AAA
        lda     #$55
        sta     $6555
        lda     #$A0
        sta     $6AAA
        rts

; grava o banco <banco; C=1 se falhou. So toca nos bytes que faltam
grbanco:stz     <src
        lda     #$60
        sta     <src+1
        lda     #M_AREA
        sta     R_MAP
.pg:    jsr     pagina                  ; o que deve ficar -> SECTOR
        jsr     so_area
        cly
.b:     lda     #3
        sta     <tent
.de:    lda     [src],y
        cmp     SECTOR,y
        beq     .prox
        and     SECTOR,y                ; so da para trocar 1 por 0
        cmp     SECTOR,y
        bne     .mal
        lda     <tent
        beq     .mal
        dec     <tent
        lda     #1
        sta     <gravou
        jsr     fcmd
        lda     SECTOR,y
        sta     [src],y
        clx
        stz     <t0
.w:     lda     R_STATE
        and     #2
        bne     .de
        dex
        bne     .w
        dec     <t0
        bne     .w
.mal:   jsr     anota
        sec
        rts
.prox:  iny
        bne     .b
        inc     <src+1
        lda     <src+1
        cmp     #$80
        beq     .fim
        and     #3
        bne     .pg
        jsr     marca
        bra     .pg
.fim:   jsr     marca
        clc
        rts
marca:  lda     <banco                  ; 24 marcas: uma a cada 2 KB... 4 por banco, a partir da coluna 2
        dec     a
        bpl     .a
        lda     #5
.a:     asl     a
        asl     a
        asl     a
        sta     <t0
        lda     <src+1
        dec     a
        and     #$1C
        lsr     a
        lsr     a
        clc
        adc     <t0
        lsr     a
        clc
        adc     #2
        tax
        lda     #12
        jsr     setpos
        lda     #1
        sta     <cor
        lda     #'#'
        jmp     putc

; pagina [src] do banco <banco do PCE-PLUS (bancos 2 a 7 deste arquivo) -> SECTOR
pagina: lda     <banco
        clc
        adc     #2
        tam     #4
        lda     <src
        sta     <ptr
        lda     <src+1
        and     #$1F
        ora     #$80
        sta     <ptr+1
        cly
.l:     lda     [ptr],y
        sta     SECTOR,y
        iny
        bne     .l
        rts

; guarda onde e o que falhou, para a tela
anota:  lda     [src],y
        sta     <lido
        lda     SECTOR,y
        sta     <esper
        sty     <lugar
        tma     #3                      ; endereco = $100000 + (janela - $40) * $2000 + pagina
        and     #$3F
        sta     <t0
        and     #7
        asl     a
        asl     a
        asl     a
        asl     a
        asl     a
        sta     <t1
        lda     <src+1
        and     #$1F
        ora     <t1
        sta     <lugar+1
        lda     <t0
        lsr     a
        lsr     a
        lsr     a
        ora     #$10
        sta     <lugar+2
        rts

; le o bloco 2 inteiro e poe em <estado o que ha. A=1: ha algo fora dos 64 KB do PCE-PLUS
area:   stz     <estado
        stz     <banco
        lda     #M_AREA
        sta     R_MAP
        lda     #$40
        tam     #3
        ldx     #7
.n:     lda     $6000,x
        cmp     s_ass,x
        beq     .n1
        lda     #4
        tsb     <estado
.n1:    dex
        bpl     .n
.bk:    lda     <banco
        ora     #$40
        tam     #3
        stz     <src
        lda     #$60
        sta     <src+1
.pg:    lda     <banco
        cmp     #6
        bcs     .ff
        jsr     pagina
        bra     .cmp
.ff:    lda     #$FF
        cly
.f1:    sta     SECTOR,y
        iny
        bne     .f1
.cmp:   cly
.b:     lda     [src],y
        cmp     SECTOR,y
        beq     .ig
        lda     <banco
        cmp     #8
        bcs     .mal
        lda     #1
        tsb     <estado
        lda     [src],y
.ig:    cmp     #$FF
        beq     .nx
        lda     #2
        tsb     <estado
.nx:    iny
        bne     .b
        inc     <src+1
        lda     <src+1
        cmp     #$80
        bne     .pg
        inc     <banco
        lda     <banco
        cmp     #64
        bne     .bk
        stz     <banco
        lda     #0
        rts
.mal:   jsr     anota
        stz     <banco
        lda     #1
        rts

; confere os menus; A = linha do andamento. Z=1: certos. Bloco 0 inteiro; bloco 1: 128 KB do menu (sem o desvio) e o resto,
; que so tem de continuar como estava da primeira vez. Na volta, <letra diz qual: V, M ou, depois da primeira vez, X
menus:  sta     <tmp+2
        stz     <tmp+1                  ; andamento
        lda     #'V'
        jsr     .let
        stz     <bl
        lda     #$03
        sta     R_MAP
        jsr     crcini
        lda     #$40
        ldy     #$80
        jsr     .faixa
        ldy     #4
        jsr     crcok
        bne     .x
        lda     #'M'
        jsr     .let
        inc     <bl
        lda     #$13
        sta     R_MAP
        jsr     crcini
        lda     #$40
        ldy     #$50
        jsr     .faixa
        ldy     #8
        jsr     crcok
        bne     .x
        jsr     crcini
        lda     #$50
        ldy     #$80
        jsr     .faixa
        lda     <ja
        bne     .cmp
        tii     crc,crcb,4
        inc     <ja
        bra     .ok
.cmp:   ldx     #3
.c:     lda     <crc,x
        cmp     <crcb,x
        bne     .x
        dex
        bpl     .c
.ok:    lda     #M_AREA
        sta     R_MAP
        lda     #0
        rts
.x:     lda     #M_AREA
        sta     R_MAP
        lda     #1
        rts
.let:   ldx     <ja
        beq     .l1
        ldx     <letra                  ; ao conferir de novo por causa de um erro, a letra dele fica
        lda     #'X'
.l1:    sta     <letra
        rts
; soma os bancos A ate Y-1, de 8 em 8, com um ponto na tela a cada vez
.faixa: sty     <val
.k:     pha
        lda     <tmp+1
        clc
        adc     #2
        tax
        lda     <tmp+2
        jsr     setpos
        lda     #1
        sta     <cor
        lda     #'.'
        jsr     putc
        inc     <tmp+1
        pla
        pha
        clc
        adc     #8
        tax
        pla
        pha
        jsr     crcbn
        pla
        clc
        adc     #8
        cmp     <val
        bne     .k
        rts

; ---------------------------------------------------------------- CRC32
tabela: clx
.i:     stx     <crc
        stz     <crc+1
        stz     <crc+2
        stz     <crc+3
        ldy     #8
.b:     lsr     <crc+3
        ror     <crc+2
        ror     <crc+1
        ror     <crc
        bcc     .n
        lda     <crc
        eor     #$20
        sta     <crc
        lda     <crc+1
        eor     #$83
        sta     <crc+1
        lda     <crc+2
        eor     #$B8
        sta     <crc+2
        lda     <crc+3
        eor     #$ED
        sta     <crc+3
.n:     dey
        bne     .b
        lda     <crc
        sta     TAB,x
        lda     <crc+1
        sta     TAB+$100,x
        lda     <crc+2
        sta     TAB+$200,x
        lda     <crc+3
        sta     TAB+$300,x
        inx
        bne     .i
        rts
crcini: lda     #$FF
        sta     <crc
        sta     <crc+1
        sta     <crc+2
        sta     <crc+3
        rts
; soma os bancos A ate X-1, pela janela $6000
crcbn:  stx     <t1
.bk:    tam     #3
        pha
        stz     <src
        lda     #$60
        sta     <src+1
.pg:    lda     <src
        sta     <ptr
        lda     <src+1
        sta     <ptr+1
        cmp     #high(D_PAG)
        bcc     .vai
        lda     <bl
        cmp     #1
        bne     .vai
        tma     #3
        cmp     #$4C                    ; banco 12, de $B7E em diante: vazio no original
        beq     .des
        cmp     #$4B
        bne     .vai
        lda     <src+1
        cmp     #high(A_PAG)
        bne     .vai
        jsr     .leva
        lda     #$AB
        sta     SECTOR+low(A_PAG)
        bra     .vai
.des:   jsr     .leva
        lda     <src+1
        ldx     #low(D_PAG)
        cmp     #high(D_PAG)
        beq     .d1
        clx
.d1:    lda     #$FF
.d2:    sta     SECTOR,x
        inx
        bne     .d2
        bra     .vai
.leva:  lda     #low(SECTOR)
        sta     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
        cly
.t1:    lda     [src],y
        sta     SECTOR,y
        iny
        bne     .t1
        rts
.vai:   cly
.l:     lda     [ptr],y
        eor     <crc
        tax
        lda     <crc+1
        eor     TAB,x
        sta     <crc
        lda     <crc+2
        eor     TAB+$100,x
        sta     <crc+1
        lda     <crc+3
        eor     TAB+$200,x
        sta     <crc+2
        lda     TAB+$300,x
        sta     <crc+3
        iny
        bne     .l
        inc     <src+1
        lda     <src+1
        cmp     #$80
        bne     .pg
        pla
        inc     a
        cmp     <t1
        beq     .fim
        jmp     .bk
.fim:   rts
; Z=1 se o CRC e o de v_crcp+Y
crcok:  clx
.l:     lda     <crc,x
        eor     #$FF
        cmp     v_crcp,y
        bne     .x
        iny
        inx
        cpx     #4
        bne     .l
.x:     rts

; ---------------------------------------------------------------- cartucho, botoes e partida
; Z=1 se liberou
abre:   lda     #$A5
        sta     R_KEY1
        lda     #$56
        sta     R_KEY2
        stz     R_CFG
        lda     #3                      ; cartao solto
        sta     R_SPICFG
        lda     #$33
        sta     R_MAP
        ldx     #4                      ; algo encobre a assinatura?
.c:     lda     $E000,x
        cmp     s_ass,x
        bne     .ok
        inx
        cpx     #8
        bne     .c
        lda     #1
        rts
.ok:    lda     #0
        rts
tranca: lda     #$43
        sta     R_MAP
        lda     #3
        sta     R_CFG
        stz     R_KEY1
        rts

; Z=1 se so o botao <quer esta apertado (ignora a leitura extra do controle de 6 botoes)
botao:  ldy     #40
.o:     jsr     .umle
        bne     .n
        dey
        bne     .o
        cla
        rts
.n:     lda     #1
        rts
.umle:  lda     #1
        sta     $1000
        lda     #3
        sta     $1000
        jsr     .esp
        lda     #1
        sta     $1000
        jsr     .esp
        lda     $1000
        and     #15
        beq     .umle
        stz     $1000
        jsr     .esp
        lda     $1000
        and     #15
        eor     <quer
        rts
.esp:   pha
        pla
        pha
        pla
        rts

; abre o PCE-PLUS do bloco 2, com a memoria limpa
liga:   sei
        st0     #5
        st1     #0
        st2     #0
        tii     pula,$3F00,pulaf-pula
        jmp     $3F00
pula:   stz     $2000
        tii     $2000,$2001,$1EFF
        lda     #2
        sta     R_MAP
        sta     R_CFG
        stz     R_KEY1
        jmp     [$FFFE]
pulaf:

setpos: sta     <t0                     ; A=linha, X=coluna
        st0     #0
        stz     <tmp+3
        lda     <t0
        ldy     #5
.s:     asl     a
        rol     <tmp+3
        dey
        bne     .s
        sax
        sta     <t0
        sax
        ora     <t0
        sta     VDC_DL
        lda     <tmp+3
        sta     VDC_DH
        st0     #2
        rts

puts:   sta     <ptr
        stx     <ptr+1
        cly
.l:     lda     [ptr],y
        beq     .e
        jsr     putc
        iny
        bra     .l
.e:     rts

hex:    pha
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        jsr     nib
        pla
nib:    and     #15
        cmp     #10
        bcc     .d
        adc     #6
.d:     adc     #'0'
putc:   sta     VDC_DL
        lda     <cor
        asl     a
        asl     a
        asl     a
        asl     a
        ora     #1
        sta     VDC_DH
        rts

s_ass:  db      "PCE-PLUS INSTA01"
s_tit:  db      "PCE-PLUS: INSTALAR",0
s_c1:   db      "Este arquivo",0
s_c2:   db      "Menu de fabrica",0
s_c3:   db      "Menu original",0
s_c4:   db      "PCE-PLUS interno",0
s_c5:   db      "Abrir ao ligar",0
s_ok:   db      "CERTO",0
s_vaz:  db      "NAO TEM",0
s_inc:  db      "INCOMPLETO",0
s_out:  db      "OUTRA VERSAO",0
s_sim:  db      "SIM",0
s_nao:  db      "NAO",0
s_i1:   db      "Segure I por 3 segundos:",0
s_ins:  db      "instala o PCE-PLUS.",0
s_atu:  db      "atualiza o PCE-PLUS.",0
s_lig:  db      "passa a abrir ao ligar.",0
s_i2:   db      "Segure II por 3 segundos:",0
s_des:  db      "deixa de abrir ao ligar.",0
s_run:  db      "RUN: abre o PCE-PLUS.",0
s_fez:  db      "PRONTO.",0
s_gra:  db      "Gravando. Nao desligue.",0
s_conf: db      "Conferindo os menus...",0
s_foto: db      "Tire uma foto desta tela.",0
s_err:  db      "PAROU: erro ",0
s_lug:  db      "Dados: ",0
s_nada: db      "Nada foi gravado.",0
s_int:  db      "Os menus estao iguais.",0
s_mud:  db      "Menu original DIFERENTE!",0
t_dif:  db      "ASVMDO"
s_nc1:  db      "Este cartucho e diferente:",0
s_nc2:  db      "nao da para instalar nele.",0
s_nc3:  db      "Tente usar sem instalar:",0
s_nc4:  db      "abra o !MENU PCEPLUS pelo",0
s_nc5:  db      "menu original do cartucho.",0
s_cod:  db      "Codigo: ",0
s_ver:  .incbin "versao.bin"
vaga:   db      $68,$68,$CC,$7E,$AB,$4C,$81,$8B   ; pla, pla, interruptor, jmp ao corpo do primeiro desvio
cod:    .incbin "desvio.bin"
fimprog:
        .if     fimprog > SECTOR
        .fail   Programa grande demais
        .endif
