; ---- save state (teste, so R-Type): prepara o desvio e acha os arquivos. ESTOK = 1 se tudo confere; senao o jogo abre sem ele
estabre:stz     ESTOK
        stz     ESTE
        lda     TROTN
        ora     TROTN+1
        sta     ESTT
        lda     #low(s_arqe)
        ldx     #high(s_arqe)
        jsr     .acha
        bne     .x0
        inc     ESTE                    ; 1
        CP4     <cl,ESTC
        jsr     abrecl
        jsr     proximo
        bne     .x0
        inc     ESTE                    ; 2
        ldx     #15
.m:     lda     SECTOR+$10,x
        cmp     s_mest,x
        bne     .x0
        dex
        bpl     .m
        jsr     codnome
        inc     ESTE                    ; 3: outro jogo
        ldx     #3
.k:     lda     <crc,x
        cmp     SECTOR+$30,x
        bne     .x0
        dex
        bpl     .k
        ldx     #15
.h:     lda     SECTOR+$30,x
        sta     THDR,x
        dex
        bpl     .h
        inc     ESTE                    ; 4
        CP4     <parcl,<cl
        jsr     trpconf
        beq     .arq
.x0:    rts
.acha:  pha
        phx
        CP4     <root,<cl
        lda     #low(s_dirc)
        ldx     #high(s_dirc)
        ldy     #$10
        jsr     acha11
        plx
        ply
        cmp     #0
        bne     .x0
        tya
        cly
        jmp     acha11
.arq:   inc     ESTE                    ; 5
        lda     #low(s_arqv)
        ldx     #high(s_arqv)
        jsr     .acha
        bne     .x0
        lda     <tamc                   ; 352 setores
        ora     <tamc+3
        bne     .x0
        lda     <tamc+1
        cmp     #$C0
        bne     .x0
        lda     <tamc+2
        cmp     #2
        bne     .x0
        inc     ESTE                    ; 6
        lda     <spc                    ; a tabela tem 44 lugares
        cmp     #8
        bcs     .x2
        rts
.x2:
        CP4     <cl,ESTL
        jsr     abrecl
        CP4     <lba,<sl
        jsr     argsl
        CP4     <arg,ESTA
        inc     <sl
        bne     .a1
        inc     <sl+1
        bne     .a1
        inc     <sl+2
        bne     .a1
        inc     <sl+3
.a1:    jsr     argsl
        CP4     <arg,ESTA+4
        inc     ESTE                    ; 7
        lda     #low(352)               ; a corrente de blocos tem de cobrir o arquivo todo
        sta     <num
        lda     #high(352)
        sta     <num+1
.c:     sec
        lda     <num
        sbc     <spc
        sta     <num
        lda     <num+1
        sbc     #0
        sta     <num+1
        bcc     .cf
        ora     <num
        beq     .cf
        jsr     proxcl
        cmp     #0
        beq     .c
.x1:    rts
.cf:    lda     ESTT                    ; com trapacas, a rotina delas vai para depois do desvio
        beq     .so
        clc
        lda     TROTN
        sta     <num
        adc     #low(TROT-1)
        sta     <lo
        lda     TROTN+1
        sta     <num+1
        adc     #high(TROT-1)
        sta     <lo+1
        clc
        lda     <lo
        adc     #15
        sta     <hi
        lda     <lo+1
        adc     #0
        sta     <hi+1
.mv:    lda     [lo]
        sta     [hi]
        lda     <lo
        bne     .mv1
        dec     <lo+1
.mv1:   dec     <lo
        lda     <hi
        bne     .mv2
        dec     <hi+1
.mv2:   dec     <hi
        lda     <num
        bne     .mv3
        dec     <num+1
.mv3:   dec     <num
        lda     <num
        ora     <num+1
        bne     .mv
        bra     .gan
.so:    lda     #$4C                    ; jmp para a interrupcao do jogo
        sta     TROT+15
        lda     THDR+10
        sta     TROT+16
        lda     THDR+11
        sta     TROT+17
        lda     #3
        sta     TROTN
.gan:   ldx     #14
.g1:    lda     ganch,x
        sta     TROT,x
        dex
        bpl     .g1
        clc
        lda     TROTN
        adc     #15
        sta     TROTN
        bcc     .g2
        inc     TROTN+1
.g2:    inc     ESTOK
        rts
ganch:  pha
        tma     #2
        pha
        lda     #$40
        tam     #2
        jsr     $4000
        pla
        tam     #2
        pla
s_arqe: db      "ESTADO  DAT"
s_arqv: db      "SALVO   DAT"
s_mest: db      "PCE-PLUS MOTOR 1"
s_cest: TXT     "Save state ok"
s_sest: TXT     "Sem save state "

