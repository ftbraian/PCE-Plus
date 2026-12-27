; Programa de teste do cartucho v1: SO LEITURA.
; Nao contem comando de gravar no cartao (CMD24/25) nem de apagar/gravar flash.
; Tudo que mexe no mapa de memoria roda da RAM do console.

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
crc     = $2014     ; 4
blk     = $2018
bnk     = $2019
bestn   = $201B
cnt     = $201C
t0      = $201D
t1      = $201E
row     = $201F
arg     = $2020     ; 4, MSB primeiro
lba     = $2024     ; 4, LSB primeiro
tmp     = $2028     ; 4
hc      = $202C
spc     = $202D
nfat    = $202E
part    = $2030     ; 4
okreg   = $2034
names   = $2035
secs    = $2036
blank   = $2037
regs    = $2040     ; 16
match   = $2050     ; 8 contagens

SECTOR  = $3A00
TAB0    = $3C00
TAB1    = $3D00
TAB2    = $3E00
TAB3    = $3F00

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

        .code
        .bank   0
        .org    $E000
assin:  db      "SO-LEITURA-V0.1 "      ; 16 bytes que os registradores encobrem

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
        tii     $4200,$2200,$1800       ; programa (banco 1) para a RAM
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
        db      5,$80,$00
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
main:
        DIZ     1,2,3,s_tit
        DIZ     2,2,0,s_sub
        jsr     mktab
        jsr     t_regs
        lda     <okreg
        beq     .fim
        jsr     t_menu
        jsr     t_card
        jsr     relock
.fim:   DIZ     26,2,3,s_fim
.stop:  bra     .stop

; ---------------------------------------------------------------- registradores
t_regs: DIZ     4,1,3,s_reg
        lda     #$A5
        sta     R_KEY1
        lda     #$56
        sta     R_KEY2
        stz     R_CFG
        lda     #3                      ; cartao solto, lento
        sta     R_SPICFG
        lda     #$13
        sta     R_MAP
        ldx     R_MAP
        stx     <t0
        lda     #$03
        sta     R_MAP
        ldx     R_MAP
        stx     <t1
        clx
.cp:    lda     $E000,x
        sta     <regs,x
        inx
        cpx     #16
        bne     .cp
        stz     <okreg                  ; liberou se algo encobre a assinatura
        ldx     #4
.cmp:   lda     <regs,x
        cmp     s_ass,x
        beq     .same
        inc     <okreg
.same:  inx
        cpx     #8
        bne     .cmp
        lda     #5
        ldx     #1
        jsr     setpos
        stz     <cor
        clx
.sh:    lda     <regs,x
        phx
        jsr     hex
        plx
        inx
        cpx     #12
        bne     .sh
        lda     #' '
        jsr     putc
        lda     <t0
        jsr     hex
        lda     <t1
        jsr     hex
        lda     <okreg
        beq     .bad
        DIZ     4,20,1,s_ok
        rts
.bad:   DIZ     4,20,2,s_nao
        rts

; volta ao estado em que o menu original deixa um jogo
relock: lda     #3
        sta     R_SPICFG
        lda     #$43
        sta     R_MAP
        lda     #3
        sta     R_CFG
        stz     R_KEY1
        rts

; ---------------------------------------------------------------- menu interno
t_menu: DIZ     7,1,3,s_menu
        stz     <bestn
        stz     <blk
.blk:   lda     <blk
        asl     a
        asl     a
        asl     a
        asl     a
        ora     #3
        sta     R_MAP
        stz     <cor
        clc
        lda     <blk
        adc     #8
        ldx     #1
        jsr     setpos
        lda     <blk
        ora     #'0'
        jsr     putc
        lda     #' '
        jsr     putc
        stz     <cnt
        stz     <bnk
.bnk:   jsr     crcbank
        lda     <bnk
        asl     a
        asl     a
        tax
        lda     crcs,x
        cmp     <crc
        bne     .dif
        lda     crcs+1,x
        cmp     <crc+1
        bne     .dif
        lda     crcs+2,x
        cmp     <crc+2
        bne     .dif
        lda     crcs+3,x
        cmp     <crc+3
        bne     .dif
        inc     <cnt
        lda     #'='
        bra     .show
.dif:   lda     <blank
        bne     .x
        lda     #'-'
        bra     .show
.x:     lda     #'x'
.show:  jsr     putc
        inc     <bnk
        lda     <bnk
        cmp     #16
        bne     .bnk
        lda     #' '
        jsr     putc
        lda     <cnt
        jsr     hex
        lda     <cnt
        cmp     <bestn
        bcc     .nb
        beq     .nb
        sta     <bestn
.nb:    inc     <blk
        lda     <blk
        cmp     #8
        beq     .bend
        jmp     .blk
.bend:
        lda     <bestn
        cmp     #16
        bne     .notall
        DIZ     7,20,1,s_igual
        bra     .out
.notall:DIZ     7,20,2,s_dif
        ; mostra o CRC dos primeiros 3 bancos diferentes do bloco 1 (menu em uso)
        lda     #1
        asl     a
        asl     a
        asl     a
        asl     a
        ora     #3
        sta     R_MAP
        stz     <cor
        stz     <bnk
        stz     <cnt
        lda     #16
        ldx     #1
        jsr     setpos
.l:     jsr     crcbank
        lda     <bnk
        asl     a
        asl     a
        tax
        lda     crcs,x
        cmp     <crc
        beq     .next
        lda     <bnk
        jsr     nib
        lda     #':'
        jsr     putc
        lda     <crc+3
        jsr     hex
        lda     <crc+2
        jsr     hex
        lda     <crc+1
        jsr     hex
        lda     <crc
        jsr     hex
        inc     <cnt
        lda     <cnt
        cmp     #3
        beq     .out
.next:  inc     <bnk
        lda     <bnk
        cmp     #16
        bne     .l
.out:   lda     #3
        sta     R_MAP
        rts

; CRC32 dos 8 KB do banco $40+bnk; blank=0 se tudo $FF
crcbank:lda     <bnk
        ora     #$40
        tam     #3
        stz     <blank
        lda     #$FF
        sta     <crc
        sta     <crc+1
        sta     <crc+2
        sta     <crc+3
        stz     <ptr
        lda     #$60
        sta     <ptr+1
        cly
.b:     lda     [ptr],y
        cmp     #$FF
        beq     .ff
        sta     <blank
        cmp     #0
        bne     .ff
        inc     <blank
.ff:    eor     <crc
        tax
        lda     TAB0,x
        eor     <crc+1
        sta     <crc
        lda     TAB1,x
        eor     <crc+2
        sta     <crc+1
        lda     TAB2,x
        eor     <crc+3
        sta     <crc+2
        lda     TAB3,x
        sta     <crc+3
        iny
        bne     .b
        inc     <ptr+1
        bpl     .b
        ldx     #3
.inv:   lda     <crc,x
        eor     #$FF
        sta     <crc,x
        dex
        bpl     .inv
        rts

mktab:  clx
.n:     stx     <crc
        stz     <crc+1
        stz     <crc+2
        stz     <crc+3
        ldy     #8
.bit:   lsr     <crc+3
        ror     <crc+2
        ror     <crc+1
        ror     <crc
        bcc     .no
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
.no:    dey
        bne     .bit
        lda     <crc
        sta     TAB0,x
        lda     <crc+1
        sta     TAB1,x
        lda     <crc+2
        sta     TAB2,x
        lda     <crc+3
        sta     TAB3,x
        inx
        bne     .n
        rts

; ---------------------------------------------------------------- cartao
t_card: DIZ     18,1,3,s_card
        jsr     sdinit
        cmp     #0
        beq     .ini
.err:   pha
        DIZ     18,20,2,s_erro
        pla
        jmp     hex
.ini:   stz     <lba
        stz     <lba+1
        stz     <lba+2
        stz     <lba+3
        jsr     rdsec
        cmp     #0
        bne     .err
        lda     #$E1
        ldx     SECTOR+$1FE
        cpx     #$55
        bne     .err
        ldx     SECTOR+$1FF
        cpx     #$AA
        bne     .err
        ; particao
        clx
.p:     lda     SECTOR+$1C6,x
        sta     <lba,x
        sta     <part,x
        inx
        cpx     #4
        bne     .p
        jsr     isfat
        bne     .mbr
        stz     <part                   ; sem tabela de particoes
        stz     <part+1
        stz     <part+2
        stz     <part+3
        bra     .fat
.mbr:   jsr     rdsec
        cmp     #0
        bne     .err
        jsr     isfat
        beq     .fat
        lda     #$E2
        jmp     .err
.fat:   ; raiz = part + reservados + nfat*tam + (cluster-2)*spc
        lda     SECTOR+13
        sta     <spc
        lda     SECTOR+16
        sta     <nfat
        clx
.c1:    lda     <part,x
        sta     <lba,x
        lda     SECTOR+36,x
        sta     <tmp,x
        inx
        cpx     #4
        bne     .c1
.mul:   jsr     addtmp
        dec     <nfat
        bne     .mul
        lda     SECTOR+14
        sta     <tmp
        lda     SECTOR+15
        sta     <tmp+1
        stz     <tmp+2
        stz     <tmp+3
        jsr     addtmp
        sec
        lda     SECTOR+44
        sbc     #2
        sta     <tmp
        lda     SECTOR+45
        sbc     #0
        sta     <tmp+1
        lda     SECTOR+46
        sbc     #0
        sta     <tmp+2
        lda     SECTOR+47
        sbc     #0
        sta     <tmp+3
.sh:    lsr     <spc
        beq     .shd
        asl     <tmp
        rol     <tmp+1
        rol     <tmp+2
        rol     <tmp+3
        bra     .sh
.shd:   jsr     addtmp
        lda     #19
        sta     <row
        stz     <names
        lda     #4
        sta     <secs
        stz     <cor
.sec:   jsr     rdsec
        cmp     #0
        beq     .rdok
        jmp     .err
.rdok:  lda     #low(SECTOR)
        sta     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
.ent:   lda     [ptr]
        beq     .done
        cmp     #$E5
        beq     .skip
        ldy     #11
        lda     [ptr],y
        cmp     #$0F
        beq     .skip
        jsr     shname
        inc     <names
        lda     <names
        cmp     #12
        beq     .done
.skip:  clc
        lda     <ptr
        adc     #32
        sta     <ptr
        bcc     .ent
        inc     <ptr+1
        lda     <ptr+1
        cmp     #high(SECTOR)+2
        bne     .ent
        inc     <lba
        bne     .ns
        inc     <lba+1
        bne     .ns
        inc     <lba+2
        bne     .ns
        inc     <lba+3
.ns:    dec     <secs
        bne     .sec
.done:  DIZ     18,20,1,s_ok
        rts

shname: lda     <names                  ; duas colunas
        lsr     a
        clc
        adc     #19
        ldx     #1
        bcc     .c
.c:     pha
        lda     <names
        and     #1
        beq     .e
        ldx     #16
.e:     pla
        jsr     setpos
        cly
.n:     lda     [ptr],y
        jsr     putc
        iny
        cpy     #11
        bne     .n
        rts

isfat:  clx                             ; Z=1 se o setor traz "FAT32"
.l:     lda     SECTOR+82,x
        cmp     s_fat,x
        bne     .x
        inx
        cpx     #5
        bne     .l
.x:     rts

addtmp: clc
        clx
        ldy     #4
.l:     lda     <lba,x
        adc     <tmp,x
        sta     <lba,x
        inx
        dey
        bne     .l
        rts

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
        lda     #3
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
.fast:  lda     #1
        sta     R_SPICFG
        cla
        rts
skip4:  jsr     spi_ff
skip3:  jsr     spi_ff
        jsr     spi_ff
        jmp     spi_ff

; le o setor lba em SECTOR; A=0 se deu certo
rdsec:  lda     <hc
        beq     .byte
        lda     <lba
        sta     <arg+3
        lda     <lba+1
        sta     <arg+2
        lda     <lba+2
        sta     <arg+1
        lda     <lba+3
        sta     <arg
        bra     .go
.byte:  stz     <arg+3
        lda     <lba
        asl     a
        sta     <arg+2
        lda     <lba+1
        rol     a
        sta     <arg+1
        lda     <lba+2
        rol     a
        sta     <arg
.go:    lda     #$51                    ; CMD17
        ldx     #$FF
        jsr     sdcmd
        cmp     #0
        beq     .tok
        lda     #$03
        rts
.tok:   clx
        cly
.w:     jsr     spi_ff
        cmp     #$FE
        beq     .data
        dex
        bne     .w
        dey
        bne     .w
        lda     #$04
        rts
.data:  clx
.d1:    jsr     spi_ff
        sta     SECTOR,x
        inx
        bne     .d1
.d2:    jsr     spi_ff
        sta     SECTOR+$100,x
        inx
        bne     .d2
        jsr     spi_ff
        jsr     spi_ff
        lda     R_SPICFG
        ora     #1
        sta     R_SPICFG
        jsr     spi_ff
        cla
        rts

; ---------------------------------------------------------------- tela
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

s_ass:  db      "SO-LEITURA-V0.1 "
s_fat:  db      "FAT32"
s_tit:  db      "TESTE DO CARTUCHO v0.1",0
s_sub:  db      "Este teste nao grava nada.",0
s_reg:  db      "1 Acesso",0
s_menu: db      "2 Menu interno",0
s_card: db      "3 Cartao",0
s_ok:   db      "OK",0
s_nao:  db      "NEGADO",0
s_igual:db      "IGUAL",0
s_dif:  db      "DIFERENTE",0
s_erro: db      "ERRO ",0
s_fim:  db      "FIM. Tire uma foto da tela.",0
crcs:   .incbin "crcs.bin"
fimprog:
        .if     fimprog > SECTOR
        .fail   Programa grande demais
        .endif
