; Teste v0.5: lista os jogos do cartao e abre um deles.
; GRAVA NA FLASH, so nos blocos 3 e 4 (area de jogos), como o menu original.
; Travas: (1) o mapa so recebe as constantes $33 e $43 antes de gravar, conferidas a cada comando;
; (2) antes de apagar, confere que o bloco 3 e este programa e que o menu esta no bloco 1;
; (3) nunca usa $E006=$08; (4) cada setor gravado e relido e comparado.
; No cartao, so le (CMD17). O programa inteiro roda da RAM do console.

VDC_AR  = $0000
VDC_DL  = $0002
VDC_DH  = $0003
R_SPI   = $E000
R_STATE = $E004
R_KEY1  = $E005
R_CFG   = $E006
R_MAP   = $E007
R_SPICFG= $E008
R_KEY2  = $E00A

ptr     = $2010
cor     = $2012
cnt     = $2013
t0      = $2014
t1      = $2015
row     = $2016
hc      = $2017
arg     = $2018     ; 4, MSB primeiro
tmp     = $201C     ; 4
sl      = $2020     ; 4 setor a ler
part    = $2024     ; 4
fat0    = $2028     ; 4 inicio da FAT
data0   = $202C     ; 4 inicio dos dados
root    = $2030     ; 4 cluster da raiz
cl      = $2034     ; 4 cluster atual
lba     = $2038     ; 4 setor atual do arquivo
fsec    = $203C     ; 4 setor da FAT em memoria
left    = $2040     ; setores que faltam no cluster
spc     = $2041
nfat    = $2042
dst     = $2043     ; 2
dircl   = $2045     ; 4 pasta atual
parcl   = $2049     ; 4 pasta de cima
pagina  = $204D
skip    = $204E     ; 2
nent    = $2050
more    = $2051
sel     = $2052
pad     = $2053
prev    = $2054
new     = $2055
rep     = $2056
lfn     = $2057
size    = $2058     ; 4
nbank   = $205C
esp     = $205D     ; jogo de 384 KB
hdr     = $205E
banco   = $205F
curmap  = $2060
win     = $2061
apagou  = $2062
secn    = $2063
ep      = $2064     ; 2
off     = $2066
isdir   = $2067
codigo  = $2068
val     = $2069
clcnt   = $206A
nome    = $2070     ; 29
total   = $2090     ; 2 itens da pasta
item    = $2092     ; 2
fi      = $2095     ; 2 ficha a acessar
ndirs   = $2097     ; 2 quantas pastas
lo      = $2099     ; 2 busca da posicao
hi      = $209B     ; 2
mid     = $209D     ; 2
fundo   = $209F     ; quantas pastas abaixo da raiz
selv    = $20A0     ; linha a marcar depois de listar
p_pag   = $20A1     ; 12 pagina e linha de cada pasta de cima
p_sel   = $20AD     ; 12
modo    = $2094     ; 0 = leitura em bloco, 1 = byte a byte

LIN     = 20                    ; linhas da lista
MAXIT   = 768                   ; fichas de 32 palavras na VRAM, a partir de $2000
NIVEIS  = 12
ORD     = $3500                 ; ordem da lista: 768 numeros de ficha (2 bytes)
NOMU    = $34E0                 ; nome novo em maiusculas, para comparar
ETAB    = $3B40                 ; 9 tabelas de 20
E_CL0   = ETAB
E_CL1   = ETAB+20
E_CL2   = ETAB+40
E_CL3   = ETAB+60
E_S0    = ETAB+80
E_S1    = ETAB+100
E_S2    = ETAB+120
E_S3    = ETAB+140
E_DIR   = ETAB+160
SECTOR  = $3C00
FSEC    = $3E00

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

CP4     .macro                  ; copia 4 bytes: origem, destino
        lda     \1
        sta     \2
        lda     \1+1
        sta     \2+1
        lda     \1+2
        sta     \2+2
        lda     \1+3
        sta     \2+3
        .endm

        .code
        .bank   0
        .org    $E000
assin:  db      "ABRE-JOGO-V0.5  "      ; 16 bytes que os registradores encobrem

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
        tii     $4200,$2200,$1940       ; programa (banco 1) para a RAM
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
        db      5,$88,$00
        db      $FF

        ;       indice, cor (GGGRRRBBB)
ctab:   db      $00,$02,$00             ; fundo azul escuro
        db      $01,$FF,$01             ; branco
        db      $11,$C2,$01             ; verde
        db      $21,$79,$00             ; vermelho claro
        db      $31,$F8,$01             ; amarelo

font:   .incbin "fonte.bin"

nada:   rti
        .org    $FFF6
        dw      nada,nada,nada,nada,reset

        .bank   1
        .org    $2200
main:   DIZ     1,2,3,s_tit
        jsr     libera
        beq     .c
        lda     #'A'
        jmp     erro
.c:     jsr     sdinit
        cmp     #0
        beq     .m
        ora     #$30
        jmp     erro
.m:     lda     #1
        sta     <modo
        jsr     monta
        beq     .r
        lda     #'F'
        jmp     erro
.r:     jsr     provar
        CP4     <root,<dircl
        stz     <pagina
        stz     <fundo
        stz     <selv
        lda     #$FF                    ; ignora botao que ja vem apertado do menu original
        sta     <prev

entra:  jsr     varre
        cmp     #0
        beq     .ok
        lda     #'L'
        jmp     erro
.ok:
lista:  jsr     mostra
        lda     <selv
        sta     <sel
        stz     <selv
        jsr     cursor
laco:   jsr     quadro
        lda     <new
        bit     #$10
        beq     .n1
        lda     <sel                    ; cima
        beq     laco
        jsr     apaga
        dec     <sel
        jsr     cursor
        bra     laco
.n1:    bit     #$40
        beq     .n2
        lda     <sel                    ; baixo
        inc     a
        cmp     <nent
        bcs     laco
        jsr     apaga
        inc     <sel
        jsr     cursor
        bra     laco
.n2:    bit     #$20
        beq     .n3
        lda     <more                   ; direita
        beq     laco
        inc     <pagina
        bra     lista
.n3:    bit     #$80
        beq     .n4
        lda     <pagina                   ; esquerda
        beq     laco
        dec     <pagina
        bra     lista
.n4:    bit     #$02
        beq     .n5
        ldx     <fundo                  ; II: pasta de cima, na posicao em que estava
        bne     .sobe
        jmp     laco
.sobe:  dex
        stx     <fundo
        stz     <pagina
        cpx     #NIVEIS
        bcs     .s2
        lda     <p_pag,x
        sta     <pagina
        lda     <p_sel,x
        sta     <selv
.s2:    CP4     <parcl,<dircl
        jmp     entra
.n5:    and     #$09
        beq     .nada
        lda     <nent
        bne     .abr
.nada:  jmp     laco
.abr:
        ldx     <sel                    ; I ou RUN: abre
        lda     E_CL0,x
        sta     <cl
        lda     E_CL1,x
        sta     <cl+1
        lda     E_CL2,x
        sta     <cl+2
        lda     E_CL3,x
        sta     <cl+3
        lda     E_DIR,x
        beq     .arq
        CP4     <cl,<dircl
        ldx     <fundo
        cpx     #NIVEIS
        bcs     .d2
        lda     <pagina
        sta     <p_pag,x
        lda     <sel
        sta     <p_sel,x
.d2:    inc     <fundo
        stz     <pagina
        jmp     entra
.arq:   lda     E_S0,x
        sta     <size
        lda     E_S1,x
        sta     <size+1
        lda     E_S2,x
        sta     <size+2
        lda     E_S3,x
        sta     <size+3
        jmp     abre

cursor: lda     #'>'
        bra     cur2
apaga:  lda     #' '
cur2:   pha
        lda     #3
        sta     <cor
        lda     <sel
        clc
        adc     #4
        ldx     #1
        jsr     setpos
        pla
        jmp     putc

; ------------------------------------------------ controle (2 ou 6 botoes)
quadro: lda     $0000
        bit     #$20
        beq     quadro
.le:    lda     #1
        sta     $1000
        lda     #3
        sta     $1000
        jsr     espera
        lda     #1
        sta     $1000
        jsr     espera
        lda     $1000
        and     #$0F
        beq     .seis                   ; quatro direcoes juntas = botoes extras
        asl     a
        asl     a
        asl     a
        asl     a
        sta     <t0
        stz     $1000
        jsr     espera
        lda     $1000
        and     #$0F
        ora     <t0
        eor     #$FF
        sta     <pad
        bra     .fim
.seis:  stz     $1000
        jsr     espera
        bra     .le2
.le2:   lda     #1                      ; a leitura seguinte traz as direcoes
        sta     $1000
        lda     #3
        sta     $1000
        jsr     espera
        lda     #1
        sta     $1000
        jsr     espera
        lda     $1000
        and     #$0F
        asl     a
        asl     a
        asl     a
        asl     a
        sta     <t0
        stz     $1000
        jsr     espera
        lda     $1000
        and     #$0F
        ora     <t0
        eor     #$FF
        sta     <pad
.fim:   lda     <prev
        eor     #$FF
        and     <pad
        sta     <new
        lda     <pad
        cmp     <prev
        sta     <prev
        beq     .igual
        lda     #24
        sta     <rep
        rts
.igual: and     #$50                    ; cima/baixo repetem
        beq     .x
        dec     <rep
        bne     .x
        sta     <new
        lda     #5
        sta     <rep
.x:     rts
espera: pha
        pla
        nop
        nop
        rts

; ------------------------------------------------ cartucho
libera: lda     #$A5
        sta     R_KEY1
        lda     #$56
        sta     R_KEY2
        stz     R_CFG
        lda     #1                      ; cartao solto, lento (bit 1 ligado = rapido)
        sta     R_SPICFG
        lda     #$33
        sta     R_MAP
        ldx     #4                      ; algo encobre a assinatura?
.l:     lda     $E000,x
        cmp     s_ass,x
        bne     .ok
        inx
        cpx     #8
        bne     .l
        lda     #1
        rts
.ok:    lda     #0
        rts

; Z=1 se os blocos estao onde esperamos. So le.
confere:lda     #$40
        tam     #3
        lda     #$13                    ; bloco 1 tem de ser o menu
        sta     R_MAP
        jsr     trbo
        bne     .x
        lda     #$33                    ; bloco 3 tem de ser este programa
        sta     R_MAP
        clx
.a:     lda     $6000,x
        cmp     s_ass,x
        bne     .x
        inx
        cpx     #16
        bne     .a
        lda     #$43                    ; bloco 4 nao pode ser o menu
        sta     R_MAP
        jsr     trbo
        beq     .ruim
        lda     #$33
        sta     R_MAP
        lda     #0
        rts
.ruim:  lda     #1
.x:     rts
trbo:   ldx     #3
.l:     lda     $60F0,x
        cmp     s_trbo,x
        bne     .x
        dex
        bpl     .l
        lda     #0
.x:     rts

; escolhe na janela $6000 o banco <banco do jogo
mapbank:lda     #$33
        sta     <curmap
        lda     <esp
        beq     .normal
        lda     <banco                   ; 384 KB: os 128 KB finais no bloco 4
        cmp     #32
        bcc     .put
        sbc     #32
        bra     .b4
.normal:lda     <banco
        cmp     #64
        bcc     .put
        sbc     #64
.b4:    ldx     #$43
        stx     <curmap
.put:   and     #$3F
        ora     #$40
        sta     <win
        tam     #3
        lda     <curmap
        sta     R_MAP
        rts

; unica rotina que inicia comando de flash: A = comando
fcmd:   pha
        lda     <curmap
        cmp     #$33
        beq     .ok
        cmp     #$43
        beq     .ok
        pla
        lda     #'M'
        jmp     erro
.ok:    sta     R_MAP
        lda     #$AA
        sta     $6AAA
        lda     #$55
        sta     $6555
        pla
        sta     $6AAA
        rts

; espera a flash; C=1 se passou do tempo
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
        sec
        rts
.ok:    clc
        rts

; apaga o setor de 64 KB que comeca na janela atual
setor64:lda     #1
        sta     <apagou
        lda     #$80
        jsr     fcmd
        lda     #$AA
        sta     $6AAA
        lda     #$55
        sta     $6555
        lda     <win
        ldy     #8
.l:     tam     #3
        pha
        lda     #$30
        sta     $6000
        pla
        inc     a
        dey
        bne     .l
        lda     <win
        tam     #3
        jmp     pronta

; grava SECTOR (512 bytes) em [ptr] e confere; C=1 se falhou
grava:  lda     #low(SECTOR)
        sta     <ep
        lda     #high(SECTOR)
        sta     <ep+1
        lda     #2
        sta     <cnt
.pag:   cly
.b:     lda     [ep],y
        cmp     #$FF
        beq     .prox
        lda     #$A0
        jsr     fcmd
        lda     [ep],y
        sta     [ptr],y
        clx
.w:     lda     R_STATE
        and     #2
        bne     .prox
        dex
        bne     .w
        sec
        rts
.prox:  iny
        bne     .b
.v:     lda     [ptr],y
        cmp     [ep],y
        bne     .ruim
        iny
        bne     .v
        inc     <ep+1
        inc     <ptr+1
        dec     <cnt
        bne     .pag
        clc
        rts
.ruim:  sec
        rts

; ------------------------------------------------ abrir um jogo
abre:   stz     <apagou
        DIZ     25,1,3,s_abr
        ; tamanho: multiplo de 8 KB, com ou sem cabecalho de 512, ate 1 MB
        lda     #'T'
        sta     <codigo
        lda     <size+3
        bne     .ruim
        lda     <size+2
        cmp     #$11
        bcs     .ruim
        lda     <size
        bne     .ruim
        stz     <hdr
        lda     <size+1
        and     #$1F
        beq     .sh
        cmp     #2
        bne     .ruim
        inc     <hdr
.sh:    lda     <size+1
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        sta     <nbank
        lda     <size+2
        asl     a
        asl     a
        asl     a
        ora     <nbank
        sta     <nbank
        beq     .ruim
        cmp     #129
        bcs     .ruim
        stz     <esp
        cmp     #48
        bne     .cad
        inc     <esp
.cad:   ; percorre o arquivo na FAT antes de apagar qualquer coisa
        lda     #'C'
        sta     <codigo
        CP4     <cl,<parcl              ; guarda o inicio
        jsr     conta
        bne     .ruim
        CP4     <parcl,<cl
        jsr     abrecl
        lda     #'P'
        sta     <codigo
        jsr     confere
        bne     .ruim
        bra     .apaga
.ruim:  lda     <codigo
        jmp     erro
.apaga: DIZ     25,1,3,s_apa
        stz     <banco
.ap:    jsr     mapbank
        lda     <win
        and     #7
        bne     .ap2
        jsr     setor64
        lda     #'E'
        sta     <codigo
        bcs     .ruim
.ap2:   inc     <banco
        lda     <banco
        cmp     <nbank
        bne     .ap
        ; grava
        DIZ     25,1,3,s_gra
        lda     #'R'
        sta     <codigo
        lda     <hdr
        beq     .g0
        jsr     proximo
        bne     .ruim
.g0:    stz     <banco
.g1:    lda     #3
        sta     <cor
        lda     #25
        ldx     #12
        jsr     setpos
        lda     <banco
        jsr     hex
        lda     #'/'
        jsr     putc
        lda     <nbank
        jsr     hex
        stz     <ptr
        lda     #$60
        sta     <ptr+1
        lda     #16
        sta     <secn
.g2:    lda     #'R'
        sta     <codigo
        jsr     proximo
        bne     .rui2
        jsr     mapbank
        lda     #'G'
        sta     <codigo
        jsr     grava
        bcs     .rui2
        dec     <secn
        bne     .g2
        inc     <banco
        lda     <banco
        cmp     <nbank
        bne     .g1
        jsr     regiao
        jmp     parte
.rui2:  jmp     .ruim

; jogos americanos que recusam o console japones: troca 1 byte, como o menu original
regiao: stz     <banco
        jsr     mapbank
        stz     <ptr
        lda     #$60
        sta     <ptr+1
.l:     cly
.c:     lda     [ptr],y
        cmp     s_reg,y
        bne     .no
        iny
        cpy     #19
        bne     .c
        lda     #$A0
        jsr     fcmd
        ldy     #5
        lda     #$80
        sta     [ptr],y
        jmp     pronta
.no:    inc     <ptr
        bne     .l
        inc     <ptr+1
        lda     <ptr+1
        cmp     #$80
        bne     .l
        rts

; entrega o console ao jogo
parte:  st0     #5
        st1     #0
        st2     #0
        st0     #0
        st1     #0
        st2     #0
        st0     #2
        ldy     #$80
        clx
        st1     #0
.v:     st2     #0
        dex
        bne     .v
        dey
        bne     .v
        stz     $0402
        stz     $0403
        clx
        ldy     #2
.p:     stz     $0404
        stz     $0405
        dex
        bne     .p
        dey
        bne     .p
        lda     #1
        sta     R_SPICFG
        st0     #5
        st1     #8
        lda     $0000
.w:     lda     $0000
        and     #$20
        beq     .w
        st1     #0
        lda     $0000
        lda     #3
        sta     R_CFG
        lda     #$43
        sta     R_MAP
        cla
        sta     R_KEY1
        sta     $FFF0
        tam     #7
        csl
        jmp     [$FFFE]

; ------------------------------------------------ erro: A = letra
erro:   sta     <codigo
        DIZ     25,1,2,s_err
        lda     <codigo
        jsr     putc
        lda     <apagou
        bne     .desl
        DIZ     26,1,0,s_nada
.p:     bra     .p
.desl:  DIZ     26,1,0,s_desl
.q:     bra     .q

; ------------------------------------------------ FAT32
monta:  stz     <sl                     ; A/Z=0 se deu certo
        stz     <sl+1
        stz     <sl+2
        stz     <sl+3
        lda     #$FF
        sta     <fsec+3
        stz     <part
        stz     <part+1
        stz     <part+2
        stz     <part+3
        jsr     lesec
        bne     .x
        jsr     isfat
        beq     .f
        CP4     SECTOR+$1C6,<part
        CP4     <part,<sl
        jsr     lesec
        bne     .x
        jsr     isfat
        beq     .f
.x:     lda     #1
        rts
.f:     lda     SECTOR+13
        sta     <spc
        beq     .x
        lda     SECTOR+12               ; so setor de 512
        cmp     #2
        bne     .x
        CP4     SECTOR+44,<root
        lda     SECTOR+16
        sta     <nfat
        beq     .x
        clc
        lda     <part
        adc     SECTOR+14
        sta     <fat0
        lda     <part+1
        adc     SECTOR+15
        sta     <fat0+1
        lda     <part+2
        adc     #0
        sta     <fat0+2
        lda     <part+3
        adc     #0
        sta     <fat0+3
        CP4     <fat0,<data0
.m:     clc
        clx
        ldy     #4
.a:     lda     <data0,x
        adc     SECTOR+36,x
        sta     <data0,x
        inx
        dey
        bne     .a
        dec     <nfat
        bne     .m
        lda     #0
        rts

isfat:  clx
.l:     lda     SECTOR+82,x
        cmp     s_fat,x
        bne     .x
        inx
        cpx     #5
        bne     .l
.x:     rts

; prepara a leitura a partir do cluster cl
abrecl: lda     <cl                     ; 0 = raiz
        ora     <cl+1
        ora     <cl+2
        ora     <cl+3
        bne     .n
        CP4     <root,<cl
.n:     sec
        lda     <cl
        sbc     #2
        sta     <lba
        lda     <cl+1
        sbc     #0
        sta     <lba+1
        lda     <cl+2
        sbc     #0
        sta     <lba+2
        lda     <cl+3
        sbc     #0
        sta     <lba+3
        lda     <spc
        sta     <left
.s:     lsr     a
        beq     .d
        asl     <lba
        rol     <lba+1
        rol     <lba+2
        rol     <lba+3
        bra     .s
.d:     clc
        clx
        ldy     #4
.a:     lda     <lba,x
        adc     <data0,x
        sta     <lba,x
        inx
        dey
        bne     .a
        rts

; cl = proximo cluster. A=0 ok, 1 fim ou erro
proxcl: lda     <cl
        asl     a
        lda     <cl+1
        rol     a
        sta     <tmp
        lda     <cl+2
        rol     a
        sta     <tmp+1
        lda     <cl+3
        rol     a
        sta     <tmp+2
        stz     <tmp+3
        clc
        clx
        ldy     #4
.a:     lda     <tmp,x
        adc     <fat0,x
        sta     <sl,x
        inx
        dey
        bne     .a
        ldx     #3
.c:     lda     <sl,x
        cmp     <fsec,x
        bne     .ler
        dex
        bpl     .c
        bra     .tem
.ler:   lda     #$FF
        sta     <fsec+3
        lda     #high(FSEC)
        jsr     lesec2
        bne     .f
        CP4     <sl,<fsec
.tem:   lda     <cl
        and     #$7F
        asl     a
        asl     a
        sta     <ep
        lda     #high(FSEC)
        adc     #0
        sta     <ep+1
        cly
        lda     [ep],y
        sta     <cl
        iny
        lda     [ep],y
        sta     <cl+1
        iny
        lda     [ep],y
        sta     <cl+2
        iny
        lda     [ep],y
        and     #$0F
        sta     <cl+3
        cmp     #$0F
        beq     .f
        ora     <cl+2
        ora     <cl+1
        bne     .ok
        lda     <cl
        cmp     #2
        bcc     .f
.ok:    lda     #0
        rts
.f:     lda     #1
        rts

; le em SECTOR o proximo setor do arquivo aberto. A=0 ok
proximo:lda     <left
        bne     .t
        jsr     proxcl
        bne     .x
        jsr     abrecl
.t:     CP4     <lba,<sl
        jsr     lesec
        bne     .x
        dec     <left
        inc     <lba
        bne     .ok
        inc     <lba+1
        bne     .ok
        inc     <lba+2
        bne     .ok
        inc     <lba+3
.ok:    lda     #0
.x:     rts

; o arquivo tem clusters suficientes para nbank? A=0 sim
conta:  lda     <cl
        ora     <cl+1
        ora     <cl+2
        ora     <cl+3
        beq     .f
        lda     <nbank                  ; setores = nbank*16 (+1)
        sta     <tmp
        cla
        ldx     #4
.m:     asl     <tmp
        rol     a
        dex
        bne     .m
        sta     <skip+1
        lda     <tmp
        ora     <hdr
        sta     <skip
.l:     sec
        lda     <skip
        sbc     <spc
        sta     <skip
        lda     <skip+1
        sbc     #0
        sta     <skip+1
        bcc     .ok
        ora     <skip
        beq     .ok
        jsr     proxcl
        beq     .l
.f:     lda     #1
        rts
.ok:    lda     #0
        rts

; le 16 setores da raiz pelos dois metodos; so usa o bloco se todos baterem
provar: CP4     <data0,<sl
        lda     #16
        sta     <cnt
.s:     lda     #1
        sta     <modo
        lda     #high(FSEC)
        jsr     lesec2
        bne     .seg
        stz     <modo
        jsr     lesec
        bne     .seg
        clx
.c:     lda     SECTOR,x
        cmp     FSEC,x
        bne     .seg
        lda     SECTOR+256,x
        cmp     FSEC+256,x
        bne     .seg
        inx
        bne     .c
        inc     <sl
        bne     .p
        inc     <sl+1
        bne     .p
        inc     <sl+2
        bne     .p
        inc     <sl+3
.p:     dec     <cnt
        bne     .s
        lda     #$FF                    ; FSEC foi usado como rascunho
        sta     <fsec+3
        DIZ     2,2,0,s_rap
        rts
.seg:   lda     #1
        sta     <modo
        lda     #$FF
        sta     <fsec+3
        DIZ     2,2,0,s_seg
        rts

lesec:  lda     #high(SECTOR)
lesec2: sta     <dst+1
        stz     <dst
        lda     <hc
        beq     .byte
        lda     <sl
        sta     <arg+3
        lda     <sl+1
        sta     <arg+2
        lda     <sl+2
        sta     <arg+1
        lda     <sl+3
        sta     <arg
        bra     .go
.byte:  stz     <arg+3
        lda     <sl
        asl     a
        sta     <arg+2
        lda     <sl+1
        rol     a
        sta     <arg+1
        lda     <sl+2
        rol     a
        sta     <arg
.go:    lda     #$51                    ; CMD17
        ldx     #$FF
        jsr     sdcmd
        cmp     #0
        bne     .x
        clx
        cly
.w:     jsr     spi_ff
        cmp     #$FE
        beq     .data
        dex
        bne     .w
        dey
        bne     .w
        lda     #1
.x:     rts
.data:  lda     <modo
        beq     .rap
        ldx     #2                      ; byte a byte, esperando cada um
        cly
.b:     jsr     spi_ff
        sta     [dst],y
        iny
        bne     .b
        inc     <dst+1
        dex
        bne     .b
        jsr     spi_ff
        bra     .crc
.rap:   lda     <dst                    ; leitura acelerada, na mesma ordem do menu oficial
        sta     .bloco+3
        lda     <dst+1
        sta     .bloco+4
        lda     R_SPICFG
        ora     #4
        sta     R_SPICFG
        lda     R_SPI
.bloco: tai     R_SPI,SECTOR,512
        lda     R_SPI
        lda     R_SPICFG
        and     #3
        sta     R_SPICFG
.crc:   jsr     spi_ff
        lda     R_SPICFG
        ora     #1
        sta     R_SPICFG
        jsr     spi_ff
        lda     #0
        rts

; ------------------------------------------------ lista da pasta
; mostra a pagina atual, so com o que ja esta na VRAM
mostra: DIZ     26,1,0,s_aju
        stz     <item+1                 ; item = pagina*20
        lda     <pagina
        asl     a
        asl     a
        sta     <item
        lda     <pagina
        ldx     #4
.m:     asl     a
        rol     <item+1
        dex
        bne     .m
        clc
        adc     <item
        sta     <item
        bcc     .z
        inc     <item+1
.z:     stz     <nent
        stz     <more
        stz     <row
.lin:   lda     <item                   ; acabou a pasta?
        cmp     <total
        lda     <item+1
        sbc     <total+1
        bcs     .vazia
        lda     <item                   ; qual ficha esta nessa posicao
        ldx     <item+1
        jsr     pord
        lda     [ptr]
        sta     <fi
        ldy     #1
        lda     [ptr],y
        sta     <fi+1
        jsr     ficha                   ; endereco da ficha em X:A
        st0     #1
        sta     VDC_DL
        stx     VDC_DH
        st0     #2
        clx
.n:     lda     VDC_DL
        sta     <nome,x
        inx
        lda     VDC_DH
        sta     <nome,x
        inx
        cpx     #28
        bne     .n
        ldx     <row
        lda     VDC_DL
        sta     E_CL0,x
        lda     VDC_DH
        sta     E_CL1,x
        lda     VDC_DL
        sta     E_CL2,x
        lda     VDC_DH
        sta     E_CL3,x
        lda     VDC_DL
        sta     E_S0,x
        lda     VDC_DH
        sta     E_S1,x
        lda     VDC_DL
        sta     E_S2,x
        lda     VDC_DH
        sta     E_S3,x
        lda     VDC_DL
        sta     E_DIR,x
        beq     .cor
        lda     #1                      ; pastas em verde
.cor:   sta     <cor
        inc     <nent
        inc     <item
        bne     .poe
        inc     <item+1
        bra     .poe
.vazia: clx
.v:     stz     <nome,x
        inx
        cpx     #28
        bne     .v
.poe:   lda     <row
        clc
        adc     #4
        ldx     #1
        jsr     setpos
        lda     #' '
        jsr     putc
        lda     #' '
        jsr     putc
        clx
.p:     lda     <nome,x                 ; completa com espacos: nao pisca
        bne     .q
        lda     #' '
.q:     phx
        jsr     putc
        plx
        inx
        cpx     #28
        bne     .p
        inc     <row
        lda     <row
        cmp     #LIN
        beq     .cheia
        jmp     .lin
.cheia:
        lda     <item
        cmp     <total
        lda     <item+1
        sbc     <total+1
        bcs     .fim
        inc     <more
.fim:   rts

; X:A = $2000 + fi*32
ficha:  lda     <fi+1
        sta     <tmp+1
        lda     <fi
        ldy     #5
.s:     asl     a
        rol     <tmp+1
        dey
        bne     .s
        pha
        lda     <tmp+1
        clc
        adc     #$20
        tax
        pla
        rts

; ptr = ORD + 2*(X:A)
pord:   stx     <ptr+1
        asl     a
        rol     <ptr+1
        sta     <ptr
        lda     <ptr+1
        clc
        adc     #high(ORD)              ; ORD comeca em pagina cheia
        sta     <ptr+1
        rts

; maiuscula
MAI     .macro
        cmp     #'a'
        bcc     .m\@
        cmp     #'z'+1
        bcs     .m\@
        and     #$DF
.m\@:
        .endm

; poe a ficha 'item' (nome em 'nome', tipo em isdir) no lugar certo de ORD:
; pastas primeiro, cada grupo em ordem alfabetica
encaixa:lda     <ptr
        pha
        lda     <ptr+1
        pha
        clx
.u:     lda     <nome,x
        MAI
        sta     NOMU,x
        inx
        cpx     #28
        bne     .u
        lda     <isdir
        beq     .arq
        stz     <lo
        stz     <lo+1
        lda     <ndirs
        sta     <hi
        lda     <ndirs+1
        sta     <hi+1
        inc     <ndirs
        bne     .ini
        inc     <ndirs+1
        bra     .ini
.arq:   lda     <ndirs
        sta     <lo
        lda     <ndirs+1
        sta     <lo+1
        lda     <item
        sta     <hi
        lda     <item+1
        sta     <hi+1
.ini:   lda     <hi                     ; 1a tentativa: depois do ultimo (pasta ja em ordem)
        sec
        sbc     #1
        sta     <mid
        lda     <hi+1
        sbc     #0
        sta     <mid+1
        lda     <lo
        cmp     <hi
        lda     <lo+1
        sbc     <hi+1
        bcc     .cmp
        jmp     .achou
.busca: lda     <lo
        cmp     <hi
        lda     <lo+1
        sbc     <hi+1
        bcc     .meio
        jmp     .achou
.meio:  clc
        lda     <lo
        adc     <hi
        sta     <mid
        lda     <lo+1
        adc     <hi+1
        lsr     a
        sta     <mid+1
        ror     <mid
.cmp:   lda     <mid
        ldx     <mid+1
        jsr     pord
        lda     [ptr]
        sta     <fi
        ldy     #1
        lda     [ptr],y
        sta     <fi+1
        jsr     ficha
        st0     #1
        sta     VDC_DL
        stx     VDC_DH
        st0     #2
        clx
.l:     lda     VDC_DL
        MAI
        cmp     NOMU,x
        bne     .dif
        inx
        lda     VDC_DH
        MAI
        cmp     NOMU,x
        bne     .dif
        inx
        cpx     #28
        bne     .l
        clc                             ; iguais: o novo fica depois
.dif:   bcc     .maior
        lda     <mid                    ; o da lista e maior: novo vem antes
        sta     <hi
        lda     <mid+1
        sta     <hi+1
        jmp     .busca
.maior: lda     <mid
        clc
        adc     #1
        sta     <lo
        lda     <mid+1
        adc     #0
        sta     <lo+1
        jmp     .busca

.achou: lda     <item                   ; abre espaco: move de tras para a frente
        ldx     <item+1
        jsr     pord
        sec
        lda     <ptr
        sbc     #1
        sta     .mv+1
        lda     <ptr+1
        sbc     #0
        sta     .mv+2
        clc
        lda     <ptr
        adc     #1
        sta     .mv+3
        lda     <ptr+1
        adc     #0
        sta     .mv+4
        sec
        lda     <item
        sbc     <lo
        sta     .mv+5
        lda     <item+1
        sbc     <lo+1
        asl     .mv+5
        rol     a
        sta     .mv+6
        ora     .mv+5
        beq     .poe                    ; zero seria 64 KB
.mv:    tdd     ORD,ORD,2
.poe:   lda     <lo
        ldx     <lo+1
        jsr     pord
        lda     <item
        sta     [ptr]
        ldy     #1
        lda     <item+1
        sta     [ptr],y
        pla
        sta     <ptr+1
        pla
        sta     <ptr
        rts

; le a pasta inteira uma vez e guarda as fichas na VRAM
varre:  CP4     <dircl,<cl
        CP4     <dircl,<parcl
        jsr     abrecl
        stz     <lfn
        stz     <item
        stz     <item+1
        stz     <total
        stz     <total+1
        stz     <ndirs
        stz     <ndirs+1
.sec:   lda     <left
        bne     .ler
        jsr     proxcl                  ; fim da pasta?
        beq     .cont
        lda     #0
        rts
.cont:  jsr     abrecl
.ler:   jsr     proximo
        beq     .r2
        rts
.r2:    stz     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
.ent:   jsr     entrada
        bcc     .mais
        lda     #0
        rts
.mais:  clc
        lda     <ptr
        adc     #32
        sta     <ptr
        bcc     .ent
        inc     <ptr+1
        lda     <ptr+1
        cmp     #high(SECTOR)+2
        bne     .ent
        jmp     .sec

; trata a entrada em [ptr]; C=1 para terminar
entrada:lda     [ptr]
        bne     .a
        sec
        rts
.a:     cmp     #$E5
        beq     .zera
        ldy     #11
        lda     [ptr],y
        cmp     #$0F
        bne     .curto
        jmp     longo
.curto: tax
        lda     [ptr]
        cmp     #'.'                    ; antes do teste de oculto: o macOS oculta "." e ".."
        beq     .pto
        txa
        bit     #$0A                    ; oculto ou rotulo
        bne     .zera
        and     #$10
        sta     <isdir
        bra     .nor
.pto:
        ldy     #1                      ; ".." guarda a pasta de cima
        lda     [ptr],y
        cmp     #'.'
        bne     .zera
        ldy     #26
        lda     [ptr],y
        sta     <parcl
        iny
        lda     [ptr],y
        sta     <parcl+1
        ldy     #20
        lda     [ptr],y
        sta     <parcl+2
        iny
        lda     [ptr],y
        sta     <parcl+3
.zera:  stz     <lfn
        clc
        rts
.nor:   lda     <isdir
        bne     .vale
        ldy     #8
.ext:   lda     [ptr],y
        cmp     s_pce-8,y
        bne     .zera
        iny
        cpy     #11
        bne     .ext
.vale:  lda     <lfn
        beq     .n83
        lda     <nome
        cmp     #'.'                    ; arquivos do macOS
        beq     .zera
        bra     .conta
.n83:   jsr     nome83
.conta: stz     <lfn
        lda     <item+1
        cmp     #high(MAXIT)
        bcc     .cabe
        rts                             ; C=1: lista cheia
.cabe:  lda     <item
        sta     <fi
        lda     <item+1
        sta     <fi+1
        jsr     ficha
        st0     #0
        sta     VDC_DL
        stx     VDC_DH
        st0     #2
        clx
.n:     lda     <nome,x
        sta     VDC_DL
        inx
        lda     <nome,x
        sta     VDC_DH
        inx
        cpx     #28
        bne     .n
        ldy     #26
        lda     [ptr],y
        sta     VDC_DL
        iny
        lda     [ptr],y
        sta     VDC_DH
        ldy     #20
        lda     [ptr],y
        sta     VDC_DL
        iny
        lda     [ptr],y
        sta     VDC_DH
        ldy     #28
        lda     [ptr],y
        sta     VDC_DL
        iny
        lda     [ptr],y
        sta     VDC_DH
        iny
        lda     [ptr],y
        sta     VDC_DL
        iny
        lda     [ptr],y
        sta     VDC_DH
        lda     <isdir
        sta     VDC_DL
        st2     #0
        jsr     encaixa
        inc     <item
        bne     .t
        inc     <item+1
.t:     lda     <item
        sta     <total
        lda     <item+1
        sta     <total+1
        clc
        rts

; pedaco de nome longo: junta ate 28 letras
longo:  lda     [ptr]
        bit     #$40
        beq     .c
        clx
.z:     stz     <nome,x
        inx
        cpx     #29
        bne     .z
.c:     and     #$1F
        beq     .fim
        cmp     #4
        bcs     .fim
        tax
        lda     s_13-1,x
        tax
        cly
.l:     phy
        lda     s_pos,y
        tay
        iny
        lda     [ptr],y
        beq     .asc
        lda     #'?'
        bra     .poe
.asc:   dey
        lda     [ptr],y
.poe:   ply
        cmp     #0
        beq     .fim
        cpx     #28
        bcs     .fim
        cmp     #127
        bcc     .g
        lda     #'?'
.g:     sta     <nome,x
        inx
        iny
        cpy     #13
        bne     .l
.fim:   lda     #1
        sta     <lfn
        clc
        rts

nome83: clx
        cly
.a:     lda     [ptr],y
        cmp     #' '
        beq     .p
        sta     <nome,x
        inx
        iny
        cpy     #8
        bne     .a
.p:     lda     <isdir
        bne     .f
        lda     #'.'
        sta     <nome,x
        inx
        ldy     #8
.b:     lda     [ptr],y
        sta     <nome,x
        inx
        iny
        cpy     #11
        bne     .b
.f:     stz     <nome,x                 ; limpa a sobra do nome anterior
        inx
        cpx     #29
        bne     .f
        rts

; ------------------------------------------------ cartao
spi_ff: lda     #$FF
spi:    sta     R_SPI
.w:     lda     R_STATE
        and     #1
        beq     .w
        lda     R_SPI
        rts

; A=comando, X=CRC, arg=parametro; volta A=resposta
sdcmd:  pha
        phx
        lda     R_SPICFG
        ora     #1
        sta     R_SPICFG
        jsr     spi_ff
        lda     R_SPICFG
        and     #$FE
        sta     R_SPICFG
        jsr     spi_ff
        plx
        pla
        phx
        jsr     spi
        clx
.a:     lda     <arg,x
        jsr     spi
        inx
        cpx     #4
        bne     .a
        pla
        jsr     spi
        ldy     #0
.r:     jsr     spi_ff
        cmp     #$80
        bcc     .ok
        dey
        bne     .r
.ok:    rts

zarg:   stz     <arg
        stz     <arg+1
        stz     <arg+2
        stz     <arg+3
        rts

; A=0 se pronto; senao codigo da etapa que falhou
sdinit: stz     <hc
        lda     #1                      ; partida do cartao sempre no modo lento
        sta     R_SPICFG
        ldx     #24
.clk:   jsr     spi_ff
        dex
        bne     .clk
        jsr     zarg
        lda     #4
        sta     <cnt
.idle:  lda     #$40                    ; CMD0
        ldx     #$95
        jsr     sdcmd
        cmp     #1
        beq     .cmd8
        dec     <cnt
        bne     .idle
        lda     #$01
        rts
.cmd8:  lda     #1
        sta     <arg+2
        lda     #$AA
        sta     <arg+3
        lda     #$48                    ; CMD8
        ldx     #$87
        jsr     sdcmd
        stz     <t1
        cmp     #1
        bne     .v1
        lda     #$40
        sta     <t1
        jsr     skip4
.v1:    stz     <tmp
        lda     #4
        sta     <tmp+1
.acmd:  jsr     zarg
        lda     #$77                    ; CMD55
        ldx     #$FF
        jsr     sdcmd
        lda     <t1
        sta     <arg
        lda     #$69                    ; ACMD41
        ldx     #$FF
        jsr     sdcmd
        cmp     #0
        beq     .rdy
        clx
.dly:   pha
        pla
        dex
        bne     .dly
        dec     <tmp
        bne     .acmd
        dec     <tmp+1
        bne     .acmd
        lda     #$02
        rts
.rdy:   jsr     zarg
        lda     #$7A                    ; CMD58
        ldx     #$FF
        jsr     sdcmd
        cmp     #0
        bne     .sc
        jsr     spi_ff
        and     #$40
        sta     <hc
        jsr     skip3
.sc:    lda     <hc
        bne     .fast
        lda     #2
        sta     <arg+2
        lda     #$50                    ; CMD16: blocos de 512
        ldx     #$FF
        jsr     sdcmd
.fast:  lda     #3                      ; daqui em diante, rapido
        sta     R_SPICFG
        lda     #0
        rts
skip4:  jsr     spi_ff
skip3:  jsr     spi_ff
        jsr     spi_ff
        jmp     spi_ff


; ------------------------------------------------ tela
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

s_ass:  db      "ABRE-JOGO-V0.5  "
s_fat:  db      "FAT32"
s_trbo: db      "TRBO"
s_pce:  db      "PCE"
s_reg:  db      $AD,$00,$10,$29,$40,$F0,$0C,$A9,$90,$53,$04,$4C,$00,$40,$20,$4E,$45,$43,$20
s_13:   db      0,13,26
s_pos:  db      1,3,5,7,9,14,16,18,20,22,24,28,30
s_tit:  db      "TESTE DE ABRIR JOGOS v0.5",0
s_rap:  db      "leitura rapida",0
s_seg:  db      "leitura segura",0
s_aju:  db      "RUN abre  II volta  <> pagina",0
s_abr:  db      "Conferindo...            ",0
s_apa:  db      "Apagando...              ",0
s_gra:  db      "Gravando                 ",0
s_err:  db      "ERRO ",0
s_nada: db      "Nada foi gravado. Reinicie.   ",0
s_desl: db      "Desligue e ligue o console.   ",0
fimprog:
        .if     fimprog > NOMU
        .fail   Programa grande demais
        .endif
