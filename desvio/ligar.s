; Liga ou desliga o desvio que abre o PCE-PLUS do bloco 2 ao ligar o console. Cartucho v1 com o menu original v4. TESTE.
; Travas:
; - nao contem comando de apagar flash e nunca usa $E006=$08. So "grbyte" inicia comando, sempre com $E007=$13 (janela no bloco 1),
;   e so nos bytes do desvio ($098B7E em diante) e no de ativacao ($096B7A);
; - antes confere: este arquivo, o bloco 0 (menu verde) e o bloco 1 fora desses bytes iguais a copia de seguranca (CRC32), e o
;   PCE-PLUS inteiro no bloco 2;
; - ligar: primeiro o desvio, que sozinho nao faz nada; reler; conferir tudo de novo; e so entao o byte de ativacao;
; - desligar: um unico bit, sem apagar nada. O menu verde (I + II) tambem abre este programa.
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
num     = $2048     ; qual byte do desvio

M_AREA  = $13
D_PAG   = $6B7E     ; o desvio, na janela com o banco $4C
A_PAG   = $6B7A     ; a ativacao, na janela com o banco $4B
situ    = $2046     ; bit 0: desvio completo; bit 1: ativado; bit 2: interruptor desligado
b2ok    = $2047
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
assin:  db      "PCE-PLUS DESVI01"      ; 16 bytes que os registradores encobrem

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
        .org    $FFC0
v_som:  dw      0                       ; preenchidos por montar.py
v_crcp: db      0,0,0,0                 ; CRC32 dos bancos 1 a 3 deste arquivo
v_crc0: db      0,0,0,0                 ; da memoria interna, bloco 0 (fabrica)
v_crc1: db      0,0,0,0                 ; bloco 1 (menu em uso, sem o desvio)
v_crc2: db      0,0,0,0                 ; bloco 2 (PCE-PLUS)
        .org    $FFF6
        dw      nada,nada,nada,nada,reset

        .bank   1
        .org    $2200
main:   stz     <gravou
        DIZ     1,2,3,s_tit
        DIZ     2,2,0,s_s1
        lda     #'A'                    ; registradores
        sta     <letra
        jsr     abre
        SENAO0
        DIZ     5,2,0,s_c1
        jsr     tabela
        lda     #'P'                    ; este arquivo
        sta     <letra
        stz     <bl
        jsr     crcini
        lda     #1
        ldx     #4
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
        DIZ     5,26,1,s_ok
        DIZ     6,2,0,s_c2
        lda     #'M'                    ; menus iguais a copia de seguranca, fora do desvio
        sta     <letra
        lda     #9
        jsr     menus
        SENAO0
        DIZ     6,26,1,s_ok
        DIZ     7,2,0,s_c3
        jsr     bloco2
        lda     <b2ok
        bne     .b2r
        DIZ     7,26,1,s_ok
        bra     .b2f
.b2r:   DIZ     7,24,2,s_def
.b2f:   DIZ     8,2,0,s_c4
        lda     #'O'                    ; os bytes do desvio
        sta     <letra
        jsr     olha
        SENAO0
        lda     <situ
        and     #2
        bne     .lig
        DIZ     8,22,3,s_des
        lda     <situ
        and     #4
        bne     .fora
        lda     #'B'                    ; sem o PCE-PLUS inteiro no bloco 2, nao liga
        sta     <letra
        lda     <b2ok
        SENAO0
        jmp     ligar
.lig:   lda     <situ
        and     #4
        bne     .ja
        DIZ     8,25,1,s_li
        jmp     desli
.ja:    DIZ     8,22,3,s_des
.fora:  DIZ     13,2,0,s_nv1             ; ja desligado uma vez
        DIZ     14,2,0,s_nv2
        jmp     fim

; ---------------------------------------------------------------- ligar
ligar:  DIZ     13,2,3,s_i1
        DIZ     14,2,3,s_i2
        lda     #$0E                    ; I
        jsr     segura
        jsr     apaga2
        DIZ     13,2,3,s_gra
        lda     #'G'
        sta     <letra
        cly                             ; o desvio
.d:     lda     cod,y
        sta     <esper
        sty     <num
        jsr     grbyte
        SENAO0
        ldy     <num
        iny
        cpy     #NCOD
        bne     .d
        jsr     olha                    ; tudo de novo, antes de ativar
        SENAO0
        lda     <situ
        cmp     #1
        SENAO0
        lda     #'X'
        sta     <letra
        lda     #14
        jsr     menus
        SENAO0
        lda     #'G'
        sta     <letra
        lda     #$FF                    ; a ativacao
        sta     <num
        lda     #$8B
        sta     <esper
        jsr     grbyte
        SENAO0
        jsr     olha
        SENAO0
        lda     <situ
        cmp     #3
        SENAO0
        jsr     apaga2
        DIZ     8,22,1,s_li2
        DIZ     13,2,1,s_ok1
        DIZ     15,2,0,s_ok2
        DIZ     17,2,0,s_ok3
        DIZ     18,2,0,s_ok4
        DIZ     19,2,0,s_ok5
        jmp     fim

; ---------------------------------------------------------------- desligar: um bit do interruptor
desli:  DIZ     13,2,3,s_d1
        DIZ     14,2,3,s_d2
        lda     #$0D                    ; II
        jsr     segura
        jsr     apaga2
        lda     #'G'
        sta     <letra
        stz     <num
        lda     #$4C
        sta     <esper
        jsr     grbyte
        SENAO0
        jsr     olha
        SENAO0
        lda     <situ
        and     #4
        eor     #4
        SENAO0
        DIZ     8,22,3,s_des
        DIZ     13,2,1,s_f1
        DIZ     15,2,0,s_f2
        DIZ     16,2,0,s_f3
fim:    DIZ     24,2,3,s_foto
        jsr     tranca
.stop:  bra     .stop

apaga2: DIZ     13,2,0,s_limp
        DIZ     14,2,0,s_limp
        rts

; parado, com a letra e os dados do erro
erro:   lda     R_STATE
        sta     <st
        DIZ     17,2,2,s_err
        lda     <letra
        jsr     putc
        lda     <letra
        cmp     #'G'
        beq     .g
        cmp     #'O'
        beq     .det
        bra     .msg
.g:     lda     #M_AREA                 ; tira a flash de um comando pela metade
        sta     R_MAP
        lda     #$4B
        tam     #3
        lda     #$F0
        sta     $6000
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
        DIZ     20,2,0,s_c2
        lda     #21
        jsr     menus
        bne     .xx
        DIZ     20,26,1,s_ok
        DIZ     22,2,1,s_int
        bra     .m2
.xx:    DIZ     22,2,2,s_mud
.m2:    DIZ     24,2,3,s_foto
        jsr     tranca
.stop:  bra     .stop

; ---------------------------------------------------------------- gravar
; poe [src] no byte <num: 0 a NCOD-1 = desvio; $FF = ativacao. So existem esses
lugarb: lda     #M_AREA
        sta     R_MAP
        lda     <num
        cmp     #$FF
        beq     .a
        cmp     #NCOD
        bcs     .nao
        adc     #low(D_PAG)
        sta     <src
        lda     #high(D_PAG)
        sta     <src+1
        lda     #$4C
        tam     #3
        rts
.a:     lda     #low(A_PAG)
        sta     <src
        lda     #high(A_PAG)
        sta     <src+1
        lda     #$4B
        tam     #3
        rts
.nao:   bra     .nao                    ; nunca acontece: para tudo

; unico lugar que inicia comando de flash, e so o de gravar um byte: <esper em <num. Z=1 se ficou certo
grbyte: lda     #3
        sta     <tent
.de:    jsr     lugarb
        lda     [src]
        cmp     <esper
        beq     .ok
        and     <esper                  ; so da para trocar 1 por 0
        cmp     <esper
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
        lda     <esper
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
.mal:   jsr     anota
        lda     #1
        rts
.ok:    lda     #0
        rts

; guarda onde e o que falhou, para a tela
anota:  lda     [src]
        sta     <lido
        lda     <src
        sta     <lugar
        lda     <src+1
        and     #$1F
        sta     <lugar+1
        tma     #3                      ; banco $4B: $096000; banco $4C: $098000
        cmp     #$4B
        bne     .c
        lda     <lugar+1
        ora     #$60
        bra     .p
.c:     lda     <lugar+1
        ora     #$80
.p:     sta     <lugar+1
        lda     #$09
        sta     <lugar+2
        rts

; le os bytes do desvio e da ativacao e diz em <situ como estao. Z=0: ha outra coisa la
olha:   stz     <num
        lda     #1
        sta     <situ
.b:     jsr     lugarb
        ldy     <num
        lda     cod,y
        sta     <esper
        lda     [src]
        cmp     <esper
        beq     .nx
        cpy     #0                      ; o interruptor pode estar desligado
        bne     .par
        cmp     #$4C
        bne     .par
        lda     #4
        tsb     <situ
        bra     .nx
.par:   and     <esper                  ; vazio ou pela metade
        cmp     <esper
        bne     .mal
        lda     #1
        trb     <situ
.nx:    inc     <num
        lda     <num
        cmp     #NCOD
        bne     .b
        lda     #$FF
        sta     <num
        jsr     lugarb
        lda     #$AB
        sta     <esper
        lda     [src]
        cmp     #$AB
        beq     .ok
        cmp     #$8B
        bne     .mal
        lda     #2
        tsb     <situ
        lda     <situ                   ; ativado com o desvio incompleto: nunca devia acontecer
        and     #1
        beq     .mal
.ok:    lda     #0
        rts
.mal:   jsr     anota
        lda     #1
        rts

; PCE-PLUS inteiro no bloco 2? <b2ok = 0 se sim
bloco2: lda     #$23
        sta     R_MAP
        lda     #2
        sta     <bl
        jsr     crcini
        lda     #$40
        ldx     #$80
        jsr     crcbn
        ldy     #12
        jsr     crcok
        beq     .ok
        lda     #1
        bra     .p
.ok:    lda     #0
.p:     sta     <b2ok
        lda     #M_AREA
        sta     R_MAP
        rts

; confere os blocos 0 e 1 com a copia de seguranca; A = linha do andamento. Z=1: iguais
menus:  sta     <tmp+2
        stz     <tmp+1                  ; andamento
        stz     <bl
.bl:    lda     <bl
        asl     a
        asl     a
        asl     a
        asl     a
        ora     #3
        sta     R_MAP
        jsr     crcini
        lda     #$40
.k:     pha
        tax
        clc
        adc     #8
        sax
        pha
        phx
        lda     <tmp+2
        phx
        lda     <tmp+1
        clc
        adc     #2
        tax
        lda     <tmp+2
        jsr     setpos
        plx
        lda     #1
        sta     <cor
        lda     #'.'
        jsr     putc
        inc     <tmp+1
        plx
        pla
        jsr     crcbn
        pla
        clc
        adc     #8
        cmp     #$80
        bne     .k
        lda     <bl
        inc     a
        asl     a
        asl     a
        tay
        jsr     crcok
        bne     .x
        inc     <bl
        lda     <bl
        cmp     #2
        bne     .bl
        lda     #M_AREA
        sta     R_MAP
        lda     #0
        rts
.x:     lda     #M_AREA
        sta     R_MAP
        lda     #1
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
        bne     .vai
        lda     <bl
        cmp     #1
        bne     .vai
        tma     #3
        cmp     #$4B
        beq     .troca
        cmp     #$4C
        bne     .vai
.troca: pha
        lda     #low(SECTOR)
        sta     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
        cly
.t1:    lda     [src],y
        sta     SECTOR,y
        iny
        bne     .t1
        pla
        cmp     #$4B
        bne     .t2
        lda     #$AB
        sta     SECTOR+low(A_PAG)
        bra     .vai
.t2:    lda     #$FF
        ldx     #NCOD-1
.t3:    sta     SECTOR+low(D_PAG),x
        dex
        bpl     .t3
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
        bne     .bk
        rts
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

; volta quando o botao A ficar 3 segundos apertado sozinho
segura: sta     <quer
.zero:  stz     <seg
.q:     lda     VDC_AR                  ; espera o proximo quadro
        and     #$20
        beq     .q
        jsr     botao
        bne     .zero
        inc     <seg
        lda     <seg
        cmp     #180
        bne     .q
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

s_ass:  db      "PCE-PLUS DESVI01"
s_tit:  db      "PCE-PLUS: ABRIR AO LIGAR",0
s_s1:   db      "Liga ou desliga o desvio.",0
s_c1:   db      "Este arquivo",0
s_c2:   db      "Menu original",0
s_c3:   db      "PCE-PLUS no cartucho",0
s_c4:   db      "Abrir ao ligar",0
s_ok:   db      "CERTO",0
s_def:  db      "DEFEITO",0
s_des:  db      "DESLIGADO",0
s_li:   db      "LIGADO",0
s_li2:  db      "   LIGADO",0
s_i1:   db      "Para LIGAR, segure o",0
s_i2:   db      "botao I por 3 segundos.",0
s_d1:   db      "Para DESLIGAR, segure o",0
s_d2:   db      "botao II por 3 segundos.",0
s_limp: db      "                            ",0
s_gra:  db      "Gravando. Nao desligue.",0
s_ok1:  db      "PRONTO. Desvio ligado.",0
s_ok2:  db      "Ao ligar o console:",0
s_ok3:  db      "nada:   PCE-PLUS",0
s_ok4:  db      "II:     menu original",0
s_ok5:  db      "I + II: menu verde",0
s_f1:   db      "PRONTO. Desvio desligado.",0
s_f2:   db      "O menu original volta a",0
s_f3:   db      "aparecer primeiro.",0
s_nv1:  db      "Ja foi desligado uma vez.",0
s_nv2:  db      "Este programa nao religa.",0
s_foto: db      "Tire uma foto desta tela.",0
s_err:  db      "PAROU: erro ",0
s_lug:  db      "Dados: ",0
s_nada: db      "Nada foi gravado.",0
s_int:  db      "Fora do desvio, tudo igual.",0
s_mud:  db      "Menu original DIFERENTE!",0
cod:    .incbin "desvio.bin"
fimprog:
        .if     fimprog > SECTOR
        .fail   Programa grande demais
        .endif
