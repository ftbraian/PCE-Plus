; save state: o programa que guarda e volta vai para o comeco do bloco 4 (jogos de ate 512 KB nao o usam)
estgra: CP4     ESTC,<cl
        jsr     abrecl
        stz     <esp
        lda     #64
        sta     <banco
        stz     <banco+1
        jsr     mapbank
        jsr     setor64
        lda     #'E'
        bcc     .e1
        jmp     .e
.e1:
        stz     <ptr
        lda     #$60
        sta     <ptr+1
        lda     #4
        sta     <secn
.l:     jsr     proximo
        beq     .r1
        jmp     .r
.r1:
        jsr     mapbank
        lda     <secn
        cmp     #4
        bne     .n
        lda     <spc
        sta     SECTOR+$20
        lda     <hc
        sta     SECTOR+$24
        ldx     #7
.c2:    lda     ESTA,x
        sta     SECTOR+$25,x
        dex
        bpl     .c2
.n:     jsr     grava
        lda     #'G'
        bcc     .g1
        jmp     .e
.g1:    dec     <secn
        bne     .l
        CP4     ESTL,<cl                ; quinto setor: onde fica cada bloco do SALVO.DAT
        lda     #low(352)
        sta     <num
        lda     #high(352)
        sta     <num+1
        clx
.t:     phx
        jsr     abrecl
        plx
        cly
.t1:    lda     lba,y                   ; lba, 4 bytes
        sta     SECTOR,x
        inx
        iny
        cpy     #4
        bne     .t1
        sec
        lda     <num
        sbc     <spc
        sta     <num
        lda     <num+1
        sbc     #0
        sta     <num+1
        bcc     .tf
        ora     <num
        beq     .tf
        phx
        jsr     proxcl
        plx
        cmp     #0
        beq     .t
        bra     .r
.tf:    jsr     mapbank
        jsr     grava
        lda     #'G'
        bcs     .e
        rts
.r:     lda     #'R'
.e:     jmp     erro

