; PCE-PLUS v1: menu para o Turbo EverDrive v1, aberto como jogo pelo menu original.
; GRAVA NA FLASH so na area de jogos: blocos 3 e 4; nos jogos de 2,5 MB, blocos 3 a 7, como o menu original.
; Travas: (1) o mapa so recebe blocos 3 e 4 (5 a 7 so nos jogos de 2,5 MB), conferido a cada comando;
; (2) antes de apagar, confere que o bloco 3 e este programa, que o menu esta no bloco 1 e em nenhum bloco a apagar;
; (3) nunca usa $E006=$08; (4) cada setor gravado e relido e comparado.
; No cartao, so grava dentro do PCEPLUS/DADOS.DAT (CMD24, em gravsec), depois de reler o lugar e conferir a marca; o resto so le.
; Bancos: 0 partida, codigo que vai para a RAM (cartao, flash, jogo) e letras; 1 tela e lista, em $8000; 2 e 3 graficos, em $A000.
; O menu original so le certo o primeiro pedaco de um arquivo partido no cartao. Por isso o banco 0 se basta:
; confere os outros (sano) e, se vierem errados, regrava este programa seguindo a FAT (arruma).
; Depois que comeca a apagar, so roda codigo da RAM.
; CASA (montar.py) = bloco onde este programa mora: 3, a area de jogos (aberto como jogo), ou 2, a area livre da memoria interna.
; Na casa 2 ele nunca se apaga: ao sair de um jogo, basta voltar ao bloco 2. As travas de gravacao sao as mesmas (so blocos 3 em diante).
; No mapa, a metade baixa e o bloco que roda (sempre a casa) e a alta, o bloco visto na janela.
M_CASA  = CASA*16+CASA
M_1     = $10+CASA
M_3     = $30+CASA
M_4     = $40+CASA
M_5     = $50+CASA
M_6     = $60+CASA
M_7     = $70+CASA
        .if     CASA = 2
M_PRI   = M_3
COPB    = 1                     ; bancos guardados para a volta do jogo: so o da rotina
        .else
M_PRI   = M_4
COPB    = 6
        .endif

VDC_AR  = $0000
VDC_DL  = $0002
VDC_DH  = $0003
R_SPI   = $E000
R_STATE = $E004
R_KEY1  = $E005
R_CFG   = $E006
R_MAP   = $E007
R_SPICFG= $E008                 ; bit 0 cartao solto, bit 1 rapido, bit 2 leitura automatica
R_KEY2  = $E00A

ptr     = $2010
cnt     = $2013
t0      = $2014
t1      = $2015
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
esp     = $205D     ; jogo de 384 KB
hdr     = $205E
curmap  = $2060
win     = $2061
apagou  = $2062
secn    = $2063
ep      = $2064     ; 2
isdir   = $2067
codigo  = $2068
val     = $2069
nbank   = $206A     ; 2 bancos de 8 KB do jogo
banco   = $206C     ; 2
gr      = $206E     ; 1 = jogo de 2,5 MB (blocos 3 a 7)
conj    = $2070     ; 2 letras + paleta
tema    = $2072
li      = $2073     ; linha da lista
lsel    = $2074
col     = $2075
np      = $2076     ; paginas da pasta
miolo   = $2077     ; desenho atual do cartucho
num     = $2078     ; 2
feito   = $207A     ; 2 andamento
tudo    = $207C     ; 2
prod    = $207E     ; 2
resto   = $2080     ; 2
fator   = $2082
zeros   = $2083
total   = $2090     ; 2 itens da pasta
item    = $2092     ; 2
modo    = $2094     ; 0 = leitura em bloco, 1 = byte a byte
fi      = $2095     ; 2 ficha a acessar
ndirs   = $2097     ; 2 quantas pastas
lo      = $2099     ; 2 busca da posicao
hi      = $209B     ; 2
mid     = $209D     ; 2
fundo   = $209F     ; quantas pastas abaixo da raiz
selv    = $20A0     ; linha a marcar depois de listar
p_pag   = $20A1     ; 12 pagina e linha de cada pasta de cima
p_sel   = $20AD     ; 12
capa1   = $20C0     ; 4 primeiro cluster do CAPAS.DAT
capok   = $20C4     ; 1 = ha arquivo de capas
est     = $20C5     ; 0 parado; conta os quadros e depois os passos da carga
velha   = $20C6     ; ja mudou de jogo com a capa anterior na tela
capn    = $20C7     ; setores antes da primeira capa
capt    = $20C8     ; 2 quantas capas
capset  = $20CA     ; 2 primeiro setor da capa
buf     = $20CC     ; qual das duas areas da VRAM esta livre
crc     = $20CD     ; 4
isec    = $20D1
tamc    = $20D2     ; 4 tamanho do ultimo arquivo achado
dad1    = $2084     ; 4 primeiro cluster do DADOS.DAT
dadok   = $2088
segb    = $2089     ; qual botao esta sendo segurado
nfav    = $208A
avt     = $208B     ; quadros que o recado ainda fica no titulo
regp    = $208C     ; 1 = REG ja traz o jogo, com a pasta
mudou   = $208D
achou   = $208E
ent     = $208F     ; posicao: 0 a 127 favoritos, 128 a 143 recentes, 144 ajustes
k0      = $20B9     ; 6 chave do jogo
log     = $20BF     ; parte do DADOS.DAT
rec     = $20E9
fimk    = $20EA
qual    = $20EB
opc     = $20EC
lsv     = $20ED     ; parte que esta em SECTOR
sfun    = $20EE
tema0   = $20EF
ling    = $20FA     ; idioma na tela: 0 portugues, 1 ingles
lingw   = $20FB     ; idioma guardado no DADOS.DAT: 0 = nunca escolhido (vale o de "padrao"), 1 portugues, 2 ingles
ling0   = $20FC
tp      = $20FD     ; 2
somn    = $20FF     ; proximo passo do som em tsom; 0 = calado
achcl   = $20F4     ; 4
mxl     = $20F8     ; 2
bmod    = $20D6     ; 1 = busca (teclado ou resultado), 2 = favoritos, 3 = recentes
varr    = $20D7     ; 1 = busca no cartao inteiro, 2 = procura o jogo de REG, 3 = idem, so numa pasta
bn      = $20D8     ; letras escritas
blin    = $20D9     ; tecla: linha 0 a 4, coluna 0 a 8
bcol    = $20DA
npas    = $20DB     ; pastas achadas (fichas 511, 510...) e a que esta sendo lida
ipas    = $20DC
seg     = $20DD     ; ha quantos quadros SELECT esta apertado
repm    = $20DE     ; botoes que repetem
cheio   = $20DF     ; 1 = nao coube tudo
bw      = $20E0
bi      = $20E1
b_fun   = $20E2     ; onde estava antes da busca
b_pag   = $20E3
b_sel   = $20E4
parsv   = $20E5     ; 4 copia de parcl enquanto confere um jogo
marca   = $20F0     ; 4 ja tentou se arrumar (nao se perde ao reiniciar)

ESPCAP  = 7                     ; quadros parado antes de buscar a capa (segurando, a lista anda a cada 4)

LIN     = 10                    ; linhas da lista
LARG    = 18                    ; letras por linha
MAXIT   = 512                   ; fichas de 32 palavras na VRAM, a partir de $4000
NIVEIS  = 12
P_TIT   = $3500                 ; 12 titulos de 18 letras
ORD     = $3600                 ; ordem da lista: 512 numeros de ficha (2 bytes)
NOME    = $3A00                 ; 64
NOMU    = $3A40                 ; 64
LB      = $3A80                 ; 32 linha em preparo
TITULO  = $3AA0                 ; 18
TELAB   = $3AC0                 ; 64 tabela da camada movel
FK0     = $3000                 ; chaves de favoritos e recentes: 6 colunas de 144
FK1     = $3090
FK2     = $3120
FK3     = $31B0
FK4     = $3240
FK5     = $32D0                 ; 0 = vago
COP     = $3360                 ; 37 copia em uso de cada parte
SQL     = $3388
SQH     = $33B0
RQL     = $33D8                 ; 16 vez de cada recente
RQH     = $33E8
REG     = $33F8                 ; 124 ficha em preparo
BTXT    = $3B00                 ; 17 texto da busca
NORM    = $3B20                 ; 64 nome so com letras e numeros
TIT2    = $3B60                 ; 18 titulo de antes da busca
MAXB    = 16
SEGURA  = 36                    ; quadros com SELECT apertado para abrir a busca
BASE    = $3B80                 ; 17 texto com que o cartao foi lido
CTXT    = $3B91                 ; 17 texto que casa compara
BVAL    = $3BA2                 ; 1 = as fichas guardam o resultado de BASE
PEDE    = $3BA3                 ; RUN apertado: mostrar a lista assim que der
FEST    = $3BA4                 ; situacao do teclado
FIDX    = $3BA5                 ; 2 proxima ficha a conferir
FN      = $3BA7                 ; 2 quantas combinam
FPRI    = $3BA9                 ; 6 as tres primeiras
VTOT    = $3BAF                 ; 2 total que esta na tela
TCOD    = $3BB1                 ; por que a leitura parou
FBAT    = $3BB2
TCHV    = $3474                 ; 12 trapacas marcadas: jogo (4), versao (2) e
TBIT    = $347A                 ;    6 bytes de bits
TOLD    = $3480                 ; 12 como estava ao abrir a tela
TRP1    = $348C                 ; 4 primeiro cluster do TRAPACAS.DAT
TRPOK   = $3490
TRPNI   = $3491                 ; setores da lista
TSEC    = $3492                 ; 2 primeiro setor do jogo
TN      = $3494                 ; quantas trapacas
TPAG    = $3495
TLIN    = $3496
TNP     = $3497                 ; quantas nesta pagina
TROTN   = $3498                 ; 2 tamanho da rotina; 0 = sem trapacas
THDR    = $349A                 ; 16 cabecalho do jogo
TUSO    = $34AA                 ; valores marcados
TAUX    = $34AB
TPV     = $34AC
TIDX    = $34AD
TPI     = $34AE
TPRI    = $34AF
TVAL    = $34B0
TCNT    = $34B1
TEND    = $34B2                 ; 2
TMOD    = $34B4
FOTO    = $34B5                 ; 10 como capa1 a capt, para o FOTOS.DAT
FIC1    = $34BF                 ; 6 como TRP1 a TRPNI, para o FICHAS.DAT
FSWP    = $34C5                 ; 1 = as fotos estao no lugar das capas
FCOB    = $34C6                 ; 1 = a capa deste jogo ja estava na tela
FSEL    = $34C7                 ; opcao: 0 jogar, 1 trapacas, 2 favorito
FTEM    = $34C8                 ; 1 = o jogo tem trapacas
FARQ    = $34C9                 ; 2 nome do arquivo de capas ou fotos
EST1    = $34CB                 ; 6 como TRP1 a TRPNI, para o ESTADOS.DAT
SALC    = $34D1                 ; 4 primeiro bloco do SALVOS.DAT
SALN    = $34D5                 ; 2 quantas vagas ele tem
ESTOK   = $34D7                 ; 1 = este jogo abre com save state
ESTT    = $34D8                 ; ha trapacas
ESTL    = $34D9                 ; 4 primeiro bloco da vaga do jogo
ESTA    = $34DD                 ; 8 parametros prontos: ler a marca, gravar o rascunho
ESTP    = $34E5                 ; 9 onde a rotina comeca no ESTADOS.DAT: bloco, setor, quantos faltam no bloco
ESTS    = $34EE                 ; 0 nao tem, 1 vazio, 2 guardado
ESTZ    = $34EF                 ; 2 espaco livre no jogo para o desvio e as trapacas
SAL2    = $34F1                 ; 6 como SALC e SALN, para o SALVOS2.DAT (vagas 384 em diante)
GCL     = $34FB                 ; 4 primeiro bloco do jogo procurado em estacha
ESTD    = $34F7                 ; 4 codigo do dono da vaga: o mesmo jogo com outro nome usa a mesma
VOLT    = $3BB4                 ; 4 letras de s_fat: viemos do menu dentro do jogo (nao se perde ao reiniciar)
TENO    = $3BB8                 ; 2 quantos setores adiante ficam as trapacas em ingles; 0 = nao ha
SOMC    = $3BBA                 ; quanto falta do passo atual
SOMT    = $3BBB                 ; o temporizador andou desde o ultimo quadro?
SOMD    = $3BBC                 ; 1 = sons desligados (DADOS.DAT, ajustes, byte 14)
SOMD0   = $3BBD
TROT    = $3000                 ; rotina pronta, por cima dos favoritos: so quando o jogo ja vai abrir
PEC     = $3300                 ; 38 desvio do save state: 18 a primeira peca, 7 a segunda, tamanho da primeira; trechos de trpset (6 cada): segunda, primeira
SECTOR  = $3C00
FSEC    = $3E00

; letras: A normal, +$70 metade de cima, +$E0 metade de baixo; +$150 com fundo do painel
C_N     = $2100                 ; lista
C_S     = $3100                 ; lista, linha escolhida
C_F     = $4100                 ; texto fraco
C_P     = $5250                 ; painel
C_PF    = $6250                 ; painel, fraco
VAZIO   = $0040                 ; bloco vazio
V_MOVEL = $3C00
V_TAB   = $3E00

DIZ     .macro                  ; linha, coluna, conjunto, texto
        lda     #low(\3)
        sta     <conj
        lda     #high(\3)
        sta     <conj+1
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

; maiuscula
MAI     .macro
        cmp     #'a'
        bcc     .m\@
        cmp     #'z'+1
        bcs     .m\@
        and     #$DF
.m\@:
        .endm

        .code
        .bank   0
        .org    $E000
assin:  db      "PCE-PLUS V1     "      ; 16 bytes que os registradores encobrem

; $E010 a $E0FF: escondido enquanto os registradores estao abertos. So para o que roda antes de "libera"
; A/Z=0: bancos 1 a 5 iguais aos montados (duas somas por banco)
sano:   ldx     #5
.b:     txa
        tam     #2
        stz     <ptr
        lda     #$40
        sta     <ptr+1
        stz     <t0
        stz     <t1
        cly
.l:     clc
        lda     [ptr],y
        adc     <t0
        sta     <t0
        clc
        adc     <t1
        sta     <t1
        iny
        bne     .l
        inc     <ptr+1
        lda     <ptr+1
        cmp     #$60
        bne     .l
        lda     <t0
        cmp     somas-1,x
        bne     .x
        lda     <t1
        cmp     somas+4,x
        bne     .x
        dex
        bne     .b
        lda     #0
.x:     rts
arruma: st0     #0                      ; limpa a VRAM inteira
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
        st0     #0                      ; mapa com o bloco vazio
        st1     #0
        st2     #0
        st0     #2
        ldy     #4
        clx
.m:     st1     #low(VAZIO)
        st2     #high(VAZIO)
        dex
        bne     .m
        dey
        bne     .m
        st0     #0                      ; letras no bloco $100
        st1     #$00
        st2     #$10
        st0     #2
        lda     #low(g_let)
        sta     <ptr
        lda     #high(g_let)
        sta     <ptr+1
        ldx     #112
.c:     cly
.c1:    lda     [ptr],y
        sta     VDC_DL
        st2     #0
        iny
        cpy     #8
        bne     .c1
        st1     #0
        ldy     #8
.c2:    st2     #0
        dey
        bne     .c2
        clc
        lda     <ptr
        adc     #8
        sta     <ptr
        bcc     .c3
        inc     <ptr+1
.c3:    dex
        bne     .c
        stz     $0402                   ; fundo preto, letra branca na paleta 2
        stz     $0403
        stz     $0404
        stz     $0405
        lda     #$21
        sta     $0402
        stz     $0403
        lda     #$FF
        sta     $0404
        lda     #1
        sta     $0405
        st0     #5
        st1     #$88
        st2     #0
        jmp     arrum2
        .if     * > $E100
        .fail   Conserto grande demais
        .endif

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
        tam     #4
        inc     a
        tam     #5
        lda     #7
        sta     $1402                   ; sem interrupcoes
        stz     $0C01
        stz     <somn
        clx                             ; som mudo
.psg:   stx     $0800
        stz     $0804
        inx
        cpx     #6
        bne     .psg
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
.vdone: tii     $E200,$2200,$0E00       ; codigo da RAM
        jsr     sano
        beq     .bom
        jmp     arruma
.bom:   stz     <marca
        jmp     ui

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
        db      $FF
nada:   rti
; guarda este programa no bloco 4, depois da rotina do save state: e o que volta quando a pessoa sai do jogo
guamen: lda     <esp
        pha
        jsr     lugest
        sta     <banco
        stz     <banco+1
        stz     <esp
        jsr     mapbank
        jsr     setor64                 ; vale tambem para a rotina, gravada no fim (estgra)
        bcs     .e
        inc     <banco
        lda     #M_CASA
        sta     <codigo
        lda     #$40
        sta     <num
        jsr     copia
        bcs     .e
        pla
        sta     <esp
        rts
.e:     lda     #'C'
        jmp     erro
        .if     nada > $E1FB
        .fail   Partida grande demais
        .endif
        .org    $E1FC                   ; endereco usado pelo menu dentro do jogo (estado/motor.s)
        dw      volram

; ================================================ roda na RAM (guardado em $E200 do banco 0)
        .org    $2200
libera: lda     #$A5
        sta     R_KEY1
        lda     #$56
        sta     R_KEY2
        stz     R_CFG
        lda     #1                      ; cartao solto, lento (bit 1 ligado = rapido)
        sta     R_SPICFG
        lda     #M_CASA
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

; Z=1 se os blocos estao onde esperamos. So le. Sempre devolve o mapa $33.
confere:lda     #$40
        tam     #3
        lda     #M_1                    ; bloco 1 tem de ser o menu
        sta     R_MAP
        jsr     trbo
        bne     .x
        lda     #M_CASA                    ; bloco 3 tem de ser este programa
        sta     R_MAP
        clx
.a:     lda     $6000,x
        cmp     s_ass,x
        bne     .x
        inx
        cpx     #16
        bne     .a
        lda     #M_PRI                  ; nenhum bloco a apagar pode ser o menu
.b:     sta     R_MAP
        pha
        jsr     trbo
        beq     .ruim
        .if     CASA = 2                ; aqui os blocos 3 e 4 se apagam sempre
        pla
        pha
        cmp     #M_3
        beq     .b2
        .endif
        lda     <gr
        beq     .fim
.b2:    pla
        clc
        adc     #$10
        cmp     #$80+CASA
        bne     .b
        pha
.fim:   pla
        lda     #M_CASA
        sta     R_MAP
        lda     #0
        rts
.ruim:  pla
.x:     lda     #M_CASA
        sta     R_MAP
        lda     #1
        rts
trbo:   ldx     #3
.l:     lda     $60F0,x
        cmp     s_trbo,x
        bne     .x
        dex
        bpl     .l
        lda     #0
.x:     rts

; escolhe na janela $6000 o banco <banco do jogo
mapbank:lda     <esp
        beq     .normal
        lda     <banco                  ; 384 KB: os 128 KB finais no bloco 4
        cmp     #32
        bcc     .normal
        sbc     #32
        ldx     #M_4
        bra     .put
.normal:lda     <banco+1                ; bloco = 3 + banco/64
        sta     <t0
        lda     <banco
        asl     a
        rol     <t0
        asl     a
        rol     <t0
        lda     <t0
        clc
        adc     #3
        asl     a
        asl     a
        asl     a
        asl     a
        ora     #CASA
        tax
        lda     <banco
.put:   stx     <curmap
        and     #$3F
        ora     #$40
        sta     <win
        tam     #3
        lda     <curmap
        jsr     mapaok
        sta     R_MAP
        rts

; so deixa passar os blocos da area de jogos
mapaok: cmp     #M_3
        beq     .ok
        cmp     #M_4
        beq     .ok
        ldx     <gr
        beq     .nao
        cmp     #M_5
        beq     .ok
        cmp     #M_6
        beq     .ok
        cmp     #M_7
        beq     .ok
.nao:   lda     #'M'
        jmp     erro
.ok:    rts

; unica rotina que inicia comando de flash: A = comando
fcmd:   pha
        phx
        lda     <curmap
        jsr     mapaok
        sta     R_MAP
        plx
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

; trapacas: antes de gravar um setor do banco 0, poe nele a parte da rotina que cai ali e, no ultimo, o desvio da interrupcao
trpset: lda     <banco
        ora     <banco+1
        bne     .x
        lda     TROTN
        ora     TROTN+1
        beq     .x
        lda     #16                     ; pagina do setor dentro do banco
        sec
        sbc     <secn
        asl     a
        sta     <t1
        ldx     #11                     ; dois trechos: origem, lugar no banco 0 e tamanho
.s:     ldy     #5
.c:     lda     PEC+26,x
        sta     lo,y
        dex
        dey
        bpl     .c
.l:     lda     <mid
        ora     <mid+1
        beq     .v
        lda     <hi+1
        and     #$FE
        cmp     <t1
        bne     .n
        eor     <hi+1
        ora     #high(SECTOR)
        sta     <dst+1
        lda     <hi
        sta     <dst
        lda     [lo]
        sta     [dst]
.n:     inc     <lo
        bne     .n1
        inc     <lo+1
.n1:    inc     <hi
        bne     .n2
        inc     <hi+1
.n2:    lda     <mid
        bne     .n3
        dec     <mid+1
.n3:    dec     <mid
        bra     .l
.v:     txa
        bpl     .s
        lda     <t1
        cmp     #30
        bne     .x
        lda     THDR+6
        sta     SECTOR+$1F8
        lda     THDR+7
        ora     #$E0
        sta     SECTOR+$1F9
.x:     rts

; contagem dos blocos de uma vaga (352 setores usados)
falta0: lda     #low(352)
        sta     <num
        lda     #high(352)
        sta     <num+1
        rts
; passa um bloco. C=0: acabou
falta:  clc                             ; num - spc - 1
        lda     <num
        sbc     <spc
        tax
        lda     <num+1
        sbc     #0
        bcc     .x
        inx
        bne     .y
        inc     a
.y:     stx     <num
        sta     <num+1
        sec
.x:     rts
; save state: a rotina vai para o bloco 4, que os jogos de ate 512 KB nao usam (384 KB: depois do fim do jogo)
estgra: ldx     #3
.z:     lda     ESTP,x
        sta     <cl,x
        lda     ESTP+4,x
        sta     <lba,x
        dex
        bpl     .z
        lda     ESTP+8
        sta     <left
        jsr     lugest
        sta     <banco
        stz     <banco+1
        stz     <esp
        stz     <ptr
        lda     #$60
        sta     <ptr+1
        lda     #10
        sta     <secn
.l:     jsr     proximo
        beq     .r1
        lda     #'R'
        bra     .e1
.r1:    jsr     mapbank
        lda     <secn
        cmp     #4                      ; $4C00: lugar dos blocos da vaga, gravado no fim
        bne     .n4
        inc     <ptr+1
        inc     <ptr+1
.n4:    cmp     #10
        bne     .n
        lda     <tema
        sta     SECTOR+$21
        lda     <ling                   ; o motor.s so olha se e 2
        inc     a
        sta     SECTOR+$22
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
        bcs     .e1
        dec     <secn
        bne     .l
        lda     #$6C
        sta     <ptr+1
        ldx     #3                      ; onde fica cada bloco da vaga
.z2:    lda     ESTL,x
        sta     <cl,x
        dex
        bpl     .z2
        jsr     falta0
        clx
.t:     phx
        jsr     abrecl
        plx
        cly
.t1:    lda     lba,y
        sta     SECTOR,x
        inx
        iny
        cpy     #4
        bne     .t1
        phx
        jsr     falta
        plx
        bcc     .tf
        phx
        jsr     proxcl
        plx
        cmp     #0
        beq     .t
        lda     #'R'
.e1:    jmp     erro
.tf:    jsr     mapbank
        jsr     grava
        lda     #'G'
        bcs     .e1
        rts

; A = banco da rotina: logo depois do fim do jogo (384 KB: 112; 768 KB: 96; os outros: 64)
lugest: lda     <nbank
        cmp     #96
        beq     .x
        lda     #64
        ldx     <esp
        beq     .x
        lda     #112
.x:     rts
; copia os seis bancos vistos a partir de <num, com o mapa <codigo, para <banco em diante, na area de jogos. C=1 se falhou
; O banco 0 so se le inteiro pelo $40: visto como banco 0, os registradores abertos escondem os 256 primeiros bytes
copia:  lda     #COPB
        sta     <li
.b:     stz     <ptr
        lda     #$60
        sta     <ptr+1
        stz     <dst
        lda     #$40
        sta     <dst+1
        lda     #16
        sta     <secn
.s:     lda     <codigo
        sta     R_MAP
        lda     <num
        tam     #2
        cly
.c:     lda     [dst],y
        sta     SECTOR,y
        iny
        bne     .c
        inc     <dst+1
.c2:    lda     [dst],y
        sta     SECTOR+256,y
        iny
        bne     .c2
        inc     <dst+1
        jsr     mapbank
        jsr     grava
        bcs     .x
        dec     <secn
        bne     .s
        inc     <num
        inc     <banco
        dec     <li
        bne     .b
        clc
.x:     rts
; chamada de dentro do jogo, com A = banco da copia: poe este programa de volta no bloco 3 e o liga
        .if     CASA = 2
; na casa 2 nao ha o que regravar: confere e volta. Roda na RAM, com o jogo ainda no bloco 3
volram: phx
        stz     <gr
        jsr     libera
        plx
        cmp     #0
        bne     .e
        cpx     #2                      ; mensagem de falha no idioma da pessoa
        bne     .pt
        lda     #$45
        tam     #3
        tii     tx_err-$6000,s_err,TXERR
.pt:    jsr     confere
        bne     .e
        ldx     #3
.v:     lda     s_fat,x
        sta     VOLT,x
        dex
        bpl     .v
        jsr     partev
        lda     #2
        sta     R_MAP
        sta     R_CFG
        cla
        sta     R_KEY1
        tam     #7
        jmp     [$FFFE]
.e:     lda     #'V'
        jmp     erro
        .else
volram: sta     <num
        cpx     #2                      ; mensagem de falha no idioma da pessoa: esta na copia, no banco dos textos em ingles
        bne     .pt
        clc
        adc     #5
        tam     #3
        tii     tx_err-$6000,s_err,TXERR
.pt:
        lda     #$43
        sta     <codigo
        stz     <banco
        stz     <banco+1
        stz     <esp
        stz     <gr
        jsr     libera
        bne     .e
        lda     #$40
        tam     #3
        lda     #$13                    ; bloco 1 tem de ser o menu original, e o 3 nao
        sta     R_MAP
        jsr     trbo
        bne     .e
        lda     #$33
        sta     R_MAP
        jsr     trbo
        beq     .e
        jsr     mapbank
        jsr     setor64
        bcs     .e
        jsr     copia
        bcs     .e
        ldx     #3
.v:     lda     s_fat,x
        sta     VOLT,x
        dex
        bpl     .v
        jsr     partev                  ; aqui quem entra e este programa: a memoria fica, com o recado em VOLT
        jmp     menuj
.e:     lda     #'V'
        jmp     erro
        .endif
; escolhe na lista o item que comeca no cluster <k0. C=1: nao ha
acit:   stz     <pagina
        stz     <sel
        stz     <lo
        stz     <lo+1
.l:     lda     <lo
        cmp     <total
        lda     <lo+1
        sbc     <total+1
        bcs     .n
        jsr     carrega
        ldx     #3
.c:     lda     <cl,x
        cmp     <k0,x
        bne     .p
        dex
        bpl     .c
        clc
        rts
.p:     inc     <lo
        bne     .p1
        inc     <lo+1
.p1:    inc     <sel
        lda     <sel
        cmp     #LIN
        bne     .l
        stz     <sel
        inc     <pagina
        bra     .l
.n:     stz     <pagina
        stz     <sel
        rts

; ------------------------------------------------ apaga, grava e abre: daqui nao se volta ao menu
grajogo:lda     ESTOK
        beq     .sg
        jsr     guamen
.sg:    stz     <apagou
        stz     <feito
        stz     <feito+1
        lda     <nbank                  ; passos = bancos + 2 por setor de 64 KB
        clc
        adc     #7
        sta     <tudo
        lda     <nbank+1
        adc     #0
        lsr     a
        ror     <tudo
        lsr     a
        ror     <tudo
        sta     <tudo+1
        lda     <tudo
        and     #$FE
        clc
        adc     <nbank
        sta     <tudo
        lda     <tudo+1
        adc     <nbank+1
        sta     <tudo+1
        jsr     avanco
        stz     <banco
        stz     <banco+1
.ap:    jsr     mapbank
        lda     <win
        and     #7
        bne     .ap2
        jsr     setor64
        lda     #'E'
        bcs     .rui2
        jsr     passo
        jsr     passo
        jsr     avanco
.ap2:   jsr     incban
        bne     .ap
        lda     <hdr
        beq     .g0
        jsr     proximo
        beq     .g0
        lda     #'R'
.rui2:  jmp     erro
.g0:    stz     <banco
        stz     <banco+1
.g1:    stz     <ptr
        lda     #$60
        sta     <ptr+1
        lda     #16
        sta     <secn
.g2:    jsr     proximo
        beq     .g3
        lda     #'R'
        bra     .rui2
.g3:    jsr     mapbank
        jsr     trpset
        jsr     grava
        lda     #'G'
        bcs     .rui2
        dec     <secn
        bne     .g2
        jsr     passo
        jsr     avanco
        jsr     incban
        bne     .g1
        lda     ESTOK
        beq     .ne
        jsr     estgra
.ne:    jsr     regiao
        jmp     parte

incban: inc     <banco                  ; Z=1 quando chega ao fim
        bne     .c
        inc     <banco+1
.c:     lda     <banco
        cmp     <nbank
        bne     .x
        lda     <banco+1
        cmp     <nbank+1
.x:     rts

passo:  inc     <feito
        bne     .x
        inc     <feito+1
.x:     rts

; resto = feito * fator / tudo
propor: stz     <prod
        stz     <prod+1
        ldx     #8
.m:     asl     <prod
        rol     <prod+1
        asl     <fator
        bcc     .n
        clc
        lda     <prod
        adc     <feito
        sta     <prod
        lda     <prod+1
        adc     <feito+1
        sta     <prod+1
.n:     dex
        bne     .m
        stz     <num
        stz     <num+1
        ldx     #16
.d:     asl     <prod
        rol     <prod+1
        rol     <num
        rol     <num+1
        sec
        lda     <num
        sbc     <tudo
        tay
        lda     <num+1
        sbc     <tudo+1
        bcc     .p
        sta     <num+1
        sty     <num
        inc     <prod
.p:     dex
        bne     .d
        lda     <prod
        rts

; desenha a barra e a porcentagem
avanco: lda     #128
        sta     <fator
        jsr     propor
        sta     <t1                     ; pontos cheios
        lda     #16
        clx                             ; metade de cima
        jsr     .meia
        lda     #17
        ldx     #22
        jsr     .meia
        lda     #100
        sta     <fator
        jsr     propor
        sta     <num
        stz     <num+1
        lda     #low(C_N)
        sta     <conj
        lda     #high(C_N)
        sta     <conj+1
        lda     #14
        ldx     #2
        jsr     setpos
        jsr     decimal
        lda     #'%'
        jmp     putc
.meia:  phx
        ldx     #1
        jsr     setpos
        plx
        jsr     .poe                    ; ponta esquerda
        lda     <t1
        sta     <resto
        lda     #16
        sta     <cnt
.c:     lda     <resto
        cmp     #8
        bcc     .r
        lda     #8
.r:     sta     <t0
        lda     <resto
        sec
        sbc     <t0
        sta     <resto
        lda     <t0
        phx
        asl     a
        sta     <t0
        txa
        clc
        adc     <t0
        adc     #0
        tax
        jsr     .poe
        plx
        dec     <cnt
        bne     .c
        txa                             ; ponta direita
        clc
        adc     #18
        tax
.poe:   lda     t_barra,x
        sta     VDC_DL
        lda     t_barra+1,x
        sta     VDC_DH
        inx
        inx
        rts

; jogos americanos que recusam o console japones: troca 1 byte, como o menu original
regiao: stz     <banco
        stz     <banco+1
        jsr     mapbank
        stz     <ptr
        lda     #$60
        sta     <ptr+1
.l:     cly
.c:     lda     [ptr],y
        eor     #$FF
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
parte:  jsr     partev
        tii     menuj0,$2100,menujf-menuj0
        clx
        dex
        txs
        clx
        cly
        jmp     $2100
partev: st0     #5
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
        rts
; roda no comeco da pilha ($2100): zera o resto da memoria e passa o console ao jogo.
; Alguns jogos usam memoria sem limpar antes (Tower of Druaga trava com restos do menu)
menuj0: stz     $2200
        tii     $2200,$2201,$1DFF
        stz     $2000
        tii     $2000,$2001,$00FF
        stz     $2100+menujf-menuj0
        tii     $2100+menujf-menuj0,$2101+menujf-menuj0,$00FF-(menujf-menuj0)
menuj:  lda     #3
        sta     R_CFG
        lda     #1                      ; o menu original entrega assim; com 7 o Street Fighter II nao liga
        sta     $1402
        lda     #$43
        sta     R_MAP
        cla
        sta     R_KEY1
        sta     $FFF0
        tam     #7
        csl
        jmp     [$FFFE]
menujf:

; ------------------------------------------------ falha depois de comecar a gravar: A = letra
erro:   sta     <codigo
        lda     #M_CASA
        sta     R_MAP
        DIZ     19,1,C_N,s_err
        lda     <codigo
        jsr     putc
        DIZ     20,1,C_N,s_des1
        DIZ     21,1,C_N,s_des2
        DIZ     28,1,C_N,s_limpa
.p:     bra     .p

; ------------------------------------------------ texto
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

putc:   sec
        sbc     #32
        clc
        adc     <conj
        sta     VDC_DL
        lda     <conj+1
        adc     #0
        sta     VDC_DH
        rts

; escreve num (ate 9999) sem zeros a esquerda
decimal:stz     <zeros
        clx
.d:     cly
.s:     sec
        lda     <num
        sbc     .t,x
        pha
        lda     <num+1
        sbc     .t+1,x
        bcc     .f
        sta     <num+1
        pla
        sta     <num
        iny
        bra     .s
.f:     pla
        tya
        bne     .p
        cpx     #6
        beq     .p
        lda     <zeros
        beq     .n
.p:     inc     <zeros
        tya
        ora     #'0'
        jsr     putc
.n:     inx
        inx
        cpx     #8
        bne     .d
        rts
.t:     dw      1000,100,10,1

quadro: lda     $0000
        bit     #$20
        beq     quadro
        jsr     somqua
quadle: lda     #1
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
        jmp     sombot
.igual: and     <repm                   ; as direcoes repetem (e II, no teclado da busca)
        beq     .x
        dec     <rep
        bne     .x
        sta     <new
        lda     #4
        sta     <rep
        jmp     sombot
.x:     rts
espera: pha
        pla
        nop
        nop
        rts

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
        jsr     raizcl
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
        lda     <nbank+1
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
        rts
.seg:   lda     #1
        sta     <modo
        lda     #$FF
        sta     <fsec+3
        rts

lesec:  lda     #high(SECTOR)
lesec2: sta     <dst+1
        stz     <dst
        jsr     argsl
        bra     lego
argsl:  lda     <hc                     ; arg = setor <sl
        beq     .byte
        lda     <sl
        sta     <arg+3
        lda     <sl+1
        sta     <arg+2
        lda     <sl+2
        sta     <arg+1
        lda     <sl+3
        sta     <arg
        rts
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
        rts
; anda o som durante as leituras. Fica na RAM porque lesec tambem roda com este programa ja apagado: ai somn e 0
somq:   lda     <somn
        beq     .x
        jmp     somtk
.x:     rts
lego:   jsr     somq
        lda     #$51                    ; CMD17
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
; move de tras para a frente; os parametros sao escritos na propria instrucao, por isso fica na RAM
movetr: tdd     ORD,ORD,2
        rts

s_ass:  db      "PCE-PLUS V1     "
s_fat:  db      "FAT32"
s_trbo: db      "TRBO"
s_reg:  db      $52,$FF,$EF,$D6,$BF,$0F,$F3,$56,$6F,$AC,$FB,$B3,$FF,$BF,$DF,$B1,$BA,$BC,$DF ; invertido: senao o menu original, ou o proprio conserto, trocaria este trecho
; o bloco de quatro textos e trocado pelo do idioma (tx_err, em textos.txt)
s_err:  TXT     "Falha ao gravar: "
s_des1: TXT     "Desligue e ligue  "
s_des2: TXT     "o console.        "
s_limpa:TXT     "O menu original deve voltar.  "
t_barra:.incbin "barra.bin"

; procura na pasta <cl o nome curto A,X (byte 0 = qualquer letra) com tipo Y (pasta ou arquivo). A/Z=0: <cl = primeiro cluster
acha11: sta     <num
        stx     <num+1
        sty     <cnt
        jsr     abrecl
.s:     jsr     proximo
        bne     .x
        lda     #low(SECTOR)
        sta     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
.e:     lda     [ptr]
        beq     .f
        ldy     #11
        lda     [ptr],y
        and     #$18                    ; pasta, rotulo
        cmp     <cnt
        bne     .p
        dey
.c:     lda     [num],y
        beq     .c2
        cmp     [ptr],y
        bne     .p
.c2:    dey
        bpl     .c
        ldy     #26
        lda     [ptr],y
        sta     <cl
        iny
        lda     [ptr],y
        sta     <cl+1
        ldy     #20
        lda     [ptr],y
        sta     <cl+2
        iny
        lda     [ptr],y
        sta     <cl+3
        ora     <cl+2
        ora     <cl+1
        ora     <cl
        beq     .f
        ldy     #28
        clx
.t:     lda     [ptr],y
        sta     <tamc,x
        iny
        inx
        cpx     #4
        bne     .t
        lda     #0
        rts
.p:     clc
        lda     <ptr
        adc     #32
        sta     <ptr
        bcc     .e
        inc     <ptr+1
        lda     <ptr+1
        cmp     #high(SECTOR)+2
        bne     .e
        bra     .s
.f:     lda     #1
.x:     rts

; ------------------------------------------------ o menu se confere e se arruma
        db      "SOMAS:"                ; preenchido por montar.py
somas:  db      0,0,0,0,0,0,0,0,0,0
s_mag:  db      "ARR!"
; na raiz: o arquivo "!MENU PCEPLUS.PCE" (o "!" o poe antes dos outros arquivos) e a pasta PCEPLUS, com as capas.
; O apelido curto do arquivo e !MENUP~1, mas o numero muda: byte 0 no modelo aceita qualquer letra.
s_dirc: db      "PCEPLUS    "
s_eu:   db      "!MENU",0,0,0,"PCE"
arrum2: ldx     #3                      ; segunda vez seguida: nao insiste
.t:     lda     <marca,x
        cmp     s_mag,x
        bne     .p
        dex
        bpl     .t
        jmp     .ruim
.p:     lda     #10
        ldx     #0
        jsr     arrdiz
        ldx     #3
.t2:    lda     s_mag,x
        sta     <marca,x
        dex
        bpl     .t2
        jsr     libera
        bne     .rx
        jsr     sdinit
        cmp     #0
        bne     .rx
        lda     #1
        sta     <modo
        jsr     monta
        bne     .rx
        jsr     provar
        jsr     raizcl
        lda     #low(s_eu)
        ldx     #high(s_eu)
        ldy     #0
        jsr     acha11
.rx:    bne     .ruim
        lda     <tamc                   ; tem de ter 48 KB
        ora     <tamc+2
        ora     <tamc+3
        bne     .ruim
        lda     <tamc+1
        cmp     #$C0
        bne     .ruim
        lda     #6
        sta     <nbank
        stz     <nbank+1
        stz     <hdr
        stz     <esp
        stz     <gr
        CP4     <cl,<parcl
        jsr     conta
        bne     .ruim
        jsr     parc
        jsr     abrecl
        jsr     confere
        bne     .ruim
        jmp     grajogo
.ruim:  lda     #10
        ldx     #4
        jsr     arrdiz
        lda     #12
        ldx     #8
        jsr     arrdiz
        lda     #13
        ldx     #12
        jsr     arrdiz
        stz     <marca
.q:     bra     .q
raizcl: CP4     <root,<cl
        rts
parc:   CP4     <parcl,<cl
        rts
fimram:
        .if     fimram > $3000
        .fail   Programa da RAM grande demais
        .endif

        .org    $F000                   ; letras: usadas antes de abrir os registradores
g_let:  .incbin "letras.bin"

; ------------------------------------------------ trapacas (banco 0, sempre visivel em $E000)
; TRAPACAS.DAT: formato em trapacas/gerar.py. A rotina entra so na copia do jogo que vai para a flash; o arquivo do cartao nao muda.
trpini: lda     #1
        jsr     .um
        jsr     fictro
        lda     #2
        jsr     .um
        jsr     esttro
        jsr     estini
        lda     #0
.um:    sta     TMOD
        stz     TRPOK
        stz     TROTN
        stz     TROTN+1
        cmp     #0
        bne     .rz
        stz     TENO
        stz     TENO+1
.rz:    jsr     raizcl
        lda     #low(s_dirc)
        ldx     #high(s_dirc)
        ldy     #$10
        jsr     acha11
        bne     .x
        lda     #low(s_arqt)
        ldx     #high(s_arqt)
        ldy     TMOD
        beq     .t
        lda     #low(s_arqi)
        ldx     #high(s_arqi)
        dey
        beq     .t
        lda     #low(s_arqe)
        ldx     #high(s_arqe)
.t:     ldy     #0
        jsr     acha11
        bne     .x
        CP4     <cl,TRP1
        lda     #0
        tax
        jsr     trpsec
        bne     .x
        ldx     #15
        lda     TMOD
        asl     a
        asl     a
        asl     a
        asl     a
        sta     TAUX
.m:     txa
        clc
        adc     TAUX
        tay
        lda     SECTOR,x
        cmp     s_mtrp,y
        bne     .x
        dex
        bpl     .m
        lda     SECTOR+16
        beq     .x
        sta     TRPNI
        inc     TRPOK
        lda     TMOD
        bne     .x
        lda     SECTOR+20
        sta     TENO
        lda     SECTOR+21
        sta     TENO+1
.x:     rts
; le em SECTOR o setor X:A do arquivo. Z=1 ok
trpsec: sta     <skip
        stx     <skip+1
        CP4     TRP1,<cl
        jsr     arqpos
        bne     .x
        jsr     lesec
        cmp     #0
.x:     rts
; procura o jogo NOME: TSEC, TN e THDR. Z=1 se achou. Mexe em <cl
trpacha:jsr     codnome
        lda     TRPOK
        beq     .nao
        lda     #1
        sta     TAUX
.s:     lda     TAUX
        clx
        jsr     trpsec
        bne     .nao
        lda     #low(SECTOR)
        sta     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
        ldx     #64
.i:     ldy     #3
.c:     lda     [ptr],y
        cmp     crc,y
        bne     .p
        dey
        bpl     .c
        ldy     #4
        lda     [ptr],y
        sta     TSEC
        iny
        lda     [ptr],y
        sta     TSEC+1
        iny
        lda     [ptr],y
        beq     .nao
        cmp     #46
        bcs     .nao
        sta     TN
        bra     trpler
.p:     clc
        lda     <ptr
        adc     #8
        sta     <ptr
        bcc     .p2
        inc     <ptr+1
.p2:    dex
        bne     .i
        inc     TAUX
        lda     TRPNI
        cmp     TAUX
        bcs     .s
.nao:   lda     #1
        rts
; le a ficha de TSEC para SECTOR e THDR. Z=1 se e mesmo a do jogo NOME
trpler: lda     TSEC
        ldx     TSEC+1
        jsr     trpsec
        bne     .x
        ldx     #15
.h:     lda     SECTOR,x
        sta     THDR,x
        dex
        bpl     .h
        ldx     #3
.v:     lda     THDR,x
        cmp     <crc,x
        bne     .x
        dex
        bpl     .v
        lda     #0
.x:     rts
; o jogo em <cl e mesmo a versao das trapacas? somas dos primeiros 8 KB. Z=1 sim
trpconf:jsr     abrecl
        lda     <size+1                 ; cabecalho de 512
        and     #2
        beq     .s
        jsr     proximo
        bne     .x
.s:     stz     <prod
        stz     <prod+1
        stz     <resto
        stz     <resto+1
        lda     #16
        sta     TAUX
.l:     jsr     proximo
        bne     .x
        stz     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
        ldx     #2
        cly
.b:     clc
        lda     [ptr],y
        adc     <prod
        sta     <prod
        bcc     .b2
        inc     <prod+1
        clc
.b2:    lda     <resto
        adc     <prod
        sta     <resto
        lda     <resto+1
        adc     <prod+1
        sta     <resto+1
        iny
        bne     .b
        inc     <ptr+1
        dex
        bne     .b
        dec     TAUX
        bne     .l
        lda     <prod
        cmp     THDR+12
        bne     .x
        lda     <prod+1
        cmp     THDR+13
        bne     .x
        lda     <resto
        cmp     THDR+14
        bne     .x
        lda     <resto+1
        cmp     THDR+15
.x:     rts
; A = numero da trapaca: X = byte de TBIT, A = bit
trpbit: phy
        pha
        lsr     a
        lsr     a
        lsr     a
        tax
        pla
        and     #7
        tay
        lda     .m,y
        ply
        rts
.m:     db      1,2,4,8,16,32,64,128
; Z=1 se TCHV e deste jogo (THDR)
trpsou: ldx     #5
.l:     lda     THDR,x
        cmp     TCHV,x
        bne     .x
        dex
        bpl     .l
        lda     #0
.x:     rts
; Z=1 se nada esta marcado
trpnada:ldx     #5
        lda     #0
.l:     ora     TBIT,x
        dex
        bpl     .l
        cmp     #0
        rts
; passa pelas marcadas: TUSO = quantos valores. Com TMOD = 1, monta a rotina em TROT. Z=1 ok
trpvar: stz     TUSO
        stz     TPV
        stz     TIDX
        lda     #1
        sta     TPRI
        lda     #low(TROT)
        sta     <lo
        lda     #high(TROT)
        sta     <lo+1
        lda     TMOD
        beq     .p
        lda     #$48                    ; pha
        jsr     .em
.p:     lda     TPV
        jsr     trppag
        beq     .p1
        rts
.p1:    lda     #9
        sta     TPI
.i:     lda     TIDX
        cmp     TN
        bcs     .fim
        jsr     trpbit
        and     TBIT,x
        beq     .n
        ldy     #28
        lda     [ptr],y
        sta     TCNT
        clc
        adc     TUSO
        sta     TUSO
        lda     TMOD
        beq     .n
        ldy     #29
.c:     lda     [ptr],y
        sta     TEND
        iny
        lda     [ptr],y
        sta     TEND+1
        iny
        lda     [ptr],y
        iny
        ldx     TPRI
        bne     .dif
        cmp     TVAL
        beq     .ig
.dif:   sta     TVAL
        stz     TPRI
        lda     #$A9                    ; lda #valor
        jsr     .em
        lda     TVAL
        jsr     .em
.ig:    lda     #$8D                    ; sta endereco
        jsr     .em
        lda     TEND
        jsr     .em
        lda     TEND+1
        jsr     .em
        dec     TCNT
        bne     .c
.n:     jsr     trpprx
        inc     TIDX
        dec     TPI
        bne     .i
        inc     TPV
        jmp     .p
.fim:   lda     TMOD
        beq     .ok
        lda     #$68                    ; pla, jmp para a interrupcao do jogo
        jsr     .em
        lda     #$4C
        jsr     .em
        lda     THDR+10
        jsr     .em
        lda     THDR+11
        jsr     .em
        sec
        lda     <lo
        sbc     #low(TROT)
        sta     TROTN
        lda     <lo+1
        sbc     #high(TROT)
        sta     TROTN+1
.ok:    lda     #0
        rts
.em:    sta     [lo]
        inc     <lo
        bne     .e2
        inc     <lo+1
.e2:    rts
; le a pagina A; ptr = primeira ficha. Z=1 ok
trppag: clc
        adc     TSEC
        tay
        lda     TSEC+1
        adc     #0
        tax
        lda     <ling                   ; as mesmas fichas, com os nomes em ingles
        beq     .pt
        clc
        tya
        adc     TENO
        tay
        txa
        adc     TENO+1
        tax
.pt:    tya
        jsr     trpsec
        php
        lda     #low(SECTOR+16)
        sta     <ptr
        lda     #high(SECTOR+16)
        sta     <ptr+1
        plp
        rts
trpprx: clc
        lda     <ptr
        adc     #48
        sta     <ptr
        bcc     .x
        inc     <ptr+1
.x:     rts

; ao abrir um jogo (primeiro cluster em <parcl): prepara a rotina; se as marcadas sao de outro jogo, esquece
trpabre:stz     TROTN
        stz     TROTN+1
        jsr     trpnada
        beq     .x
        jsr     codnome
        ldx     #3
.k:     lda     <crc,x
        cmp     TCHV,x
        bne     .esq
        dex
        bpl     .k
        jsr     trpacha
        bne     .ruim
        jsr     trpsou
        bne     .ruim
        jsr     parc
        jsr     trpconf
        bne     .ruim
        lda     #1
        sta     TMOD
        jsr     trpvar
        bne     .rz
        lda     THDR+8                  ; nunca passa do espaco livre do jogo
        cmp     TUSO
        bcs     .x
.rz:    stz     TROTN
        stz     TROTN+1
.ruim:  lda     #low(e_tnao)
        ldx     #high(e_tnao)
        jmp     aviso
.esq:   ldx     #11
.z:     stz     TCHV,x
        dex
        bpl     .z
        jmp     salvat
.x:     rts
; "Com trapacas" na tela de andamento
trpdiz: lda     ESTOK
        bne     .es
        lda     ESTT                    ; as trapacas ocuparam o lugar dele
        beq     .se
        lda     ESTS
        beq     .se
        DIZ     20,2,C_N,s_esn
        bra     .se
.es:
        DIZ     20,2,C_N,s_esg
        DIZ     21,2,C_N,s_esv
.se:    lda     TROTN                   ; com save state, TROTN conta tambem o desvio
        ora     TROTN+1
        beq     .x
        lda     ESTOK
        beq     .tr
        lda     ESTT
        beq     .x
.tr:
        DIZ     19,2,C_N,s_ctrp
.x:     rts

; ------------------------------------------------ ficha do jogo escolhido
; FOTOS.DAT tem o formato do CAPAS.DAT; FICHAS.DAT, o da lista do TRAPACAS.DAT (fichas/gerar.py)
; troca as capas pelas fotos, ou volta
ftroca: ldx     #9
.l:     cpx     #5                      ; est e velha nao
        beq     .n
        cpx     #6
        beq     .n
        lda     <capa1,x
        ldy     FOTO,x
        sta     FOTO,x
        tya
        sta     <capa1,x
.n:     dex
        bpl     .l
        rts
; troca a lista de trapacas pela de fichas, ou volta
fictro: ldx     #5
.l:     lda     TRP1,x
        ldy     FIC1,x
        sta     FIC1,x
        tya
        sta     TRP1,x
        dex
        bpl     .l
        rts
; este jogo nao tem foto: fica a capa
fnao:   jsr     ftroca
        stz     FSWP
        stz     <est
        lda     FCOB
        bne     .x
        lda     #ESPCAP
        sta     <est
.x:     rts
; ao sair da ficha, valem as capas de novo
fsai:   lda     FSWP
        beq     .x
        stz     FSWP
        jsr     ftroca
        lda     <est
        beq     .x
        lda     FCOB                    ; a foto nao chegou e a capa certa ainda esta na tela
        beq     .x
        stz     <est
.x:     rts
; a carga da foto usa SECTOR entre um quadro e outro: antes de ler outra coisa, recomeca
fcalma: lda     <est
        beq     .x
        lda     #ESPCAP
        sta     <est
.x:     rts

fichat: stz     FSEL
fichav: jsr     apabar
        clx
        lda     <est
        bne     .c0
        inx
.c0:    stx     FCOB
        stz     FSWP
        lda     FOTO+4
        beq     .sf
        jsr     ftroca
        inc     FSWP
        lda     #ESPCAP
        sta     <est
.sf:    jsr     fcalma
        lda     #low(s_fict)
        ldx     #high(s_fict)
        jsr     titsub
        jsr     limlis
        lda     #2                      ; sem numero de pagina
        ldx     #24
        ldy     #7
        jsr     brancos
        lda     #27
        ldx     #0
        jsr     setpos
        tia     g_rodf,VDC_DL,128
        jsr     carrega
        jsr     estver
        jsr     fictro
        jsr     trpacha
        bne     .sd
        jsr     ficlin
.sd:    jsr     fictro
        clx
        phx
        jsr     trpacha
        bne     .st
        plx
        inx
        phx
.st:    plx
        stx     FTEM
        bne     .fs
        lda     FSEL                    ; sem trapacas, a linha nao existe
        dec     a
        bne     .fs
        stz     FSEL
.fs:    ldx     #2
.d:     phx
        lda     #high(C_N)
        jsr     ficit
        plx
        dex
        bpl     .d
.marca: ldx     FSEL
        lda     #high(C_S)
        jsr     ficit
        ldx     FSEL
        jsr     ficrow
        asl     a
        asl     a
        asl     a
        clc
        adc     #62
        jsr     poebar2
.laco:  jsr     quadro
        lda     <new
        bne     .bt
        jsr     capas
        bra     .laco
.bt:    bit     #$50
        beq     .b
        pha
        ldx     FSEL
        lda     #high(C_N)
        jsr     ficit
        pla
.m1:    bit     #$10
        beq     .dn
        dec     FSEL
        bpl     .ck
        ldx     #2
        bra     .p
.dn:    ldx     FSEL
        inx
        cpx     #3
        bne     .p
        clx
.p:     stx     FSEL
.ck:    ldx     FSEL
        dex
        bne     .marca
        ldx     FTEM
        bne     .marca
        bra     .m1
.b:     bit     #$08
        bne     .joga
        bit     #$02
        bne     .volta
        lsr     a
        bcc     .laco
        lda     FSEL
        beq     .joga
        dec     a
        bne     .fav
        jsr     fsai
        jmp     trapas
.joga:  jsr     fsai
        jmp     joga
.volta: jsr     fsai
        lda     <sel
        sta     <selv
        jsr     rodlis
        jsr     tela
        jsr     fcalma                  ; a capa volta sem esperar
        jmp     laco
.fav:   lda     #low(e_dad)
        ldx     #high(e_dad)
        ldy     <dadok
        beq     .av
        jsr     fcalma
        jsr     carrega
        jsr     favcor
        cpy     #0
        bne     .av
        ldx     #S_MAR
        jsr     toca
        jmp     .marca
.av:    pha
        phx
        jsr     fsai
        plx
        pla
        jsr     aviso
        jsr     atual
        jmp     fichav
; X = opcao: A = linha
ficrow: txa
        asl     a
        clc
        adc     #7
        cpx     #2
        bne     .x
        ldy     FTEM
        bne     .x
        lda     #9
.x:     rts
; escreve a opcao X nas letras A:0
ficit:  sta     <conj+1
        stz     <conj
        cpx     #1
        bne     .t
        lda     FTEM
        bne     .t
        rts
.t:     phx
        jsr     ficrow
        ldx     #1
        jsr     setpos
        plx
        beq     .jog
        dex
        beq     .trp
        lda     #low(s_ffav)
        ldx     #high(s_ffav)
        jsr     puts
        jsr     ehfav
        bcs     .sim
        lda     #low(s_fnao)
        ldx     #high(s_fnao)
        jmp     puts
.sim:   lda     #low(s_fsim)
        ldx     #high(s_fsim)
        jmp     puts
.jog:   lda     #low(s_fjog)
        ldx     #high(s_fjog)
        jmp     puts
.trp:   lda     #low(s_ftrp)
        ldx     #high(s_ftrp)
        jsr     puts
        jsr     trpsou                  ; quantas estao ligadas neste jogo
        php
        cly
        plp
        bne     .w
        ldx     #5
.by:    lda     TBIT,x
.bi:    lsr     a
        bcc     .b0
        iny
.b0:    cmp     #0
        bne     .bi
        dex
        bpl     .by
.w:     sty     <num
        stz     <num+1
        jsr     decimal
        lda     #low(s_fde)
        ldx     #high(s_fde)
        jsr     puts
        lda     TN
        sta     <num
        stz     <num+1
        jmp     decimal
; textos prontos do setor da ficha. Nada fora do lugar, mesmo com arquivo estragado
ficlin: stz     <tp
        ldx     #high(SECTOR)
        lda     <ling
        beq     .pt
        lda     SECTOR+256+16           ; arquivo antigo: so ha em portugues
        beq     .pt
        inx
.pt:    stx     <tp+1
        ldy     #16
.l:     lda     [tp],y
        cmp     #13
        bcc     .x
        cmp     #22
        bcs     .x
        sta     <li
        iny
        lda     [tp],y
        beq     .x
        cmp     #19
        bcs     .x
        tax
        eor     #$FF                    ; cabem 19 - coluna
        sec
        adc     #19
        sta     TAUX
        iny
        lda     [tp],y
        beq     .n
        lda     #high(C_F)
        bra     .c
.n:     lda     #high(C_N)
.c:     sta     <conj+1
        stz     <conj
        iny
        phy
        lda     <li
        jsr     setpos
        ply
.t:     lda     [tp],y
        beq     .z
        ldx     TAUX
        beq     .x
        dec     TAUX
        jsr     putc
        iny
        bne     .t
        rts
.z:     iny
        cpy     #236
        bcc     .l
.x:     rts
s_arqf: db      "FOTOS   DAT"
; mensagem do conserto na linha A (X = 4 vezes o numero dela), no idioma padrao: os bancos dos textos podem ter vindo errados
arrdiz: ldy     padrao
        cpy     #2
        bne     .p
        inx
        inx
.p:     phx
        ldy     #low(C_N)
        sty     <conj
        ldy     #high(C_N)
        sty     <conj+1
        ldx     #2
        jsr     setpos
        plx
        lda     .t,x
        pha
        lda     .t+1,x
        tax
        pla
        jmp     puts
.t:     dw      s_arr1,s_ar1e,s_arr2,s_ar2e,s_arr3,s_ar3e,s_arr4,s_arr4+2       ; em ingles, sem o "o "
s_arr1: TXT     "Arrumando o menu..."
s_ar1e: TXT     "Fixing the menu..."
s_arr2: TXT     "O arquivo do menu tem defeito."
s_ar2e: TXT     "The menu file is damaged."
s_arr3: TXT     "Copie de novo para o cartão"
s_ar3e: TXT     "Copy it to the card again:"
s_arr4: TXT     "o !MENU PCEPLUS.PCE"
        db      "IDIOMA:"               ; o site pode trocar o byte seguinte
padrao: db      1                       ; idioma de quem nunca escolheu: 1 portugues, 2 ingles

; ---- save state. ESTADOS.DAT (estado/gerar.py): lista como a das trapacas e, para cada jogo, um setor de ficha e a rotina pronta (10 setores).
; SALVOS.DAT: uma vaga de 384 setores por jogo. So a rotina, dentro do jogo, grava nele.
; troca a lista de trapacas pela do save state, ou volta
esttro: ldx     #5
.l:     lda     TRP1,x
        ldy     EST1,x
        sta     EST1,x
        tya
        sta     TRP1,x
        dex
        bpl     .l
        rts
; ao abrir um jogo: prepara o desvio e a rotina. ESTOK = 1 se tudo confere; senao o jogo abre sem ele
estab1: stz     ESTOK
        lda     TROTN
        ora     TROTN+1
        sta     ESTT
        ldx     #15                     ; se nao der, vale a ficha das trapacas
.g:     lda     THDR,x
        sta     NORM,x
        dex
        bpl     .g
        jsr     parc
        jsr     estacha
        lda     ESTS
        bne     .a
.nao:   ldx     #15
.v:     lda     NORM,x
        sta     THDR,x
        dex
        bpl     .v
        rts
.a:     ldx     #31                     ; as pecas do desvio vem prontas na ficha; a do jogo sai de SECTOR logo adiante
.pc:    lda     SECTOR+32,x
        sta     PEC,x
        dex
        bpl     .pc
        clc                             ; a rotina comeca no setor seguinte ao da ficha
        lda     TSEC
        adc     #1
        sta     <skip
        lda     TSEC+1
        adc     #0
        sta     <skip+1
        CP4     EST1,<cl
        jsr     arqpos
        bne     .nao3
        CP4     <cl,ESTP
        CP4     <sl,ESTP+4
        sec
        lda     <spc
        sbc     <skip
        sta     ESTP+8
        jsr     parc
        jsr     trpconf                 ; e mesmo esta versao do jogo?
        bne     .nao3
        clc                             ; cabe no espaco livre do jogo, com as trapacas?
        lda     TROTN
        adc     #17                     ; 18 com o salto final; igual ao espaco ainda cabe
        tax
        lda     TROTN+1
        adc     #0
        tay
        cpx     ESTZ
        tya
        sbc     ESTZ+1
        bcc     .cab
.nao3:  jmp     .nao
.cab:
        CP4     ESTL,<cl
        jsr     abrecl
        CP4     <lba,<sl
        jsr     argsl
        CP4     <arg,ESTA
        inc     <sl                     ; a vaga comeca num bloco: o setor seguinte nao vira a conta
        bne     .a1
        inc     <sl+1
        bne     .a1
        inc     <sl+2
.a1:    jsr     argsl
        CP4     <arg,ESTA+4
        jsr     falta0                  ; a corrente de blocos tem de cobrir a vaga
.c:     jsr     falta
        bcc     .cf
        jsr     proxcl
        cmp     #0
        beq     .c
.nao2:  jmp     .nao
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
.so:    lda     PEC+25                  ; sem trapacas: a primeira peca inteira, ja com o salto para a interrupcao do jogo
        sta     TROTN
        ldx     #17
        bra     .g1
.gan:   clc                             ; com trapacas: so os 15 bytes da chamada, e elas em seguida
        lda     TROTN
        adc     #15
        sta     TROTN
        bcc     .g2
        inc     TROTN+1
.g2:    ldx     #14
.g1:    lda     PEC,x
        sta     TROT,x
        dex
        bpl     .g1
        inc     ESTOK
        rts
; prepara tudo e deixa prontos os dois trechos de trpset: o desvio (ou as trapacas) e a segunda peca do desvio curto
estabre:jsr     estab1
        lda     #low(TROT)
        sta     PEC+32
        lda     #high(TROT)
        sta     PEC+33
        ldx     #1
.a:     lda     THDR+6,x
        sta     PEC+34,x
        lda     TROTN,x
        sta     PEC+36,x
        dex
        bpl     .a
        lda     ESTOK
        bne     .x
        stz     PEC+30
        stz     PEC+31
.x:     rts
; TN versoes diferentes com este nome: fica com a que tem as somas do arquivo. A ultima nao se confere aqui (estab1 confere, ao abrir);
; se ha versao conhecida como sem save state, a ultima ficha e vazia. Z=1 achou
estvar: dec     TN
        beq     .x
        ldx     #3
.g:     lda     GCL,x
        sta     <cl,x
        dex
        bpl     .g
        jsr     trpconf
        beq     .f                      ; e esta: a ficha volta para SECTOR
        clc
        lda     TSEC
        adc     #11
        sta     TSEC
        bcc     .s
        inc     TSEC+1
.s:     jsr     trpler
        beq     estvar
.x:     rts
.f:     jmp     trpler
s_arqe: db      "ESTADOS DAT"
s_arqv: db      "SALVOS  DAT"
s_arqw: db      "SALVOS2 DAT"

s_arqt: db      "TRAPACASDAT"
s_arqi: db      "FICHAS  DAT"
s_mtrp: db      "PCE-PLUS CODIGO1"
        db      "PCE-PLUS FICHAS1"
        db      "PCE-PLUS ESTADO3"

        .org    $FFF6
        dw      nada,nada,nada,nada,reset

; ================================================ banco 1: tela e lista
        .bank   1
        .org    $8000
ui:     jsr     somini
        stz     <lingw
        lda     padrao
        dec     a
        cmp     #2
        bcc     .lp
        cla
.lp:    sta     <ling
        jsr     apling
        jsr     graf
        jsr     apling
        jsr     rodlis
        stz     <tema
        stz     <bmod
        stz     <varr
        stz     <bn
        stz     <blin
        stz     <bcol
        stz     <seg
        stz     BTXT
        stz     BVAL
        stz     <avt
        stz     <regp
        stz     <achou
        stz     <dadok
        stz     <nfav
        lda     #$F0
        sta     <repm
        st0     #5                      ; aviso de quadro ligado, imagem apagada
        st1     #$08
        st2     #0
        jsr     apabar
        jsr     pinta
        st0     #5                      ; liga a imagem
        st1     #$C8
        st2     #0
        DIZ     7,1,C_N,s_lendo
        jsr     libera
        beq     .c
        lda     #low(e_ace)
        ldx     #high(e_ace)
        jmp     parado
.c:     jsr     sdinit
        cmp     #0
        beq     .m
        lda     #low(e_car)
        ldx     #high(e_car)
        jmp     parado
.m:     lda     #1
        sta     <modo
        jsr     monta
        beq     .r
        lda     #low(e_fat)
        ldx     #high(e_fat)
        jmp     parado
.r:     jsr     provar
        stz     FSWP
        lda     #low(s_arqf)
        ldx     #high(s_arqf)
        sta     FARQ
        stx     FARQ+1
        jsr     achacap
        jsr     ftroca
        lda     #low(s_arqc)
        ldx     #high(s_arqc)
        sta     FARQ
        stx     FARQ+1
        jsr     achacap
        ldx     #11
.tz:    stz     TCHV,x
        dex
        bpl     .tz
        jsr     carga                   ; favoritos, recentes, tema e trapacas marcadas
        lda     <lingw
        beq     .l0
        dec     a
        cmp     <ling
        beq     .l0
        sta     <ling
        jsr     apling
        jsr     rodlis
.l0:    jsr     trpini
        lda     <tema
        beq     .t0
        jsr     pinta
.t0:    CP4     <root,<dircl
        stz     <pagina
        stz     <fundo
        stz     <selv
        ldx     #LARG-1
.t:     lda     s_ini,x
        sta     TITULO,x
        dex
        bpl     .t
        lda     #$FF                    ; ignora botao que ja vem apertado do menu original
        sta     <prev
        ldx     #3                      ; saiu de um jogo pelo menu dele: volta para a pasta e o jogo. Ao ligar o console, comeca do inicio
.vo:    lda     VOLT,x
        cmp     s_fat,x
        bne     entra
        dex
        bpl     .vo
        stz     VOLT
        jsr     volpas
        bcc     lista

entra:  jsr     varre
        cmp     #0
        beq     lista
        lda     #low(e_pas)
        ldx     #high(e_pas)
        jsr     aviso
        lda     <new
        and     #$02                    ; II sobe; outro botao tenta de novo
        beq     entra
        lda     <fundo
        beq     entra
        jmp     sobe

lista:  jsr     tela
laco:   jsr     quadro
        lda     <new
        beq     .pq
        jmp     .bot
.pq:
        lda     <avt                    ; recado no titulo
        beq     .na
        dec     <avt
        bne     .na
        jsr     titulo
.na:    lda     <seg                    ; I, II, SELECT e RUN: toque ao soltar; segurando, a outra funcao
        beq     .cc
        lda     <pad
        and     <segb
        bne     .sg
        jsr     fimseg
        lda     <segb
        lsr     a
        bcs     .t1
        lsr     a
        bcs     .t2
        lsr     a
        bcs     .t4
        jmp     ultimo
.t1:    jmp     tocai
.t2:    jmp     tocaii
.t4:    jmp     opcoes
.sg:    inc     <seg
        lda     <seg
        cmp     #SEGURA
        bne     .sg2
        jsr     fimseg
        lda     <segb
        lsr     a
        bcs     .s1
        lsr     a
        bcs     .s2
        lsr     a
        bcs     .s4
        jmp     listarec
.s1:    jmp     favorita
.s2:    jmp     listafav
.s4:    jmp     teclado
.sg2:   cmp     #14
        bne     .cc
        stz     <avt
        lda     <segb
        cmp     #1
        beq     .d1
        cmp     #2
        beq     .d2
        cmp     #4
        beq     .d4
        lda     #low(s_seg8)
        ldx     #high(s_seg8)
        bra     .dd
.d1:    lda     <nent                   ; so jogo pode ser favorito
        beq     .cc
        lda     <isdir
        bne     .cc
        lda     #low(s_seg1)
        ldx     #high(s_seg1)
        bra     .dd
.d2:    lda     #low(s_seg2)
        ldx     #high(s_seg2)
        bra     .dd
.d4:    lda     #low(s_segu)
        ldx     #high(s_segu)
.dd:    jsr     titsub
.cc:
        jsr     capas
        jmp     laco
.bot:   lda     <seg                    ; outro botao desiste do que estava apertado
        beq     .b0
        jsr     fimseg
        lda     <new
        and     #$F0
        bne     .b1
        jmp     laco
.b0:    lda     <new
.b1:
        bit     #$10
        beq     .n1
        lda     <sel                    ; cima
        beq     .cp
        jsr     larga
        dec     <sel
        bra     .marca
.cp:    lda     <pagina                 ; primeira linha: pagina de cima
        beq     .l1
        dec     <pagina
        lda     #LIN-1
        sta     <selv
        jmp     lista
.n1:    bit     #$40
        beq     .n2
        lda     <sel                    ; baixo
        inc     a
        cmp     <nent
        bcs     .bp
        jsr     larga
        inc     <sel
.marca: lda     #1
        sta     <lsel
        lda     <sel
        sta     <li
        jsr     linha
        jsr     atual
.l1:    jmp     laco
.bp:    lda     <more                   ; ultima linha: pagina seguinte
        beq     .l1
        inc     <pagina
        jmp     lista
.n2:    bit     #$20
        beq     .n3
        lda     <more                   ; direita
        beq     .l1
        inc     <pagina
        jmp     lista
.n3:    bit     #$80
        beq     .n4
        lda     <pagina                 ; esquerda
        beq     .l1
        dec     <pagina
        jmp     lista
.n4:    tax                             ; um botao so: espera soltar ou segurar
        dec     a
        sta     <segb
        txa
        and     <segb
        bne     .lc
        stx     <segb
        lda     #1
        sta     <seg
.lc:    jmp     laco
tocaii: lda     <bmod                   ; II: do resultado para o teclado; das listas, para onde estava; senao, pasta de cima
        beq     .n5b
        cmp     #1
        bne     .n5c
        jmp     teclado
.n5c:   jmp     fimbus
.n5b:   lda     <fundo
        beq     .lc
        jmp     sobe
.lc:    jmp     laco
joga:   jsr     carrega                 ; abre mesmo o jogo escolhido
        stz     <regp
        lda     <bmod
        cmp     #2
        bcs     .lis
        jmp     abre
.lis:   jmp     abrelis
tocai:  lda     <nent                   ; I: abre
        beq     .lc
        jsr     carrega                 ; NOME, cl, size, isdir da linha escolhida
        lda     <isdir
        bne     .dir
        jmp     fichat
.lc:    jmp     laco
.dir:   jsr     desce
        jmp     entra
; entra na pasta que "carrega" acabou de ler
desce:  CP4     <cl,<dircl
        ldx     <fundo
        cpx     #NIVEIS
        bcs     .d2
        lda     <pagina
        sta     <p_pag,x
        lda     <sel
        sta     <p_sel,x
        jsr     ptit
        cly
.g:     lda     TITULO,y
        sta     [ptr],y
        iny
        cpy     #LARG
        bne     .g
.d2:    clx                             ; titulo novo = nome da pasta
.h:     lda     NOME,x
        beq     .hz
        sta     TITULO,x
        inx
        cpx     #LARG
        bne     .h
        lda     NOME,x
        beq     .hf
        lda     #L_RET
        sta     TITULO+LARG-1
        bra     .hf
.hz:    lda     #' '
.hy:    sta     TITULO,x
        inx
        cpx     #LARG
        bne     .hy
.hf:    inc     <fundo
        stz     <pagina
        stz     <selv
        rts

; abre as pastas, desde a raiz, ate a do jogo mais recente, e o escolhe. C=0: lista pronta. C=1: a pasta atual ainda tem de ser lida
volpas: lda     <dadok
        beq     .x0
        lda     #$FF
        sta     <mxl
        sta     <mxl+1
        sta     <lsv
        jsr     maiorr
        bcc     .x0
        jsr     loadrec
        bne     .x0
        stz     TAUX                    ; NORM = as pastas, da ultima para a primeira
        CP4     REG+64,<cl
.s:     ldx     #3                      ; chegou a raiz?
.s1:    lda     <cl,x
        cmp     <root,x
        bne     .s2
        dex
        bpl     .s1
        bra     .d
.x0:    sec
        rts
.s2:    lda     <cl
        ora     <cl+1
        ora     <cl+2
        ora     <cl+3
        beq     .d
        lda     TAUX
        cmp     #NIVEIS
        bcs     .x
        inc     TAUX
        asl     a
        asl     a
        tax
        cly
.s3:    lda     cl,y
        sta     NORM,x
        inx
        iny
        cpy     #4
        bne     .s3
        jsr     abrecl
        CP4     <lba,<sl
        jsr     lesec
        bne     .x
        lda     SECTOR+32               ; ".."
        cmp     #'.'
        bne     .x
        cmp     SECTOR+33
        bne     .x
        lda     SECTOR+58
        sta     <cl
        lda     SECTOR+59
        sta     <cl+1
        lda     SECTOR+52
        sta     <cl+2
        lda     SECTOR+53
        sta     <cl+3
        bra     .s
.x:     sec
        rts
.d:     jsr     varre
        cmp     #0
        bne     .x
        lda     TAUX
        beq     .j
        dec     TAUX
        dec     a
        asl     a
        asl     a
        tax
        cly
.d1:    lda     NORM,x
        sta     k0,y
        inx
        iny
        cpy     #4
        bne     .d1
        jsr     acit
        bcs     .f
        jsr     desce
        bra     .d
.j:     CP4     REG+56,<k0
        jsr     acit
.f:     lda     <sel                    ; nao achou (saiu do cartao): fica no comeco da lista
        sta     <selv
        clc
        rts
sobe:   ldx     <fundo                  ; volta a pasta de cima, na posicao em que estava
        dex
        stx     <fundo
        stz     <pagina
        stz     <selv
        cpx     #NIVEIS
        bcs     .s2
        lda     <p_pag,x
        sta     <pagina
        lda     <p_sel,x
        sta     <selv
        jsr     ptit
        cly
.g:     lda     [ptr],y
        sta     TITULO,y
        iny
        cpy     #LARG
        bne     .g
.s2:    CP4     <parcl,<dircl
        jmp     entra

ptit:   lda     #low(P_TIT)             ; ptr = P_TIT + 18*X
        sta     <ptr
        lda     #high(P_TIT)
        sta     <ptr+1
        cpx     #0
        beq     .x
        clc
.l:     lda     <ptr
        adc     #LARG
        sta     <ptr
        bcc     .c
        inc     <ptr+1
        clc
.c:     dex
        bne     .l
.x:     rts

; tira a marca da linha escolhida
larga:  stz     <lsel
        lda     <sel
        sta     <li
        jmp     linha

; esquece o botao segurado; devolve o titulo se o aviso estava la
fimseg: lda     <seg
        stz     <seg
        cmp     #14
        bcs     titulo
        rts
; titulo da lista
titulo: lda     #low(TITULO)
        ldx     #high(TITULO)
titsub: sta     <ptr
        stx     <ptr+1
        lda     #low(C_F)
        ldx     #high(C_F)
        jsr     conja
        lda     #5
        ldx     #1
        jsr     setpos
        cly
.t:     lda     [ptr],y
        jsr     putc
        iny
        cpy     #LARG
        bne     .t
        rts

; ------------------------------------------------ busca no cartao inteiro
; antes de sair da pasta: guarda onde estava
guarda: lda     <bmod
        bne     .x
        lda     <fundo
        sta     <b_fun
        lda     <pagina
        sta     <b_pag
        lda     <sel
        sta     <b_sel
        ldx     #LARG-1
.g:     lda     TITULO,x
        sta     TIT2,x
        dex
        bpl     .g
.x:     rts
; teclado com resultado ao vivo. Com 2 letras le o cartao uma vez (BASE) e guarda o que combina; dai em diante so filtra as fichas.
; A leitura continua enquanto a pessoa escreve: tecvar atende os botoes entre um setor e outro.
; fest: 0 pouco texto, 1 filtrando, 2 pronto, 3 precisa ler o cartao
procura:lda     #1                      ; ja pede a lista
        bra     tecl1
teclado:cla
tecl1:  sta     PEDE
        jsr     guarda
        lda     #1
        sta     <bmod
        stz     <est
        stz     <velha
        jsr     apabar
        lda     #low(s_busc)
        ldx     #high(s_busc)
        jsr     titsub
        jsr     limlis
        lda     #low(C_N)
        ldx     #high(C_N)
        jsr     conja
        lda     #2                      ; sem numero de pagina
        ldx     #24
        ldy     #7
        jsr     brancos
        lda     #27                     ; rodape do teclado
        ldx     #0
        jsr     setpos
        tia     g_rodb,VDC_DL,128
        lda     #0
        jsr     poemio
        lda     <blin                   ; as teclas
        pha
        lda     <bcol
        pha
        lda     #4
        sta     <blin
        stz     <bcol
        jsr     tecla
        dec     <blin
.k1:    lda     #8
        sta     <bcol
.k2:    jsr     tecla
        dec     <bcol
        bpl     .k2
        dec     <blin
        bpl     .k1
        pla
        sta     <bcol
        pla
        sta     <blin
        jsr     tecsel
        jsr     txtmud
tecloop:lda     #$F2                    ; II tambem repete, para apagar tudo
        sta     <repm
        jsr     quadro
        lda     #$F0
        sta     <repm
        lda     <new
        beq     .par
        jsr     teclas
        cmp     #3
        beq     .sai
        cmp     #2
        beq     .run
        stz     PEDE
        cmp     #1
        bne     tecloop
        jsr     txtmud
        bra     tecloop
.sai:   jmp     fimbus
.run:   lda     #1
        sta     PEDE
.par:   lda     FEST
        beq     .cur
        cmp     #1
        beq     .fil
        cmp     #2
        beq     .pro
.ler:   jsr     lecart
        cmp     #3
        beq     .sai
        jsr     txtmud
        bra     tecloop
.cur:   lda     PEDE                    ; uma letra so: le quando a pessoa pede
        bne     .ler
        bra     tecloop
.fil:   jsr     filtra
        bra     tecloop
.pro:   lda     PEDE
        beq     tecloop
        stz     PEDE
        jmp     mostra

; trata os botoes de <new. A = 0 nada, 1 mudou o texto, 2 RUN, 3 sair
teclas: lda     <new
        bit     #$F0
        beq     .bts
        pha
        jsr     tecnor
        pla
        bit     #$10
        beq     .m1
        dec     <blin
        bpl     .marca
        lda     #4
        sta     <blin
        bra     .marca
.m1:    bit     #$40
        beq     .m2
        inc     <blin
        lda     <blin
        cmp     #5
        bne     .marca
        stz     <blin
        bra     .marca
.m2:    tax
        lda     <blin                   ; "espaco" ocupa a linha toda
        cmp     #4
        beq     .marca
        txa
        bit     #$20
        beq     .m3
        inc     <bcol
        lda     <bcol
        cmp     #9
        bne     .marca
        stz     <bcol
        bra     .marca
.m3:    dec     <bcol
        bpl     .marca
        lda     #8
        sta     <bcol
.marca: jsr     tecsel
.nada:  lda     #0
        rts
.bts:   bit     #$01
        beq     .b2
        ldx     <bn                     ; I: escreve
        cpx     #MAXB
        bcs     .nada
        jsr     tecchr
        cmp     #' '                    ; sem espaco no comeco nem repetido
        bne     .bp
        cpx     #0
        beq     .nada
        ldy     BTXT-1,x
        cpy     #' '
        beq     .nada
.bp:    sta     BTXT,x
        inx
        stz     BTXT,x
        stx     <bn
.be:    jsr     escrito
        lda     #1
        rts
.b2:    bit     #$02
        beq     .b3
        ldx     <bn                     ; II: apaga; sem letras, sai
        beq     .sai
        dex
        stz     BTXT,x
        stx     <bn
        bra     .be
.b3:    bit     #$08
        beq     .nada
        lda     <bn
        beq     .nada
        lda     #2
        rts
.sai:   lda     <pad                    ; so um toque novo sai: segurar II para apagar nao fecha o teclado
        and     #$02
        beq     .nada
        lda     <rep
        cmp     #24
        bne     .nada
        lda     #3
        rts

; o texto mudou: da para filtrar o que ja foi lido?
txtmud: jsr     escrito
        lda     BVAL
        beq     .nov
        jsr     serve
        bcc     .nov
        lda     <cheio                  ; se nao coube tudo, mais letras pedem outra leitura
        cmp     #1
        bne     .fil
        lda     BTXT,x
        bne     .nov
.fil:   lda     #1
        sta     FEST
        stz     FIDX
        stz     FIDX+1
        stz     FN
        stz     FN+1
        ldx     #MAXB
.c:     lda     BTXT,x
        sta     CTXT,x
        dex
        bpl     .c
        rts
.nov:   clx                             ; duas letras, sem contar espacos?
        cly
.n:     lda     BTXT,x
        beq     .n2
        inx
        cmp     #' '
        beq     .n
        iny
        bra     .n
.n2:    lda     #0
        cpy     #2
        bcc     .p
        lda     #3
.p:     sta     FEST
        jsr     limcon
        jsr     limpan
        lda     FEST
        bne     .x
        DIZ     23,1,C_P,s_dic1
        DIZ     24,1,C_P,s_dic3
        DIZ     26,1,C_PF,s_dic2
.x:     rts
; C=1 se BASE e o comeco de BTXT; X = onde BASE acaba
serve:  clx
.l:     lda     BASE,x
        beq     .s
        cmp     BTXT,x
        bne     .n
        inx
        bra     .l
.s:     sec
        rts
.n:     clc
        rts
; limpa as duas linhas embaixo do teclado
limcon: jsr     limcn1
        lda     #21
        bra     limcl
limcn1: lda     #20
limcl:  pha
        lda     #low(C_N)
        ldx     #high(C_N)
        jsr     conja
        pla
        ldx     #1
        ldy     #LARG
        jmp     brancos

; le o cartao com o texto de agora. A = 3 se a pessoa saiu
lecart: ldx     #MAXB
.c:     lda     BTXT,x
        sta     BASE,x
        sta     CTXT,x
        dex
        bpl     .c
        stz     BVAL
        stz     TCOD
        lda     #$FF
        sta     VTOT
        sta     VTOT+1
        jsr     limcon
        jsr     limpan
        DIZ     21,1,C_F,s_lendo
        lda     #1
        jsr     varretudo
        cmp     #0
        bne     .x
        inc     BVAL
.x:     lda     TCOD
        rts

; entre dois setores: um quadro novo? le o controle sem esperar. C=1 para parar a leitura
tecvar: lda     $0000
        and     #$20
        bne     .qd
        clc
        rts
.qd:        lda     <ptr
        pha
        lda     <ptr+1
        pha
        lda     #$F2
        sta     <repm
        jsr     quadle
        lda     #$F0
        sta     <repm
        lda     <new
        beq     .sem
        jsr     teclas
        cmp     #2
        beq     .run
        stz     PEDE
        cmp     #0
        beq     .ok
        sta     TCOD
        cmp     #3
        beq     .par
        jsr     serve                   ; mais letras: a leitura continua valendo
        bcc     .par
        stz     TCOD
        jsr     limcn1                  ; os nomes de antes ja nao servem
        jsr     limpan
        lda     #$FF
        sta     VTOT
        sta     VTOT+1
        bra     .ok
.par:   pla
        pla
        sec
        rts
.run:   lda     #1
        sta     PEDE
        bra     .ok
.sem:   lda     <total                  ; achou mais?
        ora     <total+1
        beq     .ok
        lda     <total
        cmp     VTOT
        bne     .mu
        lda     <total+1
        cmp     VTOT+1
        beq     .ok
.mu:    jsr     serve                   ; so mostra se o texto ainda e o da leitura
        bcc     .ok
        lda     BTXT,x
        bne     .ok
        lda     <total
        sta     VTOT
        sta     FN
        lda     <total+1
        sta     VTOT+1
        sta     FN+1
        ldx     #5
.o:     lda     ORD,x
        sta     FPRI,x
        dex
        bpl     .o
        jsr     conta1
        jsr     nomes
.ok:    pla
        sta     <ptr+1
        pla
        sta     <ptr
        clc
        rts

; confere mais 12 fichas; os que combinam ganham o bit 7 em ORD
filtra: lda     #12
        sta     FBAT
.l:     lda     FIDX
        cmp     <total
        bne     .um
        lda     FIDX+1
        cmp     <total+1
        bne     .um
        lda     #2
        sta     FEST
        jsr     limcon
        jsr     conta1
        jmp     nomes
.um:    lda     FIDX
        ldx     FIDX+1
        jsr     pord
        lda     [ptr]
        sta     <fi
        ldy     #1
        lda     [ptr],y
        and     #$7F
        sta     <fi+1
        jsr     ficha
        st0     #1
        sta     VDC_DL
        stx     VDC_DH
        st0     #2
        clx
.n:     lda     VDC_DL
        sta     NOME,x
        inx
        lda     VDC_DH
        sta     NOME,x
        inx
        cpx     #56
        bne     .n
        stz     NOME+55
        jsr     casa
        lda     <fi+1
        bcc     .g
        ldx     FN+1
        bne     .h
        ldx     FN
        cpx     #3
        bcs     .h
        pha
        txa
        asl     a
        tax
        lda     <fi
        sta     FPRI,x
        pla
        sta     FPRI+1,x
.h:     inc     FN
        bne     .h2
        inc     FN+1
.h2:    ora     #$80
.g:     ldy     #1
        sta     [ptr],y
        inc     FIDX
        bne     .p
        inc     FIDX+1
.p:     dec     FBAT
        beq     .z
        jmp     .l
.z:     rts

; quantos: "12 jogos", na linha 20
conta1: jsr     limcn1
        lda     #20
        ldx     #1
        jsr     setpos
        lda     FN
        sta     <num
        ora     FN+1
        bne     .t
        lda     #low(s_nenh)
        ldx     #high(s_nenh)
        jmp     puts
.t:     lda     FN+1
        sta     <num+1
        jsr     decimal
        lda     FN+1
        bne     .pl
        lda     FN
        cmp     #1
        bne     .pl
        lda     #low(s_jogo)
        ldx     #high(s_jogo)
        jmp     puts
.pl:    lda     #low(s_jogs)
        ldx     #high(s_jogs)
        jsr     puts
        lda     FEST                    ; nao coube tudo
        cmp     #2
        bne     .x
        lda     <cheio
        cmp     #1
        bne     .x
        lda     #low(s_oum)
        ldx     #high(s_oum)
        jmp     puts
.x:     rts

; os tres primeiros nomes, no painel
nomes:  lda     #low(C_P)
        ldx     #high(C_P)
        jsr     conja
        stz     FBAT
.l:     lda     FBAT
        asl     a
        tay
        ldx     FN+1
        bne     .t
        lda     FBAT
        cmp     FN
        bcs     .vaz
.t:     lda     FPRI,y
        sta     <fi
        lda     FPRI+1,y
        sta     <fi+1
        jsr     ficha
        st0     #1
        sta     VDC_DL
        stx     VDC_DH
        st0     #2
        clx
.n:     lda     VDC_DL
        sta     LB,x
        inx
        lda     VDC_DH
        sta     LB,x
        inx
        cpx     #32
        bne     .n
        bra     .esc
.vaz:   stz     LB
.esc:   lda     FBAT
        clc
        adc     #23
        ldx     #1
        jsr     setpos
        clx
.w:     lda     LB,x
        beq     .esp
        cpx     #29                     ; ultima letra: cabe o resto?
        bne     .w1
        ldy     LB+30
        beq     .w1
        lda     #L_RET
.w1:    jsr     putc
        inx
        cpx     #30
        bne     .w
        bra     .px
.esp:   lda     #' '
        jsr     putc
        inx
        cpx     #30
        bne     .esp
.px:    inc     FBAT
        lda     FBAT
        cmp     #3
        bne     .l
        lda     #26
        ldx     #1
        ldy     #30
        jmp     brancos

; RUN: a lista com o que combinou. Tira de ORD o que nao tem o bit 7
mostra: lda     FN
        ora     FN+1
        bne     .tem0
        lda     #low(e_nen)
        ldx     #high(e_nen)
        ldy     <cheio
        beq     .av
        lda     #low(e_ped)
        ldx     #high(e_ped)
.av:    jsr     aviso
        jmp     teclado
.tem0:  stz     <ptr
        stz     <dst
        lda     #high(ORD)
        sta     <ptr+1
        sta     <dst+1
        lda     <total
        sta     <num
        lda     <total+1
        sta     <num+1
.c:     ldy     #1
        lda     [ptr],y
        bpl     .pu
        and     #$7F
        sta     [dst],y
        lda     [ptr]
        sta     [dst]
        lda     <dst
        clc
        adc     #2
        sta     <dst
        bcc     .pu
        inc     <dst+1
.pu:    lda     <ptr
        clc
        adc     #2
        sta     <ptr
        bcc     .d
        inc     <ptr+1
.d:     lda     <num
        bne     .d2
        dec     <num+1
.d2:    dec     <num
        lda     <num
        ora     <num+1
        bne     .c
        lda     FN
        sta     <total
        lda     FN+1
        sta     <total+1
        ldx     #MAXB                   ; as fichas agora valem para este texto
.b:     lda     BTXT,x
        sta     BASE,x
        dex
        bpl     .b
        lda     <cheio
        beq     .mos
        cmp     #1
        bne     .def
        lda     #low(e_mui)
        ldx     #high(e_mui)
        bra     .av2
.def:   lda     #low(e_ped)
        ldx     #high(e_ped)
.av2:   jsr     aviso
.mos:   ldx     #LARG-1                 ; titulo: Busca: TEXTO
.t:     lda     #' '
        cpx     #7
        bcs     .t2
        lda     s_bus2,x
.t2:    sta     TITULO,x
        dex
        bpl     .t
        clx
.t3:    lda     BTXT,x
        beq     .t4
        sta     TITULO+7,x
        inx
        cpx     #LARG-7
        bne     .t3
        lda     BTXT,x
        beq     .t4
        lda     #L_RET
        sta     TITULO+LARG-1
.t4:    jsr     rodlis
        stz     <pagina
        stz     <selv
        jmp     lista

; volta a lista de antes
fimbus: stz     <bmod
        lda     <b_fun
        sta     <fundo
        lda     <b_pag
        sta     <pagina
        lda     <b_sel
        sta     <selv
        ldx     #LARG-1
.g:     lda     TIT2,x
        sta     TITULO,x
        dex
        bpl     .g
        jsr     rodlis
        jmp     entra
; rodape da lista
rodlis: lda     #27
        ldx     #0
        jsr     setpos
        tia     g_rodl,VDC_DL,128
        rts

; letra da tecla escolhida
tecchr: lda     <blin
        cmp     #4
        beq     .e
        asl     a
        asl     a
        asl     a
        clc
        adc     <blin
        adc     <bcol
        tay
        lda     s_tec,y
        rts
.e:     lda     #' '
        rts
; escreve a tecla: normal, ou marcada com a barra atras
tecnor: jsr     apabar
tecla:  lda     #low(C_N)
        ldx     #high(C_N)
        bra     tecp
tecsel: jsr     apabar
        lda     <blin                   ; y = 142 + 16*linha
        asl     a
        asl     a
        asl     a
        asl     a
        clc
        adc     #142
        sta     TELAB
        sta     TELAB+8
        sta     TELAB+16
        lda     #$01
        sta     TELAB+5
        sta     TELAB+13
        sta     TELAB+21
        lda     <blin
        cmp     #4
        beq     .e
        lda     <bcol                   ; x = 38 + 16*coluna
        asl     a
        asl     a
        asl     a
        asl     a
        clc
        adc     #38
        sta     TELAB+2
        lda     #$EC
        sta     TELAB+4
        stz     TELAB+8
        stz     TELAB+16
        bra     .m
.e:     lda     #$01                    ; "espaco": barra de tres pedacos
        sta     TELAB+7
        sta     TELAB+15
        sta     TELAB+23
        lda     #36
        sta     TELAB+2
        lda     #56
        sta     TELAB+10
        lda     #74
        sta     TELAB+18
        lda     #$E0
        sta     TELAB+4
        lda     #$E4
        sta     TELAB+12
        lda     #$E8
        sta     TELAB+20
.m:     jsr     mandab
        lda     #low(C_S)
        ldx     #high(C_S)
tecp:   jsr     conja
        lda     <blin
        asl     a
        clc
        adc     #10
        tay
        lda     <blin
        cmp     #4
        beq     .e
        lda     <bcol
        asl     a
        inc     a
        tax
        tya
        jsr     setpos
        jsr     tecchr
        jmp     putc
.e:     tya
        ldx     #1
        jsr     setpos
        lda     #low(s_esp)
        ldx     #high(s_esp)
        jmp     puts
; o que ja foi escrito, com o cursor
escrito:lda     #low(C_N)
        ldx     #high(C_N)
        jsr     conja
        lda     #7
        ldx     #1
        ldy     #LARG
        jsr     brancos
        lda     #7
        ldx     #1
        jsr     setpos
        lda     #low(BTXT)
        ldx     #high(BTXT)
        jsr     puts
        lda     #'_'
        jmp     putc
; limpa o lugar da lista
limlis: lda     #low(C_N)
        ldx     #high(C_N)
        jsr     conja
        lda     #7
        sta     <li
.l:     lda     <li
        ldx     #1
        ldy     #LARG
        jsr     brancos
        inc     <li
        lda     <li
        cmp     #22
        bne     .l
        rts

telabus:jsr     apabar
        jsr     limlis
        jsr     semrod
        jsr     limpan
        DIZ     7,1,C_N,s_proc
        DIZ     25,1,C_P,s_para
        rts
; A = 1 busca o texto, 2 procura o jogo de REG. Volta $5A se o usuario parou com II
varretudo:
        stz     BVAL
        sta     <varr
        stz     <achou
        stz     <cheio
        stz     <ipas
        stz     <item
        stz     <item+1
        stz     <total
        stz     <total+1
        stz     <ndirs
        stz     <ndirs+1
        lda     #1
        sta     <npas
        sta     <isdir
        ldx     #63                     ; ficha da raiz
.r:     stz     NOME,x
        dex
        bpl     .r
        ldx     #LARG-1
.r2:    lda     s_ini,x
        sta     NOME,x
        dex
        bpl     .r2
        stz     <ptr                    ; entrada de mentira, com o cluster da raiz
        lda     #high(SECTOR)
        sta     <ptr+1
        lda     <root
        sta     SECTOR+26
        lda     <root+1
        sta     SECTOR+27
        lda     <root+2
        sta     SECTOR+20
        lda     <root+3
        sta     SECTOR+21
        lda     #$FF
        sta     <fi
        lda     #1
        sta     <fi+1
        jsr     poefi
.pas:   lda     <ipas
        jsr     lepas
        lda     <ipas                   ; 0 = raiz: la se escondem o menu e a pasta das capas
        sta     <fundo
        lda     <varr
        cmp     #1
        beq     .vai
        jsr     quadro
        lda     <new
        and     #$02
        bne     .par
.vai:   jsr     varcl
        cmp     #0
        beq     .ok
        cmp     #$5A
        beq     .par
        lda     #2                      ; uma pasta com defeito nao impede as outras
        sta     <cheio
.ok:    lda     <achou
        bne     .fv
        inc     <ipas
        lda     <ipas
        cmp     <npas
        bne     .pas
.fv:    stz     <varr
        lda     #0
        rts
.par:   stz     <varr
        lda     #$5A
        rts
; ficha da pasta numero A: nome em LB (18 letras), cluster em cl
lepas:  eor     #$FF
        sta     <fi
        lda     #1
        sta     <fi+1
        jsr     ficha
        pha
        st0     #1
        sta     VDC_DL
        stx     VDC_DH
        st0     #2
        clx
.n:     lda     VDC_DL
        sta     LB,x
        inx
        lda     VDC_DH
        sta     LB,x
        inx
        cpx     #LARG
        bne     .n
        pla                             ; as fichas comecam em multiplo de 32
        clc
        adc     #28
        st0     #1
        sta     VDC_DL
        pha
        jsr     ficha
        pla
        stx     VDC_DH
        st0     #2
        clx
.c:     lda     VDC_DL
        sta     <cl,x
        lda     VDC_DH
        sta     <cl+1,x
        inx
        inx
        cpx     #4
        bne     .c
        rts

; C=1 se NOME tem todas as palavras de BTXT. So contam letras e numeros: RTYPE acha "R-Type"
casa:   clx
        cly
.n:     lda     NOME,x
        beq     .nf
        MAI
        cmp     #'0'
        bcc     .p
        cmp     #'9'+1
        bcc     .g
        cmp     #'A'
        bcc     .p
        cmp     #'Z'+1
        bcs     .p
.g:     sta     NORM,y
        iny
.p:     inx
        cpx     #55
        bne     .n
.nf:    cla
        sta     NORM,y
        clx
.w:     lda     CTXT,x
        beq     .sim
        cmp     #' '
        bne     .w1
        inx
        bra     .w
.w1:    stx     <bw
        stz     <bi
.s:     ldx     <bw
        ldy     <bi
        lda     NORM,y
        beq     .nao
.c:     lda     CTXT,x
        beq     .w
        cmp     #' '
        beq     .w
        cmp     NORM,y
        bne     .d
        inx
        iny
        bra     .c
.d:     inc     <bi
        bra     .s
.sim:   sec
        rts
.nao:   clc
        rts

; ------------------------------------------------ desenho
graf:   st0     #0                      ; blocos fixos
        st1     #low(VAZIO*16)
        st2     #high(VAZIO*16)
        st0     #2
        tia     g_bloc,VDC_DL,G_BL1
        st0     #0
        st1     #$00
        st2     #$3A
        st0     #2
        tia     g_bloc+G_BL1,VDC_DL,G_BL2
        st0     #0
        st1     #low(V_MOVEL)
        st2     #high(V_MOVEL)
        st0     #2
        tia     g_mov,VDC_DL,896
        st0     #0
        st1     #$00
        st2     #$10                    ; letras: bloco $100
        st0     #2
        stz     <t0                     ; 0 normal, 1 metade de cima, 2 metade de baixo, 3 painel
.cj:    lda     #low(g_let)
        sta     <ptr
        lda     #high(g_let)
        sta     <ptr+1
        ldx     #112
.ch:    cly
.pl:    jsr     .linh
        pha
        cpx     #112-(L_PASTA-32)       ; os icones de pasta e de favorito usam a cor 2
        beq     .ico
        cpx     #112-(L_FAV-32)
        bne     .nor
.ico:
        lda     <t0
        cmp     #3
        beq     .nor
        st1     #0
        pla
        sta     VDC_DH
        bra     .prox
.nor:   lda     <t0
        cmp     #3
        beq     .pai
        pla
        sta     VDC_DL
        st2     #0
        bra     .prox
.pai:   pla                             ; fundo = cor 1, letra = cor 2
        pha
        eor     #$FF
        sta     VDC_DL
        pla
        sta     VDC_DH
.prox:  iny
        cpy     #8
        bne     .pl
        st1     #0
        ldy     #8
.z:     st2     #0
        dey
        bne     .z
        clc
        lda     <ptr
        adc     #8
        sta     <ptr
        bcc     .nc
        inc     <ptr+1
.nc:    dex
        bne     .ch
        inc     <t0
        lda     <t0
        cmp     #4
        bne     .cj
        lda     #3                      ; mapa e cores no banco 3
        tam     #5
        st0     #0
        st1     #0
        st2     #0
        st0     #2
        tia     g_mapa,VDC_DL,2048
        lda     #$FF
        sta     <miolo
        rts
; linha Y da letra em [ptr], conforme o conjunto t0
.linh:  lda     <t0
        beq     .dir
        cmp     #3
        beq     .dir
        cmp     #2
        beq     .bai
        tya                             ; metade de cima desce 4 linhas
        sec
        sbc     #4
        bcc     .nul
        bra     .ind
.bai:   tya
        clc
        adc     #4
        cmp     #8
        bcs     .nul
.ind:   phy
        tay
        lda     [ptr],y
        ply
        rts
.dir:   lda     [ptr],y
        rts
.nul:   cla
        rts

; cores do tema: 7 paletas de fundo e 1 da camada movel
pinta:  lda     $0000
.w:     lda     $0000
        and     #$20
        beq     .w
        stz     $0402
        stz     $0403
        lda     <tema
        beq     .a
        cmp     #1
        beq     .b
        tia     g_cor+512,$0404,224
        jsr     .mov
        tia     g_cor+736,$0404,32
        rts
.a:     tia     g_cor,$0404,224
        jsr     .mov
        tia     g_cor+224,$0404,32
        rts
.b:     tia     g_cor+256,$0404,224
        jsr     .mov
        tia     g_cor+480,$0404,32
        rts
.mov:   stz     $0402                   ; cores da camada movel comecam em 256
        lda     #1
        sta     $0403
        rts

; esconde a barra de selecao
apabar: clx
.l:     stz     TELAB,x
        inx
        cpx     #64
        bne     .l
; manda a tabela da camada movel
mandab: st0     #0
        st1     #low(V_TAB)
        st2     #high(V_TAB)
        st0     #2
        tia     TELAB,VDC_DL,64
        ldx     #112                    ; as outras 56 ficam em 0
.z:     st1     #0
        st2     #0
        st1     #0
        st2     #0
        dex
        bne     .z
        st0     #$13
        st1     #low(V_TAB)
        st2     #high(V_TAB)
        rts

; poe a barra na linha <sel
poebar: lda     <sel                    ; y = 118 + 12*linha
        asl     a
        clc
        adc     <sel
        asl     a
        asl     a
        adc     #118
poebar2:sta     <t1
        clx
        cly
.l:     lda     <t1
        sta     TELAB,x
        stz     TELAB+1,x
        lda     .px,y
        sta     TELAB+2,x
        stz     TELAB+3,x
        lda     .pt,y
        sta     TELAB+4,x
        lda     #$01
        sta     TELAB+5,x
        stz     TELAB+6,x               ; atras das letras, paleta 0
        lda     #$01                    ; 32 de largura
        sta     TELAB+7,x
        txa
        clc
        adc     #8
        tax
        iny
        cpy     #5
        bne     .l
        jmp     mandab
.px:    db      36,68,100,132,164
.pt:    db      $E0,$E4,$E4,$E4,$E8

; conjunto de letras: A = baixo, X = alto
conja:  sta     <conj
        stx     <conj+1
        rts

; A = linha, X = coluna, Y = quantos espacos no conjunto atual
brancos:phy
        jsr     setpos
        ply
.l:     lda     #' '
        jsr     putc
        dey
        bne     .l
        rts

; tela inteira da pagina atual
tela:   lda     <selv
        sta     <sel
        stz     <selv
        jsr     titulo
        ; quantas paginas: np = (total+9)/10
        clc
        lda     <total
        adc     #LIN-1
        sta     <num
        lda     <total+1
        adc     #0
        sta     <num+1
        stz     <np
.dv:    sec
        lda     <num
        sbc     #LIN
        sta     <num
        lda     <num+1
        sbc     #0
        sta     <num+1
        bcc     .df
        inc     <np
        bra     .dv
.df:    lda     <np
        bne     .d1
        inc     <np
.d1:    stz     <more
        lda     <pagina
        inc     a
        cmp     <np
        bcs     .d2
        inc     <more
.d2:    jsr     placa
        ; quantas linhas nesta pagina
        jsr     baseit
        sec
        lda     <total
        sbc     <item
        sta     <num
        lda     <total+1
        sbc     <item+1
        bne     .ch
        lda     <num
        cmp     #LIN
        bcc     .me
.ch:    lda     #LIN
.me:    sta     <nent
        stz     <li
.l:     stz     <lsel
        lda     <li
        cmp     <sel
        bne     .ns
        lda     <nent
        beq     .ns
        inc     <lsel
.ns:    jsr     linha
        inc     <li
        lda     <li
        cmp     #LIN
        bne     .l
        ; "II volta" so aparece fora da raiz ou no resultado da busca
        lda     #27
        jsr     .rod
        lda     #28
        jsr     .rod
        lda     <nent
        beq     .va
        jmp     atual
.va:    stz     <est
        jsr     apabar
        jsr     limpan
        DIZ     7,1,C_N,s_vazia
        lda     #1
        jmp     poemio
.rod:   pha
        ldx     #19
        jsr     setpos
        pla
        ldx     #0
        cmp     #27
        beq     .r0
        ldx     #64
.r0:    ldy     #8
.r1:    lda     <fundo
        ora     <bmod
        beq     .r2
        lda     g_rodl+38,x
        sta     VDC_DL
        lda     g_rodl+39,x
        sta     VDC_DH
        bra     .r3
.r2:    st1     #low(VAZIO)
        st2     #high(VAZIO)
.r3:    inx
        inx
        dey
        bne     .r1
        rts

; placa da pagina, alinhada a direita: <3/20>
placa:  lda     #low(C_N)
        ldx     #high(C_N)
        jsr     conja
        ldy     #0
        lda     <np
        cmp     #10
        bcs     .p1
        iny
.p1:    lda     <pagina
        inc     a
        cmp     #10
        bcs     .p2
        iny
.p2:    phy
        lda     #2
        ldx     #24
        jsr     setpos
        ply
        beq     .p4
.p3:    lda     #' '
        jsr     putc
        dey
        bne     .p3
.p4:    lda     <pagina
        beq     .p5
        lda     #L_ESQ
        bra     .p6
.p5:    lda     #' '
.p6:    jsr     putc
        lda     <pagina
        inc     a
        sta     <num
        stz     <num+1
        jsr     decimal
        lda     #'/'
        jsr     putc
        lda     <np
        sta     <num
        stz     <num+1
        jsr     decimal
        lda     <more
        beq     .p7
        lda     #L_DIR
        bra     .p8
.p7:    lda     #' '
.p8:    jmp     putc

; item = pagina*10
baseit: stz     <item+1
        lda     <pagina
        asl     a
        rol     <item+1
        sta     <item
        asl     a
        sta     <t0
        lda     <item+1
        rol     a
        sta     <t1
        asl     <t0
        rol     <t1
        clc
        lda     <item
        adc     <t0
        sta     <item
        lda     <item+1
        adc     <t1
        sta     <item+1
        rts

; le a ficha da linha A desta pagina: NOME, isdir, cl, size
carrega:lda     <sel
carreg2:pha
        jsr     baseit
        pla
        clc
        adc     <item
        sta     <item
        lda     <item+1
        adc     #0
        sta     <item+1
        tax
        lda     <item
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
.n:     lda     VDC_DL
        sta     NOME,x
        inx
        lda     VDC_DH
        sta     NOME,x
        inx
        cpx     #56
        bne     .n
        lda     NOME+55
        sta     <isdir
        stz     NOME+55
        clx
.c:     lda     VDC_DL
        sta     <cl,x
        lda     VDC_DH
        sta     <cl+1,x
        inx
        inx
        cpx     #4
        bne     .c
        clx
.t:     lda     VDC_DL
        sta     <size,x
        lda     VDC_DH
        sta     <size+1,x
        inx
        inx
        cpx     #4
        bne     .t
        lda     <bmod                   ; resultado da busca: o ultimo byte do tamanho e o numero da pasta
        beq     .x
        lda     <size+3
        sta     <ipas
        stz     <size+3
.x:     rts

; escreve a linha <li da lista; <lsel = 1 se escolhida
linha:  clx
        lda     #' '
.b:     sta     LB,x
        inx
        cpx     #LARG
        bne     .b
        lda     <li
        cmp     <nent
        bcs     .poe
        jsr     carreg2
        clx
        lda     <isdir
        bne     .pa
        lda     <nfav
        beq     .c0
        jsr     ehfav
        bcc     .c0
        clx
        lda     #L_FAV
        bra     .pf
.pa:    lda     #L_PASTA
.pf:    sta     LB
        inx
        bra     .c
.c0:    clx
.c:     cly
.l:     lda     NOME,y
        beq     .poe
        sta     LB,x
        iny
        inx
        cpx     #LARG
        bne     .l
        lda     NOME,y                  ; nao coube
        beq     .poe
        lda     #L_RET
        sta     LB+LARG-1
.poe:   ldx     #high(C_N)
        lda     <lsel
        beq     .k
        ldx     #high(C_S)
.k:     stx     <conj+1
        stz     <conj
        lda     <li
        lsr     a
        bcs     .imp
        ldy     <li
        lda     .lt,y
        bra     .esc
.imp:   lda     #$70                    ; linhas impares: letras partidas em dois blocos
        sta     <conj
        ldy     <li
        lda     .lt,y
        jsr     .esc
        lda     #$E0
        sta     <conj
        ldy     <li
        lda     .lt,y
        inc     a
.esc:   ldx     #1
        jsr     setpos
        clx
.w:     lda     LB,x
        jsr     putc
        inx
        cpx     #LARG
        bne     .w
        rts
.lt:    db      7,8,10,11,13,14,16,17,19,20

; painel, cartucho e barra do item escolhido
atual:  jsr     carrega
        lda     <bmod
        beq     .nb
        CP4     <cl,<parsv              ; nome da pasta do jogo em LB
        lda     <ipas
        jsr     lepas
        stz     LB+LARG
        CP4     <parsv,<cl
.nb:
        jsr     poebar
        jsr     limpan
        lda     #low(C_P)
        ldx     #high(C_P)
        jsr     conja
        lda     #23
        ldx     #1
        jsr     setpos
        clx
.a:     lda     NOME,x
        beq     .f
        jsr     putc
        inx
        cpx     #30
        bne     .a
        phx
        lda     #24
        ldx     #1
        jsr     setpos
        plx
        lda     NOME,x                  ; a segunda linha nao comeca com espaco
        cmp     #' '
        bne     .b
        inx
.b:     lda     NOME,x
        beq     .f
        jsr     putc
        inx
        cpx     #55
        bne     .b
        lda     #L_RET
        jsr     putc
.f:     lda     #low(C_PF)
        ldx     #high(C_PF)
        jsr     conja
        lda     #25                     ; tamanho logo abaixo do nome; desce se o nome tem duas linhas
        ldx     NOME+30
        beq     .g
        inc     a
.g:     ldx     #1
        jsr     setpos
        lda     <isdir
        beq     .arq
        lda     #low(s_pasta)
        ldx     #high(s_pasta)
        jsr     puts
        stz     <est
        lda     #1
        bra     poemio
.arq:   lda     <size+1                 ; tamanho em KB
        sta     <num
        lda     <size+2
        lsr     a
        ror     <num
        lsr     a
        ror     <num
        sta     <num+1
        lda     <size+3
        asl     a
        asl     a
        asl     a
        asl     a
        asl     a
        asl     a
        ora     <num+1
        sta     <num+1
        jsr     decimal
        lda     #low(s_kb)
        ldx     #high(s_kb)
        jsr     puts
        lda     <bmod
        beq     .scap
        lda     #low(s_em)              ; na busca, diz em que pasta o jogo esta
        ldx     #high(s_em)
        jsr     puts
        lda     #low(LB)
        ldx     #high(LB)
        jsr     trad                    ; "Inicio" guardado no outro idioma
        lda     #low(LB)
        ldx     #high(LB)
        jsr     puts
.scap:  lda     <capok                  ; a capa vem depois, se ficar parado neste jogo
        beq     .sem
        lda     #1
        sta     <est
        lda     <miolo
        cmp     #2
        bne     .sem
        lda     <velha                  ; no primeiro passo a capa anterior ainda fica, para nao piscar
        bne     .sem
        inc     <velha
        rts
.sem:   lda     #0
; miolo do cartucho: 0 jogo, 1 pasta (2 = capa, posta por poecap)
poemio: cmp     <miolo
        beq     .x
        sta     <miolo
        lda     #low(g_mio)
        sta     <ptr
        lda     #high(g_mio)
        sta     <ptr+1
        lda     <miolo
        beq     .j
        clc
        lda     <ptr
        adc     #200
        sta     <ptr
        bcc     .j
        inc     <ptr+1
.j:     lda     #10
        sta     <cnt
.l:     lda     <cnt
        ldx     #20
        jsr     setpos
        cly
.c:     lda     [ptr],y
        sta     VDC_DL
        iny
        lda     [ptr],y
        sta     VDC_DH
        iny
        cpy     #20
        bne     .c
        clc
        lda     <ptr
        adc     #20
        sta     <ptr
        bcc     .n
        inc     <ptr+1
.n:     inc     <cnt
        lda     <cnt
        cmp     #20
        bne     .l
.x:     rts

; ------------------------------------------------ capas
; acha CAPAS.DAT na pasta do menu no cartao; sem ele, o menu funciona igual, so sem capas
achacap:stz     <capok
        stz     <est
        stz     <velha
        stz     <buf
        jsr     raizcl
        lda     #low(s_dirc)
        ldx     #high(s_dirc)
        ldy     #$10
        jsr     acha11
        bne     .x0
        lda     FARQ
        ldx     FARQ+1
        ldy     #0
        jsr     acha11
        bne     .x0
        CP4     <cl,<capa1
        cla
        clx
        jsr     capsec
        bne     .x0
        bra     .x2
.x0:    rts
.x2:
        ldx     #15
.m:     lda     SECTOR,x
        cmp     s_marca,x
        bne     .x
        dex
        bpl     .m
        lda     SECTOR+19
        bne     .x
        lda     SECTOR+18
        beq     .x
        cmp     #129
        bcs     .x
        inc     a
        inc     a
        sta     <capn
        lda     SECTOR+20
        sta     <capt
        lda     SECTOR+21
        sta     <capt+1
        lda     <capt                   ; arquivo inteiro? tamanho = (capn + 7*capas) * 512
        sta     <num
        lda     <capt+1
        sta     <num+1
        ldx     #3
.s:     asl     <num
        rol     <num+1
        dex
        bne     .s
        sec
        lda     <num
        sbc     <capt
        sta     <num
        lda     <num+1
        sbc     <capt+1
        sta     <num+1
        clc
        lda     <num
        adc     <capn
        sta     <num
        bcc     .v
        inc     <num+1
.v:     lda     <tamc
        bne     .x
        asl     <num
        rol     <num+1
        cla
        rol     a
        cmp     <tamc+3
        bne     .x
        lda     <num
        cmp     <tamc+1
        bne     .x
        lda     <num+1
        cmp     <tamc+2
        bne     .x
        inc     <capok
.x:     rts

; le em SECTOR o setor A,X do CAPAS.DAT, seguindo a FAT. A/Z=0 ok
capsec: sta     <skip
        stx     <skip+1
        CP4     <capa1,<cl
        jsr     arqpos
        bne     .x
        jmp     lesec
.x:     rts
; sl = setor <skip do arquivo que comeca em <cl. Z=1 ok
arqpos:
.l:     sec
        lda     <skip
        sbc     <spc
        tay
        lda     <skip+1
        sbc     #0
        bcc     .a
        sta     <skip+1
        sty     <skip
        jsr     proxcl
        beq     .l
        rts
.a:     jsr     abrecl
        clc
        lda     <lba
        adc     <skip
        sta     <sl
        clx
.c:     inx
        lda     <lba,x
        adc     #0
        sta     <sl,x
        txa                             ; nao mexe no vai-um
        eor     #3
        bne     .c
        rts

; acha o SALVOS2.DAT (SAL2) e o SALVOS.DAT (SALC): primeiro bloco e quantas vagas cada um tem
estini: lda     #low(s_arqw)
        ldx     #high(s_arqw)
        jsr     .um
        ldx     #5
.k:     lda     SALC,x
        sta     SAL2,x
        dex
        bpl     .k
        lda     #low(s_arqv)
        ldx     #high(s_arqv)
.um:    sta     ESTL                    ; nome (acha11 usa num)
        stx     ESTL+1
        stz     SALN
        stz     SALN+1
        jsr     raizcl
        lda     #low(s_dirc)
        ldx     #high(s_dirc)
        ldy     #$10
        jsr     acha11
        bne     .x
        lda     ESTL
        ldx     ESTL+1
        ldy     #0
        jsr     acha11
        bne     .x
        CP4     <cl,SALC
        lda     <tamc+3                 ; tamanho / 192 KB
        cmp     #16
        bcs     .x
.d:     sec
        lda     <tamc+2
        sbc     #3
        tax
        lda     <tamc+3
        sbc     #0
        bcc     .x
        stx     <tamc+2
        sta     <tamc+3
        inc     SALN
        bne     .d
        inc     SALN+1
        bra     .d
.x:     rts
; o jogo NOME tem save state? ESTS = 1, ESTL = primeiro bloco da vaga; THDR, TSEC e ESTZ da ficha. ESTS = 0: nao
; O jogo esta em <cl
estacha:ldx     #3
.g:     lda     <cl,x
        sta     GCL,x
        dex
        bpl     .g
        stz     ESTS
        lda     SALN
        ora     SALN+1
        bne     .s
.x0:    rts
.s:
        lda     <spc                    ; a tabela da rotina tem 44 lugares
        cmp     #8
        bcc     .x0
        jsr     esttro
        jsr     trpacha
        bne     .v0
        jsr     estvar
.v0:    php
        jsr     esttro
        plp
        bne     .x0
        lda     SECTOR+17               ; vaga $FFFF: jogo que so este menu em diante sabe guardar; a de verdade esta em 24
        inc     a
        bne     .v1
        lda     SECTOR+24
        sta     SECTOR+16
        lda     SECTOR+25
        sta     SECTOR+17
.v1:
        CP4     SECTOR+20,ESTD
        lda     SECTOR+18
        sta     ESTZ
        lda     SECTOR+19
        sta     ESTZ+1
        lda     SECTOR+16
        sta     <num
        sec                             ; vaga 384 ou mais: SALVOS2.DAT
        sbc     #$80
        tay
        lda     SECTOR+17
        sta     <num+1
        sbc     #1
        clx
        bcc     .pri
        sty     <num
        sta     <num+1
        ldx     #SAL2-SALC
.pri:   lda     <num
        cmp     SALN,x
        lda     <num+1
        sbc     SALN+1,x
        bcs     .x0
        cly
.cp:    lda     SALC,x
        sta     cl,y
        inx
        iny
        cpy     #4
        bne     .cp
        lda     #$80                    ; blocos de uma vaga = 384 / setores por bloco
        sta     <tmp
        lda     #1
        sta     <tmp+1
        lda     <spc
.b:     lsr     a
        beq     .b1
        lsr     <tmp+1
        ror     <tmp
        bra     .b
.b1:    stz     <prod
        stz     <prod+1
        ldx     <tmp
.m:     clc
        lda     <prod
        adc     <num
        sta     <prod
        lda     <prod+1
        adc     <num+1
        sta     <prod+1
        dex
        bne     .m
.p:     lda     <prod
        ora     <prod+1
        beq     .ok
        CP4     <cl,<lo
        jsr     proxcl
        cmp     #0
        bne     .x
        jsr     .menos
        lda     <lo                     ; o seguinte e o vizinho? entao segue pela mesma pagina da FAT, sem refazer a conta
        inc     a
        beq     .p
        cmp     <cl
        bne     .p
        ldx     #3
.v:     lda     <lo,x
        cmp     <cl,x
        bne     .p
        dex
        bne     .v
.r:     lda     <prod
        ora     <prod+1
        beq     .ok
        lda     <cl
        and     #$7F
        cmp     #$7F                    ; ultimo da pagina: do jeito normal
        beq     .p
        cmp     #0
        beq     .p
        clc
        lda     <ep
        adc     #4
        sta     <ep
        bcc     .r1
        inc     <ep+1
.r1:    cly
        lda     <cl
        inc     a
        cmp     [ep],y
        bne     .p
        iny
        lda     [ep],y
        cmp     <cl+1
        bne     .p
        iny
        lda     [ep],y
        cmp     <cl+2
        bne     .p
        iny
        lda     [ep],y
        and     #$0F
        cmp     <cl+3
        bne     .p
        inc     <cl
        jsr     .menos
        bra     .r
.menos: lda     <prod
        bne     .m1
        dec     <prod+1
.m1:    dec     <prod
        rts
.ok:    CP4     <cl,ESTL
        inc     ESTS
.x:     rts
; "Save state" na linha do tamanho, na ficha do jogo
estver: jsr     estacha
        lda     ESTS
        bne     .tem
        lda     #low(C_P)               ; sem save state: o aviso ocupa a linha toda, no lugar do tamanho
        ldx     #high(C_P)
        jsr     conja
        lda     #25
        ldx     NOME+30
        beq     .n
        inc     a
.n:     ldx     #1
        ldy     #30
        pha
        jsr     brancos
        pla
        ldx     #1
        jsr     setpos
        lda     #low(s_est_0)
        ldx     #high(s_est_0)
        jmp     puts
.tem:
        lda     #2                      ; ha ponto guardado numa das duas copias?
        jsr     .um
        beq     .g
        lda     #162
        jsr     .um
        bne     .p
.g:     inc     ESTS
.p:     lda     #low(C_PF)
        ldx     #high(C_PF)
        jsr     conja
        lda     #25
        ldx     NOME+30
        beq     .l
        inc     a
.l:     ldx     #7                      ; logo depois do tamanho: cobre o ", em PASTA" da busca e dos favoritos
        pha
        lda     <size+2
        cmp     #$10                    ; 1024 KB ou mais: uma letra a mais
        pla
        bcc     .l1
        inx
.l1:    jsr     setpos
        lda     #low(s_est)
        ldx     #high(s_est)
        jsr     puts
        lda     #low(C_P)
        ldx     #high(C_P)
        jsr     conja
        lda     ESTS
        asl     a
        tay
        lda     t_est-2,y
        ldx     t_est-1,y
        jmp     puts
.um:    sta     <skip
        stz     <skip+1
        CP4     ESTL,<cl
        jsr     arqpos
        bne     .x
        jsr     lesec
        cmp     #0
        bne     .x
        ldx     #3
.c:     lda     SECTOR,x
        cmp     s_est1,x
        bne     .x
        lda     SECTOR+11,x
        cmp     ESTD,x
        bne     .x
        dex
        bpl     .c
        lda     #0
.x:     rts
t_est:  dw      s_est_1,s_est_2         ; ESTS 1 e 2
s_est1: db      "EST1"

; um passo por quadro, so quando nenhum botao mudou: a lista nunca espera pela capa
capas:  lda     <est
        beq     .x
        inc     <est
        sec
        sbc     #ESPCAP
        bcc     .x
        beq     .busca
        cmp     #1
        bne     .set
        jmp     .acha
.set:
        cmp     #9
        bcs     .fim
        dec     a                       ; 2 a 8: os 7 setores da capa
        dec     a
        pha
        clc
        adc     <capset
        pha
        lda     <capset+1
        adc     #0
        tax
        pla
        jsr     capsec
        beq     .sobe
        pla
        bra     .nao
.sobe:  st0     #0
        st1     #0
        pla
        tay
        ldx     <buf
        beq     .b0
        clc
        adc     #$07
.b0:    clc
        adc     #$2C
        sta     VDC_DH
        st0     #2
        cpy     #6
        beq     .ult
        tia     SECTOR,VDC_DL,512
.x:     rts
.ult:   tia     SECTOR,VDC_DL,128       ; o resto fica em SECTOR para o proximo quadro
        rts
.fim:   stz     <est
        jmp     poecap
.nao:   lda     FSWP
        beq     .nn
        jmp     fnao
.nn:    stz     <est                    ; sem capa
        stz     <velha
        lda     #0
        jmp     poemio
.busca: jsr     codnome
        lda     #1
        clx
        jsr     capsec
        bne     .nao
        lda     #1                      ; ultimo setor da lista que comeca com codigo <= crc
        sta     <isec
        lda     #low(SECTOR)
        sta     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
        ldx     <capn
        dex
        dex
.t:     jsr     cmpcod
        bcc     .tf
        inc     <isec
        clc
        lda     <ptr
        adc     #4
        sta     <ptr
        bcc     .t3
        inc     <ptr+1
.t3:    dex
        bne     .t
.tf:    lda     <isec
        cmp     #2
        bcc     .nao
        rts
.acha:  lda     <isec
        clx
        jsr     capsec
        bne     .nao
        lda     #low(SECTOR)
        sta     <ptr
        lda     #high(SECTOR)
        sta     <ptr+1
        ldx     #64
.i:     ldy     #3
.i1:    lda     [ptr],y
        cmp     crc,y
        bne     .i2
        dey
        bpl     .i1
        ldy     #4
        lda     [ptr],y
        sta     <num
        iny
        lda     [ptr],y
        sta     <num+1
        lda     <num                    ; numero dentro do arquivo?
        cmp     <capt
        lda     <num+1
        sbc     <capt+1
        bcs     .nao
        lda     <num                    ; setor = capn + 7*numero
        sta     <capset
        lda     <num+1
        sta     <capset+1
        ldx     #3
.m7:    asl     <capset
        rol     <capset+1
        dex
        bne     .m7
        sec
        lda     <capset
        sbc     <num
        sta     <capset
        lda     <capset+1
        sbc     <num+1
        sta     <capset+1
        clc
        lda     <capset
        adc     <capn
        sta     <capset
        bcc     .m8
        inc     <capset+1
.m8:    rts
.i2:    clc
        lda     <ptr
        adc     #8
        sta     <ptr
        bcc     .i3
        inc     <ptr+1
.i3:    dex
        bne     .i
        jmp     .nao

; C=1 se crc >= codigo em [ptr]
cmpcod: cly
        lda     <crc
        cmp     [ptr],y
        iny
        lda     <crc+1
        sbc     [ptr],y
        iny
        lda     <crc+2
        sbc     [ptr],y
        iny
        lda     <crc+3
        sbc     [ptr],y
        rts

; crc = CRC-32 do nome do jogo em maiusculas
codnome:lda     #$FF
        sta     <crc
        sta     <crc+1
        sta     <crc+2
        sta     <crc+3
        clx
.l:     lda     NOME,x
        beq     .f
        cmp     #'a'
        bcc     .u
        cmp     #'z'+1
        bcs     .u
        and     #$DF
.u:     eor     <crc
        sta     <crc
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
        inx
        cpx     #55
        bne     .l
.f:     ldx     #3
.i:     lda     <crc,x
        eor     #$FF
        sta     <crc,x
        dex
        bpl     .i
        rts

; no comeco do quadro: cores e blocos da capa nova de uma vez
poecap: lda     #$80
        sta     $0402
        stz     $0403
        tia     SECTOR+128,$0404,256    ; paletas 8 a 15
        lda     #low($02C0)
        ldx     <buf
        beq     .b
        lda     #low($0330)
.b:     sta     <num
        lda     #$02
        ldx     <buf
        beq     .c
        lda     #$03
.c:     sta     <num+1
        lda     #10
        sta     <cnt
        clx
.l:     phx
        lda     <cnt
        ldx     #20
        jsr     setpos
        plx
        ldy     #10
.w:     lda     <num
        sta     VDC_DL
        lda     SECTOR+384,x            ; paleta do bloco
        asl     a
        asl     a
        asl     a
        asl     a
        ora     #$80
        ora     <num+1
        sta     VDC_DH
        inx
        inc     <num
        bne     .n
        inc     <num+1
.n:     dey
        bne     .w
        inc     <cnt
        lda     <cnt
        cmp     #20
        bne     .l
        lda     #2
        sta     <miolo
        stz     <velha
        lda     <buf
        eor     #1
        sta     <buf
        rts

s_arqc: db      "CAPAS   DAT"
s_marca:db      "PCE-PLUS CAPAS 1"

; limpa o painel
limpan: lda     #low(C_P)
        ldx     #high(C_P)
        jsr     conja
        lda     #23
        jsr     .u
        lda     #24
        jsr     .u
        lda     #25
        jsr     .u
        lda     #26
.u:     ldx     #1
        ldy     #30
        jmp     brancos

; mensagem no painel (A, X = texto de duas linhas de 30) e espera um botao
aviso:  sta     <num
        stx     <num+1
        ldx     #S_AVI
        jsr     toca
        jsr     limpan
        lda     #23
        ldx     #1
        jsr     setpos
        lda     <num
        ldx     <num+1
        jsr     puts
        DIZ     26,1,C_PF,s_btn
.w:     jsr     quadro
        lda     <new
        and     #$0F
        beq     .w
        rts

; mensagem no lugar da lista e para (cartucho ou cartao nao respondem)
parado: pha
        phx
        jsr     semrod
        DIZ     7,1,C_N,s_nao
        lda     #10
        ldx     #1
        jsr     setpos
        plx
        pla
        jsr     puts
        DIZ     13,1,C_N,s_nada1
        DIZ     14,1,C_N,s_nada2
.p:     bra     .p

; ------------------------------------------------ abrir: confere tudo antes de apagar
recusa: jsr     aviso
        jmp     refaz
abre:   stz     <esp
        stz     <gr
        stz     <hdr
        stz     <nbank+1
        lda     <size+3
        bne     .tam
        lda     <size
        bne     .tam
        lda     <size+1                 ; multiplo de 8 KB, com ou sem cabecalho de 512
        and     #$1F
        beq     .sh
        cmp     #2
        bne     .tam
        inc     <hdr
.sh:    lda     <size+1
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        lsr     a
        sta     <nbank
        lda     <size+2
        cmp     #$28                    ; 2,5 MB exatos: Street Fighter II
        bne     .men
        lda     <nbank
        bne     .tam
        inc     <gr
        lda     #low(320)
        sta     <nbank
        lda     #high(320)
        sta     <nbank+1
        bra     .cad
.tam:   lda     #low(e_tam)
        ldx     #high(e_tam)
        jmp     recusa
.men:   cmp     #$11
        bcs     .tam
        asl     a
        asl     a
        asl     a
        ora     <nbank
        sta     <nbank
        beq     .tam
        cmp     #129
        bcs     .tam
        cmp     #48
        bne     .cad
        inc     <esp
.cad:   DIZ     26,1,C_PF,s_conf
        CP4     <parcl,<parsv
        CP4     <cl,<parcl              ; percorre o arquivo inteiro na FAT antes de apagar
        jsr     conta
        bne     .cor
        jsr     grarec
        jsr     trpabre
        jsr     estabre
        jsr     parc
        jsr     abrecl
        jsr     confere
        bne     .pro
        jsr     telag
        jsr     trpdiz
        jsr     somfim
        jmp     grajogo
.cor:   CP4     <parsv,<parcl
        lda     #low(e_cor)
        ldx     #high(e_cor)
        jmp     recusa
.pro:   lda     TROTN                   ; a rotina ocupou o lugar dos favoritos
        ora     TROTN+1
        beq     .pr2
        jsr     carga
.pr2:   CP4     <parsv,<parcl
        lda     #low(e_pro)
        ldx     #high(e_pro)
        jmp     recusa

; tela de andamento; depois dela so roda codigo da RAM
telag:  lda     <est                    ; a capa deste jogo ainda nao chegou: tira a do anterior
        beq     .cap
        stz     <est
        lda     #0
        jsr     poemio
.cap:   jsr     apabar
        lda     #5
        sta     <cnt
.l:     lda     <cnt
        ldx     #0
        jsr     setpos
        ldy     #19
.c:     st1     #low(VAZIO)
        st2     #high(VAZIO)
        dey
        bne     .c
        inc     <cnt
        lda     <cnt
        cmp     #22
        bne     .l
        jsr     semrod
        lda     #low(C_P)               ; tira o "Conferindo..."
        ldx     #high(C_P)
        jsr     conja
        lda     #26
        ldx     #1
        ldy     #30
        jsr     brancos
        DIZ     11,2,C_N,s_prep
        DIZ     28,5,C_N,s_nao_d
        rts
; apaga o rodape
semrod: lda     #27
        jsr     .u
        lda     #28
.u:     ldx     #0
        jsr     setpos
        ldy     #32
.v:     st1     #low(VAZIO)
        st2     #high(VAZIO)
        dey
        bne     .v
        rts

; ------------------------------------------------ lista da pasta
; X:A = $4000 + fi*32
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
        adc     #$40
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


; poe a ficha 'item' (nome em 'nome', tipo em isdir) no lugar certo de ORD:
; pastas primeiro, cada grupo em ordem alfabetica
encaixa:lda     <ptr
        pha
        lda     <ptr+1
        pha
        clx
.u:     lda     NOME,x
        MAI
        sta     NOMU,x
        inx
        cpx     #55
        bne     .u
        lda     <isdir
        sta     NOMU,x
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
        cpx     #56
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
        sta     movetr+1
        lda     <ptr+1
        sbc     #0
        sta     movetr+2
        clc
        lda     <ptr
        adc     #1
        sta     movetr+3
        lda     <ptr+1
        adc     #0
        sta     movetr+4
        sec
        lda     <item
        sbc     <lo
        sta     movetr+5
        lda     <item+1
        sbc     <lo+1
        asl     movetr+5
        rol     a
        sta     movetr+6
        ora     movetr+5
        beq     .poe                    ; zero seria 64 KB
        jsr     movetr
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
varre:  stz     BVAL
        CP4     <dircl,<cl
        CP4     <dircl,<parcl
        stz     <item
        stz     <item+1
        stz     <total
        stz     <total+1
        stz     <ndirs
        stz     <ndirs+1
varcl:  jsr     abrecl                  ; daqui: le a pasta cl. A = 0 ok, $5A parada pelo usuario
        stz     <lfn
.sec:   lda     <varr
        cmp     #1
        bne     .stec
        jsr     tecvar
        bcc     .stec
        lda     #$5A
        rts
.stec:  lda     <left
        bne     .ler
        jsr     proxcl                  ; fim da pasta?
        beq     .cont
        lda     #0
        rts
.cont:  jsr     abrecl
        lda     <varr                   ; procurando um jogo, II para a qualquer momento
        cmp     #2
        bcc     .ler
        jsr     quadro
        lda     <new
        and     #$02
        beq     .ler
        lda     #$5A
        rts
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
        lda     <fundo                  ; o proprio menu (48 KB, na raiz) nao aparece
        bne     .vale2
        ldy     #28
        lda     [ptr],y
        iny
        iny
        ora     [ptr],y
        iny
        ora     [ptr],y
        bne     .vale2
        ldy     #29
        lda     [ptr],y
        and     #$BF                    ; 32 KB: versoes ate a 0.19
        cmp     #$80
        bne     .vale2
        ldy     #10
.pm:    lda     s_eu,y
        beq     .pn
        cmp     [ptr],y
        bne     .vale2
.pn:    dey
        bpl     .pm
.ocul:  jmp     .zera
.vale:  lda     <fundo                  ; nem a pasta das capas
        bne     .vale2
        ldy     #10
.pp:    lda     [ptr],y
        cmp     s_dirc,y
        bne     .vale2
        dey
        bpl     .pp
        bra     .ocul
.vale2: lda     <lfn
        beq     .n83
        lda     NOME
        cmp     #'.'                    ; arquivos do macOS
        beq     .zera
        bra     .conta
.n83:   jsr     nome83
.conta: stz     <lfn
        jsr     tiraext
        lda     <varr
        beq     .lis
        lda     <isdir
        beq     .bar
        lda     <varr
        cmp     #3
        beq     .na
        sec                             ; pasta: guarda para ler depois, se ainda ha lugar
        lda     #$FF
        sbc     <npas
        sta     <fi
        lda     #1
        sta     <fi+1
        lda     <npas
        cmp     #$FF
        beq     .nc
        jsr     cabe
        bcs     .nc
        jsr     poefi
        inc     <npas
.na:    clc
        rts
.nc:    lda     #1
        sta     <cheio
        clc
        rts
.bar:   lda     <varr
        cmp     #2
        bcc     .bus
        jmp     casalvo
.bus:   jsr     casa
        bcc     .na
        jsr     cabe
        bcc     .cb
        lda     #1                      ; cheio: nao adianta ler o resto desta pasta
        sta     <cheio
        rts
.cb:
        ldy     #31                     ; 16 MB ou mais nao e jogo
        lda     [ptr],y
        bne     .na
        lda     <ipas
        sta     [ptr],y
        bra     .cabe
.lis:   lda     <item+1
        cmp     #high(MAXIT)
        bcc     .cabe
        rts                             ; C=1: lista cheia
.cabe:  lda     <item
        sta     <fi
        lda     <item+1
        sta     <fi+1
        jsr     poefi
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

; C=1 se resultados e pastas ja ocupam as 512 fichas
cabe:   clc
        lda     <item
        adc     <npas
        lda     <item+1
        adc     #0
        cmp     #high(MAXIT)
        rts

; escreve a ficha <fi: NOME, isdir e, da entrada em [ptr], cluster e tamanho
poefi:  jsr     ficha
        st0     #0
        sta     VDC_DL
        stx     VDC_DH
        st0     #2
        clx
.n:     lda     NOME,x
        sta     VDC_DL
        inx
        lda     NOME,x
        sta     VDC_DH
        inx
        cpx     #54
        bne     .n
        lda     NOME+54
        sta     VDC_DL
        lda     <isdir
        sta     VDC_DH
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
        rts

; pedaco de nome longo: junta ate 28 letras
longo:  lda     [ptr]
        bit     #$40
        beq     .c
        clx
.z:     stz     NOME,x
        inx
        cpx     #64
        bne     .z
.c:     and     #$1F
        beq     .fim
        cmp     #6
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
        cpx     #60
        bcs     .fim
        cmp     #127
        bcc     .g
        lda     #'?'
.g:     sta     NOME,x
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
        sta     NOME,x
        inx
        iny
        cpy     #8
        bne     .a
.p:     lda     <isdir
        bne     .f
        lda     #'.'
        sta     NOME,x
        inx
        ldy     #8
.b:     lda     [ptr],y
        sta     NOME,x
        inx
        iny
        cpy     #11
        bne     .b
.f:     stz     NOME,x                 ; limpa a sobra do nome anterior
        inx
        cpx     #64
        bne     .f
        rts


; tira ".pce" do fim de NOME (so arquivos)
tiraext:lda     <isdir
        bne     .x
        clx
.f:     lda     NOME,x
        beq     .t
        inx
        cpx     #63
        bne     .f
.t:     cpx     #5
        bcc     .x
        lda     NOME-4,x
        cmp     #'.'
        bne     .x
        stz     NOME-4,x
        stz     NOME-3,x
        stz     NOME-2,x
        stz     NOME-1,x
.x:     rts

s_pce:  db      "PCE"
s_13:   db      0,13,26,39,52
s_pos:  db      1,3,5,7,9,14,16,18,20,22,24,28,30
s_tec:  db      "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
; poe <ling em uso: banco dos textos, mensagem de falha na RAM e desenhos do rodape. Fica no banco 1: ao ligar, em $A000 ainda esta o 2
apling: jsr     ban
        tii     tx_err,s_err,TXERR
        st0     #0
        st1     #low(V_ROD)
        st2     #high(V_ROD)
        st0     #2
        tia     g_rodd,VDC_DL,G_ROD
        rts
ban:    lda     <ling
        clc
        adc     #4
        tam     #6
        rts
; ------------------------------------------------ sons. Um canal; o temporizador do console marca o tempo, sem interrupcao:
; assim o som anda igual durante a leitura do cartao. Quem le o cartao chama somq; quadro chama somqua, que anda sozinho se o temporizador faltar.
S_MOV   = 1
S_OK    = S_MOV+3*2+1
S_VOL   = S_OK+3*5+1
S_MAR   = S_VOL+3*5+1
S_AVI   = S_MAR+3*5+1
SPAS    .macro                  ; nota (3579545/32/Hz), volume 0 a 31, quadros
        db      low(\1),\2+128*high(\1),\3
        .endm
tsom:   db      0
        SPAS    107,17,1        ; andar: um toque curto
        SPAS    107,10,1
        db      0
        SPAS    170,22,2        ; escolher: sobe
        SPAS    113,22,2
        SPAS    113,18,2
        SPAS    113,13,2
        SPAS    113,7,2
        db      0
        SPAS    113,21,2        ; voltar: desce
        SPAS    170,21,2
        SPAS    170,17,2
        SPAS    170,12,2
        SPAS    170,6,2
        db      0
        SPAS    107,21,3        ; marcar: tres notas
        SPAS    85,21,3
        SPAS    71,21,3
        SPAS    71,15,3
        SPAS    71,8,3
        db      0
        SPAS    428,24,4        ; aviso: duas vezes, grave
        SPAS    428,0,3
        SPAS    428,24,4
        SPAS    428,17,3
        SPAS    428,9,3
        db      0
onda:   db      4,9,14,18,22,25,27,29,30,31,31,30,29,28,27,26,24,22,19,16,13,10,8,6,4,3,2,1,1,1,1,2
; prepara o canal. O volume geral fica no maximo tambem para o jogo, que o acerta
somini: stz     <somn
        stz     SOMD
        stz     SOMT
        stz     $0800
        lda     #$FF
        sta     $0801
        stz     $0809
        lda     #$40                    ; volta ao comeco da onda
        sta     $0804
        stz     $0804
        clx
.o:     lda     onda,x
        sta     $0806
        inx
        cpx     #32
        bne     .o
        lda     #$FF
        sta     $0805
        rts
; som do botao novo: direcao anda, II volta, os outros escolhem
sombot: lda     <new
        beq     sorts
        phx
        ldx     #S_MOV
        and     #$0F
        beq     .t
        ldx     #S_VOL
        and     #$02
        bne     .t
        ldx     #S_OK
.t:     jsr     toca
        plx
sorts:  rts
; comeca o som X
toca:   lda     SOMD
        bne     sorts
        stx     <somn
        lda     #116                    ; 117 x 1024 ciclos: um quadro
        sta     $0C00
        lda     #1
        sta     $0C01
        sta     $1403                   ; esquece o aviso antigo do temporizador
        sta     SOMT
sompas: ldx     <somn
        lda     tsom+0,x
        beq     somsil                  ; 0 = fim
        stz     $0800
        sta     $0802
        lda     tsom+1,x
        asl     a
        cla
        rol     a
        sta     $0803
        lda     tsom+1,x
        and     #$1F
        ora     #$80
        sta     $0804
        lda     tsom+2,x
        sta     SOMC
        inx
        inx
        inx
        stx     <somn
        rts
somsil: stz     <somn
        stz     $0800
        stz     $0804
        stz     $0C01
        sta     $1403                   ; sem aviso pendente para o jogo
        rts
; o temporizador deu a volta?
somtk:  lda     $1403
        and     #$04
        beq     sorts
        sta     $1403
somand: sta     SOMT
        dec     SOMC
        bne     sorts
        phx
        jsr     sompas
        plx
        rts
; a cada quadro
somqua: lda     <somn
        beq     sorts
        jsr     somtk
        lda     SOMT
        stz     SOMT
        bne     sorts
        cla
        bra     somand
; antes de apagar a memoria do cartucho: deixa o som acabar, sem comecar outro
somfim: lda     #1
        sta     SOMD
.l:     lda     <somn
        beq     somsil
        jsr     quadro
        bra     .l
fimui:
        .if     fimui > $A000
        .fail   Tela grande demais
        .endif

; ================================================ bancos 2 e 3: graficos
        .bank   2
        .org    $A000
g_bloc: .incbin "blocos.bin"
g_mov:  .incbin "movel.bin"
        .bank   3
        .org    $A000
g_cor:  .incbin "cores.bin"
g_mapa: .incbin "mapa.bin"
g_mio:  .incbin "miolo.bin"
; ================================================ favoritos, recentes e opcoes (no banco 3, sempre em $A000)
; DADOS.DAT: 128 setores. 0 = marca; 1 + 2*n + c = parte n, copia c. Partes 0 a 31 favoritos, 32 a 35 recentes, 36 ajustes.
; Parte: "PCED", n, c, vez (2), somas (2), 6 livres, 4 fichas de 124 bytes. Grava sempre por cima da copia mais velha:
; se faltar energia, a outra continua valendo.
; Ficha: 0 nome (55) e zero, 56 cluster (4), 60 tamanho (4), 64 cluster da pasta (4), 68 nome da pasta (18), 86 vez do recente (2)

; le o setor A do DADOS.DAT em SECTOR. Z=1 ok
leda:   jsr     dadpos
        bne     .x
        jmp     lesec
.x:     rts
; so acha a posicao: sl
dadpos: sta     <skip
        stz     <skip+1
        CP4     <dad1,<cl
        jmp     arqpos
; numero do setor da parte <log, copia <qual
fis:    lda     <log
        asl     a
        sec
        adc     <qual
        rts
; A = pagina do buffer. Z=1 se tem a marca, o numero e a copia certos
idok:   sta     <ptr+1
        stz     <ptr
        ldy     #3
.l:     lda     [ptr],y
        cmp     s_pced,y
        bne     .x
        dey
        bpl     .l
        ldy     #4
        lda     [ptr],y
        cmp     <log
        bne     .x
        iny
        lda     [ptr],y
        cmp     <qual
.x:     rts
; num = as duas somas de SECTOR
soma:   lda     #$5A
        sta     <num
        stz     <num+1
        lda     SECTOR+6
        jsr     .m
        lda     SECTOR+7
        jsr     .m
        ldx     #10
.a:     lda     SECTOR,x
        jsr     .m
        inx
        bne     .a
.b:     lda     SECTOR+256,x
        jsr     .m
        inx
        bne     .b
        rts
.m:     clc
        adc     <num
        sta     <num
        clc
        adc     <num+1
        sta     <num+1
        rts
; SECTOR e a parte <log, copia <qual, inteira? Z=1 sim
valida: lda     #high(SECTOR)
        jsr     idok
        bne     .x
        jsr     soma
        lda     <num
        cmp     SECTOR+8
        bne     .x
        lda     <num+1
        cmp     SECTOR+9
.x:     rts
; ptr = ficha <rec dentro de SECTOR
recptr: lda     #low(SECTOR+16)
        sta     <ptr
        lda     #high(SECTOR+16)
        sta     <ptr+1
        ldx     <rec
        beq     .x
.l:     clc
        lda     <ptr
        adc     #124
        sta     <ptr
        bcc     .n
        inc     <ptr+1
.n:     dex
        bne     .l
.x:     rts

; na partida: acha o arquivo e guarda na RAM a chave de cada ficha
carga:  stz     <dadok
        stz     <nfav
        clx
.z:     stz     FK5,x
        inx
        cpx     #144
        bne     .z
        clx
.z2:    stz     RQL,x
        stz     RQH,x
        inx
        cpx     #16
        bne     .z2
        jsr     raizcl
        lda     #low(s_dirc)
        ldx     #high(s_dirc)
        ldy     #$10
        jsr     acha11
        bne     .x
        lda     #low(s_arqd)
        ldx     #high(s_arqd)
        ldy     #0
        jsr     acha11
        bne     .x
        lda     <tamc                   ; 65536 bytes exatos
        ora     <tamc+1
        ora     <tamc+3
        bne     .x
        lda     <tamc+2
        cmp     #1
        bne     .x
        CP4     <cl,<dad1
        cla
        jsr     leda
        bne     .x
        ldx     #15
.m:     lda     SECTOR,x
        cmp     s_dad,x
        bne     .x
        dex
        bpl     .m
        bra     .tem
.x:     rts
.tem:   stz     <log
.p:     ldx     <log
        lda     #$FF
        sta     COP,x
        stz     <qual
.c:     jsr     fis
        jsr     leda
        bne     .pc
        jsr     valida
        bne     .pc
        ldx     <log
        lda     COP,x
        cmp     #$FF
        beq     .usa
        sec                             ; a mais nova das duas
        lda     SECTOR+6
        sbc     SQL,x
        lda     SECTOR+7
        sbc     SQH,x
        bmi     .pc
.usa:   lda     <qual
        sta     COP,x
        lda     SECTOR+6
        sta     SQL,x
        lda     SECTOR+7
        sta     SQH,x
        jsr     absorve
.pc:    inc     <qual
        lda     <qual
        cmp     #2
        bne     .c
        inc     <log
        lda     <log
        cmp     #37
        bne     .p
        inc     <dadok
contaf: stz     <nfav
        clx
.f:     lda     FK5,x
        beq     .n
        inc     <nfav
.n:     inx
        cpx     #128
        bne     .f
        rts

; chaves das 4 fichas de SECTOR (parte <log)
absorve:lda     <log
        cmp     #36
        bne     .j
        lda     SECTOR+16+13
        cmp     #3
        bcs     .li
        sta     <lingw
.li:    ldx     #0
        lda     SECTOR+16+14
        cmp     #1                      ; outro valor: ligados
        bne     .sd
        inx
.sd:    stx     SOMD
    lda     SECTOR+16
        cmp     #3
        bcs     .x
        sta     <tema
        ldx     #11
.tc:    lda     SECTOR+17,x
        sta     TCHV,x
        dex
        bpl     .tc
.x:     rts
.j:     asl     a
        asl     a
        sta     <ent
        stz     <rec
.l:     jsr     recptr
        jsr     guarkey
        inc     <ent
        inc     <rec
        lda     <rec
        cmp     #4
        bne     .l
        rts
; chave e vez da ficha em [ptr] vao para a posicao <ent
guarkey:ldx     <ent
        lda     [ptr]
        bne     .t
        stz     FK5,x
        cpx     #128
        bcc     .x
        stz     RQL-128,x
        stz     RQH-128,x
.x:     rts
.t:     ldy     #61
        lda     [ptr],y
        sta     <k0+4
        iny
        lda     [ptr],y
        ora     #$80
        sta     <k0+5
        jsr     kname
        ldx     <ent
        lda     <k0
        sta     FK0,x
        lda     <k0+1
        sta     FK1,x
        lda     <k0+2
        sta     FK2,x
        lda     <k0+3
        sta     FK3,x
        lda     <k0+4
        sta     FK4,x
        lda     <k0+5
        sta     FK5,x
        cpx     #128
        bcc     .x
        ldy     #86
        lda     [ptr],y
        sta     RQL-128,x
        iny
        lda     [ptr],y
        sta     RQH-128,x
        rts
; resume o nome em [ptr] em 4 bytes (quatro correntes de Pearson, com a tabela g_perm)
kname:  lda     #1
        sta     <k0
        inc     a
        sta     <k0+1
        inc     a
        sta     <k0+2
        inc     a
        sta     <k0+3
        cly
.l:     lda     [ptr],y
        beq     .x
        sta     <fimk
        lda     <fimk
        eor     <k0+0
        tax
        lda     g_perm,x
        sta     <k0+0
        lda     <fimk
        eor     <k0+1
        tax
        lda     g_perm,x
        sta     <k0+1
        lda     <fimk
        eor     <k0+2
        tax
        lda     g_perm,x
        sta     <k0+2
        lda     <fimk
        eor     <k0+3
        tax
        lda     g_perm,x
        sta     <k0+3
        iny
        cpy     #55
        bne     .l
.x:     rts
g_perm: .incbin "perm.bin"
; chave do jogo em NOME e size
kjogo:  lda     #low(NOME)
        sta     <ptr
        lda     #high(NOME)
        sta     <ptr+1
        lda     <size+1
        sta     <k0+4
        lda     <size+2
        ora     #$80
        sta     <k0+5
        jmp     kname
; o jogo em NOME e favorito? C=1 sim, X = posicao
ehfav:  jsr     kjogo
        clx
        ldy     #128
; procura a chave da posicao X ate Y
achak:  sty     <fimk
.l:     lda     FK0,x
        cmp     <k0
        bne     .n
        lda     FK2,x
        cmp     <k0+2
        bne     .n
        lda     FK4,x
        cmp     <k0+4
        bne     .n
        lda     FK5,x
        cmp     <k0+5
        bne     .n
        lda     FK1,x
        cmp     <k0+1
        bne     .n
        lda     FK3,x
        cmp     <k0+3
        beq     .s
.n:     inx
        cpx     <fimk
        bne     .l
        clc
        rts
.s:     sec
        rts

; ------------------------------------------------ gravar
; poe REG na posicao <ent (144 = ajustes). Z=1 se gravou e conferiu
escreve:lda     <ent
        lsr     a
        lsr     a
        sta     <log
        lda     <ent
        and     #3
        sta     <rec
        ldx     <log
        lda     COP,x
        cmp     #$FF
        bne     .bom                    ; as duas copias com defeito: nao mexe
        lda     #1
        rts
.bom:
        sta     <qual
        jsr     fis
        jsr     leda
        bne     .f1
        jsr     valida
        bne     .f1
        jsr     recptr
        ldy     #123
.c:     lda     REG,y
        sta     [ptr],y
        dey
        bpl     .c
        lda     <qual
        eor     #1
        sta     <qual
        sta     SECTOR+5
        inc     SECTOR+6
        bne     .v
        inc     SECTOR+7
.v:     jsr     soma
        lda     <num
        sta     SECTOR+8
        lda     <num+1
        sta     SECTOR+9
        jsr     grav1                   ; rapido; se nao conferir, tenta mais uma vez devagar
        beq     .ok
        lda     R_SPICFG
        and     #$FD
        sta     R_SPICFG
        lda     <modo
        pha
        lda     #1
        sta     <modo
        jsr     grav1
        tax
        pla
        sta     <modo
        lda     R_SPICFG
        ora     #2
        sta     R_SPICFG
        txa
        bne     .f1
.ok:    ldx     <log
        lda     <qual
        sta     COP,x
        lda     SECTOR+6
        sta     SQL,x
        lda     SECTOR+7
        sta     SQH,x
        cpx     #36
        beq     .fim
        jsr     recptr
        jsr     guarkey
        jsr     contaf
.fim:   lda     #0
.f1:    rts

; SECTOR para o lugar da parte <log, copia <qual, so se la ja estiver essa parte. Rele e compara. A=0 ok
grav1:  jsr     fis
        jsr     dadpos
        bne     .f
        jsr     rele
        bne     .f
        lda     #high(FSEC)
        jsr     idok
        bne     .f
        jsr     gravsec
        bne     .f
        jsr     rele
        bne     .f
        clx
.l:     lda     SECTOR,x
        cmp     FSEC,x
        bne     .f
        lda     SECTOR+256,x
        cmp     FSEC+256,x
        bne     .f
        inx
        bne     .l
        lda     #0
        rts
.f:     lda     #1
        rts
rele:   lda     #$FF                    ; FSEC deixa de ser um setor da FAT
        sta     <fsec+3
        lda     #high(FSEC)
        jsr     lesec2
        cmp     #0
        rts

; grava SECTOR no setor <sl (CMD24). A=0 se o cartao aceitou
gravsec:jsr     argsl
        lda     #$58
        ldx     #$FF
        jsr     sdcmd
        cmp     #0
        bne     .f
        jsr     spi_ff
        lda     #$FE
        jsr     spi
        clx
.a:     lda     SECTOR,x
        jsr     spi
        inx
        bne     .a
.b:     lda     SECTOR+256,x
        jsr     spi
        inx
        bne     .b
        jsr     spi_ff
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
        lda     #6                      ; espera o cartao terminar
        sta     <cnt
        clx
        cly
.o:     jsr     spi_ff
        cmp     #$FF
        beq     .ok
        dex
        bne     .o
        dey
        bne     .o
        dec     <cnt
        bne     .o
.f:     jsr     .solta
        lda     #1
        rts
.ok:    jsr     .solta
        lda     #0
        rts
.solta: lda     R_SPICFG
        ora     #1
        sta     R_SPICFG
        jmp     spi_ff

; ------------------------------------------------ fichas
; REG = jogo de NOME, cl e size, com a pasta dele
montareg:
        clx
.z:     stz     REG,x
        inx
        cpx     #124
        bne     .z
        clx
.n:     lda     NOME,x
        beq     .n2
        sta     REG,x
        inx
        cpx     #55
        bne     .n
.n2:    CP4     <cl,REG+56
        CP4     <size,REG+60
        lda     <bmod
        bne     .b
        CP4     <dircl,REG+64
        ldx     #LARG-1
.t:     lda     TITULO,x
        sta     REG+68,x
        dex
        bpl     .t
        rts
.b:     lda     <ipas
        jsr     lepas
        CP4     <cl,REG+64
        ldx     #LARG-1
.t2:    lda     LB,x
        sta     REG+68,x
        dex
        bpl     .t2
        CP4     REG+56,<cl
        rts
; REG = ficha da posicao <ent. Z=1 ok
loadrec:lda     <ent
        lsr     a
        lsr     a
        sta     <log
        lda     <ent
        and     #3
        sta     <rec
        lda     <log
        cmp     <lsv
        beq     .ja
        tax
        lda     COP,x
        sta     <qual
        jsr     fis
        jsr     leda
        bne     .x
        jsr     valida
        bne     .x
        lda     <log
        sta     <lsv
.ja:    jsr     recptr
        ldy     #123
.c:     lda     [ptr],y
        sta     REG,y
        dey
        bpl     .c
        lda     #0
.x:     rts
; pinta como item <item da lista o jogo de REG (e a pasta dele, contando de 511 para baixo)
poelis: ldx     #63
.z:     stz     NOME,x
        dex
        bpl     .z
        ldx     #LARG-1
.f:     lda     REG+68,x
        sta     NOME,x
        dex
        bpl     .f
        lda     #1
        sta     <isdir
        sta     <fi+1
        lda     <item
        eor     #$FF
        sta     <fi
        stz     <ptr                    ; entrada de mentira
        lda     #high(FSEC)
        sta     <ptr+1
        lda     #$FF
        sta     <fsec+3
        ldx     #8
        jsr     .clu
        jsr     poefi
        ldx     #17                     ; limpa o nome da pasta
.z2:    stz     NOME,x
        dex
        bpl     .z2
        ldx     #54
.g:     lda     REG,x
        sta     NOME,x
        dex
        bpl     .g
        stz     <isdir
        stz     <fi+1
        lda     <item
        sta     <fi
        ldx     #0
        jsr     .clu
        lda     REG+60
        sta     FSEC+28
        lda     REG+61
        sta     FSEC+29
        lda     REG+62
        sta     FSEC+30
        lda     <item
        sta     FSEC+31
        jmp     poefi
.clu:   lda     REG+56,x
        sta     FSEC+26
        lda     REG+57,x
        sta     FSEC+27
        lda     REG+58,x
        sta     FSEC+20
        lda     REG+59,x
        sta     FSEC+21
        rts

; ------------------------------------------------ listas
semdad: lda     #low(e_dad)
        ldx     #high(e_dad)
volta1: jsr     aviso
refaz1: jsr     rodlis
        lda     <sel
        sta     <selv
        jmp     lista
listafav:
        ldx     #2
        bra     lisini
listarec:
        ldx     #3
lisini: lda     <dadok
        beq     semdad
        stz     BVAL
        phx
        jsr     guarda
        plx
        stx     <bmod
        lda     #$FF
        sta     <lsv
        sta     <mxl
        sta     <mxl+1
        stz     <est
        stz     <item
        stz     <item+1
        stz     <total
        stz     <total+1
        stz     <ndirs
        stz     <ndirs+1
        cpx     #3
        beq     .r
        stz     <ent
.l:     ldx     <ent
        lda     FK5,x
        beq     .n
        jsr     loadrec
        bne     .n
        jsr     poelis
        jsr     encaixa
        inc     <item
.n:     inc     <ent
        lda     <ent
        bpl     .l
        bra     .fim
.r:     jsr     maiorr                  ; do mais novo para o mais antigo
        bcc     .fim
        jsr     loadrec
        bne     .r
        jsr     poelis
        lda     <item
        clx
        jsr     pord
        lda     <item
        sta     [ptr]
        ldy     #1
        cla
        sta     [ptr],y
        inc     <item
        bra     .r
.fim:   lda     <item
        sta     <total
        bne     .tem
        lda     #low(e_sfav)
        ldx     #high(e_sfav)
        ldy     <bmod
        cpy     #2
        beq     .av
        lda     #low(e_srec)
        ldx     #high(e_srec)
.av:    jsr     aviso
        jmp     fimbus
.tem:   clx
        lda     <bmod
        cmp     #2
        beq     .t
        ldx     #LARG
.t:     cly
.t1:    lda     s_tfav,x
        sta     TITULO,y
        inx
        iny
        cpy     #LARG
        bne     .t1
        jsr     rodlis
        stz     <pagina
        stz     <selv
        jmp     lista
; ent = recente de maior vez abaixo de mxl; C=0 se acabou
maiorr: stz     <num
        stz     <num+1
        clx
.l:     lda     RQL,x
        ora     RQH,x
        beq     .n
        lda     RQL,x                   ; menor que o anterior?
        cmp     <mxl
        lda     RQH,x
        sbc     <mxl+1
        bcs     .n
        lda     <num                    ; maior que o melhor ate agora?
        cmp     RQL,x
        lda     <num+1
        sbc     RQH,x
        bcs     .n
        lda     RQL,x
        sta     <num
        lda     RQH,x
        sta     <num+1
        txa
        ora     #$80
        sta     <ent
.n:     inx
        cpx     #16
        bne     .l
        lda     <num
        sta     <mxl
        lda     <num+1
        sta     <mxl+1
        ora     <num
        cmp     #1                      ; C=1 se achou
        rts

; segurar I: marca ou tira
favorita:
        lda     <nent
        beq     .x
        lda     <dadok
        bne     .d
        jmp     semdad
.d:     jsr     carrega
        lda     <isdir
        bne     .x
        jsr     favcor
        cpy     #0
        beq     .msg
        jmp     volta1
.msg:   jsr     titsub
        ldx     #S_MAR
        jsr     toca
        lda     #80
        sta     <avt
        lda     #1
        sta     <lsel
        lda     <sel
        sta     <li
        jsr     linha
        jsr     carrega
.x:     jmp     laco
; marca ou tira o jogo NOME. A,X = recado; Y = 0 se deu certo
favcor: jsr     ehfav
        bcs     .tira
        clx                             ; lugar vago
.v:     lda     FK5,x
        beq     .va
        inx
        cpx     #128
        bne     .v
        lda     #low(e_chei)
        ldx     #high(e_chei)
        bra     .ruim
.va:    stx     <ent
        jsr     montareg
        jsr     escreve
        bne     .erro
        lda     #low(s_mfav)
        ldx     #high(s_mfav)
        cly
        rts
.tira:  stx     <ent
        ldx     #123
.z:     stz     REG,x
        dex
        bpl     .z
        jsr     escreve
        bne     .erro
        lda     #low(s_tirf)
        ldx     #high(s_tirf)
        cly
        rts
.erro:  lda     #low(e_grv)
        ldx     #high(e_grv)
.ruim:  ldy     #1
        rts

; antes de abrir: o jogo passa a ser o mais recente. Se nao der para gravar, o jogo abre do mesmo jeito
grarec: lda     <dadok
        beq     .x
        lda     <regp
        bne     .r
        jsr     parc
        jsr     montareg
.r:     jsr     kjogo
        lda     #$FF                    ; vez = maior + 1
        sta     <mxl
        sta     <mxl+1
        jsr     maiorr
        lda     <num
        clc
        adc     #1
        sta     REG+86
        lda     <num+1
        adc     #0
        sta     REG+87
        cmp     #$FF                    ; depois de 65 mil aberturas a conta para
        beq     .x
        ldx     #128
        ldy     #144
        jsr     achak
        bcs     .p
        clx                             ; vago, ou o mais antigo
        clc
        lda     #$FF
        sta     <num
        sta     <num+1
.m:     lda     RQL,x
        cmp     <num
        lda     RQH,x
        sbc     <num+1
        bcs     .m2
        lda     RQL,x
        sta     <num
        lda     RQH,x
        sta     <num+1
        txa
        ora     #$80
        sta     <ent
.m2:    inx
        cpx     #16
        bne     .m
        ldx     <ent
.p:     stx     <ent
        jmp     escreve
.x:     rts

; guarda o tema
salvat: lda     <dadok
        beq     .x
        ldx     #123
.z:     stz     REG,x
        dex
        bpl     .z
        lda     <tema
        sta     REG
        lda     <lingw
        sta     REG+13
        lda     SOMD
        sta     REG+14
        ldx     #11
.tc:    lda     TCHV,x
        sta     REG+1,x
        dex
        bpl     .tc
        lda     #144
        sta     <ent
        jmp     escreve
.x:     rts

; ------------------------------------------------ abrir das listas
; toque em RUN: o ultimo jogo
ultimo: lda     <dadok
        bne     .d
        jmp     semdad
.d:     lda     #$FF
        sta     <mxl
        sta     <mxl+1
        sta     <lsv
        jsr     maiorr
        bcc     .nao
        jsr     loadrec
        beq     abrereg
.nao:   lda     #low(e_srec)
        ldx     #high(e_srec)
        jmp     volta1
; o jogo escolhido nos favoritos ou recentes
abrelis:jsr     montareg
; abre o jogo de REG: confere se ainda esta na pasta dele; se nao, procura no cartao inteiro
abrereg:lda     #1
        sta     <regp
        lda     <fundo
        sta     <sfun
        lda     #1                      ; nao e a raiz: nada a esconder
        sta     <fundo
        stz     <achou
        stz     <mudou
        lda     #3
        sta     <varr
        CP4     REG+64,<cl
        jsr     varcl
        stz     <varr
        lda     <achou
        bne     .sim
        jsr     telabus
        lda     #2
        jsr     varretudo
        ldx     <achou
        bne     .pas
        ldx     <sfun
        stx     <fundo
        cmp     #$5A                    ; parou com II
        beq     .ref
        lda     #low(e_sumi)
        ldx     #high(e_sumi)
        jsr     aviso
.ref:   jmp     refaz
.pas:   inc     <mudou
        lda     <ipas                   ; mudou de pasta: guarda a nova
        jsr     lepas
        CP4     <cl,REG+64
        ldx     #LARG-1
.p2:    lda     LB,x
        sta     REG+68,x
        dex
        bpl     .p2
.sim:   lda     <sfun
        sta     <fundo
        ldx     #3
.mu:    lda     <achcl,x
        cmp     REG+56,x
        beq     .mu2
        inc     <mudou
.mu2:   dex
        bpl     .mu
        CP4     <achcl,REG+56
        CP4     <achcl,<cl
        CP4     REG+60,<size
        ldx     #55
.n:     lda     REG,x
        sta     NOME,x
        dex
        bpl     .n
        stz     <isdir
        lda     <mudou                  ; favorito com endereco velho: acerta
        beq     .ab
        jsr     ehfav
        bcc     .ab
        stx     <ent
        jsr     escreve
        CP4     REG+56,<cl
.ab:    jmp     abre
; depois de uma recusa ou de nao achar: a lista pode ter sido usada como rascunho
refaz:  lda     <regp
        bne     .r
        jmp     refaz1
.r:     stz     <regp
        jsr     rodlis
        lda     <bmod
        beq     .n
        cmp     #2
        bcc     .b
        beq     .f
        jmp     listarec
.f:     jmp     listafav
.b:     jmp     procura
.n:     lda     <sel
        sta     <selv
        jmp     entra
; a entrada em [ptr] e o jogo de REG? C=1 para parar
casalvo:ldx     #54
.n:     lda     NOME,x
        cmp     REG,x
        bne     .nao
        dex
        bpl     .n
        ldy     #28
        clx
.t:     lda     [ptr],y
        cmp     REG+60,x
        bne     .nao
        iny
        inx
        cpx     #4
        bne     .t
        ldy     #26                     ; mesmo lugar: e ele. Outro lugar: serve o primeiro
        lda     [ptr],y
        cmp     REG+56
        bne     .out
        iny
        lda     [ptr],y
        cmp     REG+57
        bne     .out
        ldy     #20
        lda     [ptr],y
        cmp     REG+58
        bne     .out
        iny
        lda     [ptr],y
        cmp     REG+59
        bne     .out
        jsr     .pega
        sec
        rts
.out:   lda     <achou
        bne     .nao
        jsr     .pega
.nao:   clc
        rts
.pega:  lda     #1
        sta     <achou
        ldy     #26
        lda     [ptr],y
        sta     <achcl
        iny
        lda     [ptr],y
        sta     <achcl+1
        ldy     #20
        lda     [ptr],y
        sta     <achcl+2
        iny
        lda     [ptr],y
        sta     <achcl+3
        rts

; ------------------------------------------------ Como usar (paginas) e Sobre (creditos), na tela toda
sobre:  jsr     apabar
        lda     #t_sob2-t_sob
        jsr     sobpag
.w2:    jsr     quadro
        lda     <new
        and     #$07
        beq     .w2
        jmp     sobsai
comousa:jsr     apabar
        stz     TPAG
.p:     ldx     TPAG
        lda     t_cup,x
        jsr     sobpag
        lda     #2                      ; numero da pagina, com as setas
        ldx     #26
        jsr     setpos
        lda     TPAG
        beq     .e0
        lda     #L_ESQ
        bra     .e1
.e0:    lda     #' '
.e1:    jsr     putc
        lda     TPAG
        clc
        adc     #'1'
        jsr     putc
        lda     #'/'
        jsr     putc
        lda     #'0'+NCU
        jsr     putc
        lda     TPAG
        cmp     #NCU-1
        beq     .w
        lda     #L_DIR
        jsr     putc
.w:     jsr     quadro
        lda     <new
        bit     #$06                    ; II ou SELECT fecham
        bne     sobsai
        bit     #$01                    ; I: a proxima; da ultima, a primeira
        bne     .i
        bit     #$20
        bne     .d
        bit     #$80
        beq     .w
        lda     TPAG
        beq     .w
        dec     TPAG
        bra     .p
.d:     lda     TPAG
        cmp     #NCU-1
        beq     .w
.i:     inc     TPAG
        lda     TPAG
        cmp     #NCU
        bne     .p
        stz     TPAG
        bra     .p
sobsai: lda     #0                      ; refaz a tela e volta ao menu
        tax
        jsr     setpos
        tia     g_mapa,VDC_DL,2048
        jsr     rodlis
        lda     #$FF
        sta     <miolo
        lda     #0
        jsr     poemio
        stz     <velha
        jmp     opcvol
sobpag: sta     <rec
        lda     #low(C_N)
        ldx     #high(C_N)
        jsr     conja
        lda     #5
        sta     <li
.l:     lda     <li
        ldx     #0
        ldy     #32
        jsr     brancos
        inc     <li
        lda     <li
        cmp     #29
        bne     .l
        lda     #27
        ldx     #0
        jsr     setpos
        tia     g_rods,VDC_DL,128
        lda     #2                      ; sem numero de pagina
        ldx     #24
        ldy     #7
        jsr     brancos
        lda     <rec
        cmp     #t_sob2-t_sob
        bne     .t
        lda     #27                     ; nos creditos so ha "volta"
        ldx     #1
        ldy     #17
        jsr     brancos
        lda     #28
        ldx     #1
        ldy     #17
        jsr     brancos
.t:     ldy     <rec                    ; linha (bit 7: fraca), texto
        lda     t_sob,y
        beq     .x
        tax
        lda     #high(C_N)
        cpx     #$80
        bcc     .n
        lda     #high(C_F)
.n:     sta     <conj+1
        stz     <conj
        txa
        and     #$7F
        ldx     #1
        jsr     setpos
        ldy     <rec
        lda     t_sob+1,y
        ldx     t_sob+2,y
        jsr     puts
        inc     <rec
        inc     <rec
        inc     <rec
        bra     .t
.x:     rts
LSOB    .macro
        db      \1
        dw      \2
        .endm
t_sob:
t_cu1:
        LSOB    133,cu_1a
        LSOB    136,cu_1b
        LSOB    10,cu_1c
        LSOB    12,cu_1d
        LSOB    14,cu_1e
        LSOB    16,cu_1f
        LSOB    19,cu_1g
        LSOB    21,cu_1h
        LSOB    23,cu_1i
        db      0
t_cu2:
        LSOB    133,cu_2a
        LSOB    8,cu_2b
        LSOB    10,cu_2c
        LSOB    12,cu_2d
        LSOB    14,cu_2e
        LSOB    16,cu_2f
        LSOB    147,cu_2g
        LSOB    21,cu_2h
        LSOB    23,cu_2i
        LSOB    25,cu_2j
        db      0
t_cu3:
        LSOB    133,cu_3a
        LSOB    8,cu_3b
        LSOB    10,cu_3c
        LSOB    12,cu_3d
        LSOB    143,cu_bom
        LSOB    17,cu_3e
        LSOB    19,cu_3f
        LSOB    21,cu_3g
        LSOB    23,cu_3h
        LSOB    25,cu_3i
        db      0
t_cu4:
        LSOB    133,cu_4a
        LSOB    8,cu_4b
        LSOB    10,cu_4c
        LSOB    12,cu_4d
        LSOB    14,cu_4e
        LSOB    145,cu_bom
        LSOB    19,cu_4f
        LSOB    21,cu_4g
        LSOB    23,cu_4h
        db      0
t_cu5:
        LSOB    133,cu_5a
        LSOB    8,cu_5b
        LSOB    11,cu_5c
        LSOB    13,cu_5d
        LSOB    15,cu_5e
        LSOB    17,cu_5f
        LSOB    148,cu_bom
        LSOB    22,cu_5g
        LSOB    24,s_dic2
        db      0
t_cu6:
        LSOB    133,cu_6a
        LSOB    8,cu_6b
        LSOB    10,cu_6c
        LSOB    13,cu_6d
        LSOB    15,cu_6e
        LSOB    18,cu_6f
        LSOB    20,cu_6g
        LSOB    22,cu_6h
        LSOB    25,cu_6i
        db      0
t_sob2:
        LSOB    6,s_ver
        LSOB    136,sob2_1
        LSOB    139,sob2_2
        LSOB    13,sob2_3
        LSOB    15,sob2_4
        LSOB    146,sob2_5
        LSOB    20,sob2_6
        LSOB    22,sob2_7
        LSOB    153,sob2_8
        db      0

NCU     =       6                       ; paginas de Como usar
t_cup:  db      t_cu1-t_sob,t_cu2-t_sob,t_cu3-t_sob,t_cu4-t_sob,t_cu5-t_sob,t_cu6-t_sob

; ------------------------------------------------ menu (toque em SELECT)
opcoes: stz     <opc
opcvol: stz     <est
        lda     <tema
        sta     <tema0
        lda     <ling
        sta     <ling0
        lda     SOMD
        sta     SOMD0
opcred:
        jsr     apabar
        lda     #low(s_topc)
        ldx     #high(s_topc)
        jsr     titsub
        jsr     limlis
        lda     #2                      ; sem numero de pagina
        ldx     #24
        ldy     #7
        jsr     brancos
        lda     #27
        ldx     #0
        jsr     setpos
        tia     g_rodo,VDC_DL,128
        ldx     #8
.d:     phx
        lda     #low(C_N)
        ldy     #high(C_N)
        jsr     opit
        plx
        dex
        bpl     .d
.marca: ldx     <opc
        lda     #low(C_S)
        ldy     #high(C_S)
        jsr     opit
        lda     <opc                    ; barra: y = 118 + 12*item
        asl     a
        clc
        adc     <opc
        asl     a
        asl     a
        adc     #118
        jsr     poebar2
        jsr     limpan
        lda     <opc
        asl     a
        sta     <t1
        asl     a
        clc
        adc     <t1
        sta     <rec
        lda     #low(C_P)
        ldx     #high(C_P)
        jsr     conja
        lda     #23
        jsr     .txt
        lda     #24
        jsr     .txt
        lda     #low(C_PF)
        ldx     #high(C_PF)
        jsr     conja
        lda     #26
        jsr     .txt
.laco:  jsr     quadro
        lda     <new
        beq     .laco
        bit     #$50
        beq     .bts
        pha
        ldx     <opc
        lda     #low(C_N)
        ldy     #high(C_N)
        jsr     opit
        pla
        bit     #$10
        beq     .ba
        dec     <opc
        bmi     .bu
        jmp     .marca
.bu:    lda     #8
        sta     <opc
        jmp     .marca
.ba:    inc     <opc
        lda     <opc
        cmp     #9
        bcs     .bz
        jmp     .marca
.bz:    stz     <opc
        jmp     .marca
.bts:   bit     #$01
        bne     .abre
        bit     #$06                    ; II ou SELECT fecham
        beq     .laco
        jsr     .guarda
        jsr     rodlis
        jmp     refaz1
.abre:  lda     <opc
        cmp     #5
        bne     .nl
        jsr     troca
        jmp     opcred
.nl:    cmp     #6
        bne     .ns
        lda     SOMD
        eor     #1
        sta     SOMD
        beq     .li
        jsr     somsil
        jmp     .marca
.li:    ldx     #S_MAR
        jsr     toca
        jmp     .marca
.ns:    cmp     #4
        bne     .sai
        inc     <tema
        lda     <tema
        cmp     #3
        bne     .t
        stz     <tema
.t:     jsr     pinta
        jmp     .marca
.sai:   jsr     .guarda
        jsr     rodlis
        lda     <opc
        beq     .o0
        cmp     #1
        beq     .o1
        cmp     #2
        beq     .o2
        cmp     #7
        beq     .o8
        cmp     #8
        beq     .o5
        jmp     teclado
.o8:    jmp     comousa
.o5:    jmp     sobre
.o0:    jmp     listafav
.o1:    jmp     listarec
.o2:    jmp     ultimo
.guarda:lda     <tema                   ; so grava se mudou
        cmp     <tema0
        bne     .gs
        lda     <ling
        cmp     <ling0
        bne     .gs
        lda     SOMD
        cmp     SOMD0
        beq     .gx
.gs:    jmp     salvat
.gx:    rts
.txt:   ldx     #1
        jsr     setpos
        ldy     <rec
        inc     <rec
        inc     <rec
        lda     t_opc,y
        ldx     t_opc+1,y
        jmp     puts
; item X das opcoes, nas letras Y:A
opit:   sta     <conj                   ; linhas de 12 pontos, como na lista: as impares ficam em dois blocos
        sty     <conj+1
        stx     <rec
        txa
        lsr     a
        php
        clc
        adc     <rec
        adc     #7
        sta     <t1
        plp
        bcc     .um
        lda     #$70
        sta     <conj
        jsr     .um
        lda     #$E0
        sta     <conj
        inc     <t1
.um:    lda     <t1
        ldx     #1
        jsr     setpos
        lda     <rec
        asl     a
        tay
        lda     t_nome,y
        ldx     t_nome+1,y
        jsr     puts
        ldx     <rec
        cpx     #5
        bne     .y
        lda     #low(o_l)
        ldx     #high(o_l)
        jmp     puts
.y:     cpx     #6
        bne     .z
        lda     #low(o_son)
        ldx     #high(o_son)
        ldy     SOMD
        beq     .pz
        lda     #low(o_soff)
        ldx     #high(o_soff)
.pz:    jmp     puts
.z:     cpx     #4
        bne     .x
        lda     <tema
        asl     a
        tay
        lda     t_tema,y
        ldx     t_tema+1,y
        jsr     puts
.x:     rts
t_nome: dw      o_0,o_1,o_2,o_3,o_4,o_6,o_7,o_8,o_5
t_tema: dw      o_t0,o_t1,o_t2
t_opc:  dw      o_0a,o_0b,o_0c,o_1a,o_nad,o_1c,o_2a,o_nad,o_2c,o_3a,o_nad,o_3c,o_4a,o_nad,o_4c,o_6a,o_6b,o_4c,o_7a,o_nad,o_4c,o_8a,o_nad,o_nad,o_5a,o_nad,s_ver
o_nad:  db      0
s_pced: db      "PCED"
s_dad:  db      "PCE-PLUS DADOS 1"
s_arqd: db      "DADOS   DAT"

; ---- tela das trapacas do jogo escolhido
trapas: stz     <est
        jsr     carrega
        jsr     trpconf
        beq     .ver
        lda     #low(e_tver)
        ldx     #high(e_tver)
        jsr     aviso
.vfic:  jsr     atual
        lda     #1
        sta     FSEL
        jmp     fichav
.ver:   ldx     #11
.g:     lda     TCHV,x
        sta     TOLD,x
        dex
        bpl     .g
        jsr     trpsou
        beq     .mes
        ldx     #5
.n:     lda     THDR,x
        sta     TCHV,x
        stz     TBIT,x
        dex
        bpl     .n
.mes:   stz     TMOD
        jsr     trpvar
        stz     TPAG
        stz     TLIN
.tela:  jsr     apabar
        lda     #low(C_F)
        ldx     #high(C_F)
        jsr     conja
        lda     #5
        sta     <li
.lm:    lda     <li
        ldx     #0
        ldy     #32
        jsr     brancos
        inc     <li
        lda     <li
        cmp     #27
        bne     .lm
        lda     #5                      ; nome do jogo
        ldx     #1
        jsr     setpos
        clx
.nm:    lda     NOME,x
        beq     .nf
        jsr     putc
        inx
        cpx     #30
        bne     .nm
.nf:    lda     #27
        ldx     #0
        jsr     setpos
        tia     g_rodt,VDC_DL,128
        jsr     trpnum
        jsr     trpval
        lda     TPAG
        jsr     trppag
        beq     .lok
        lda     #low(e_car2)
        ldx     #high(e_car2)
        jsr     aviso
        jmp     .sai
.lok:   sec                             ; quantas nesta pagina
        lda     TN
        ldx     TPAG
        beq     .q
.q1:    sbc     #9
        dex
        bne     .q1
.q:     cmp     #10
        bcc     .q2
        lda     #9
.q2:    sta     TNP
        lda     TLIN
        cmp     TNP
        bcc     .q3
        lda     TNP
        dec     a
        sta     TLIN
.q3:    clx
.it:    phx
        lda     #high(C_N)
        jsr     trpit
        plx
        inx
        cpx     TNP
        bne     .it
.marca: ldx     TLIN
        lda     #high(C_S)
        jsr     trpit
        jsr     trpbar
.laco:  jsr     quadro
        lda     <new
        beq     .laco
        bit     #$F0
        beq     .bts
        pha
        ldx     TLIN
        lda     #high(C_N)
        jsr     trpit
        pla
        bit     #$10
        beq     .d1
        dec     TLIN
        bpl     .marca
        lda     TNP
        dec     a
        sta     TLIN
        bra     .marca
.d1:    bit     #$40
        beq     .d2
        inc     TLIN
        lda     TLIN
        cmp     TNP
        bne     .marca
        stz     TLIN
        bra     .marca
.d2:    bit     #$20
        beq     .d3
        jsr     trpnp                   ; direita: pagina seguinte
        dec     a
        cmp     TPAG
        beq     .marca
        inc     TPAG
        jmp     .tela
.d3:    lda     TPAG
        beq     .marca
        dec     TPAG
        jmp     .tela
.bts:   bit     #$01
        beq     .b2
        jsr     trptro
        jmp     .marca
.b2:    bit     #$06
        bne     .sai
        jsr     .fecha                  ; RUN: abre o jogo
        jsr     atual
        jmp     joga
.sai:   jsr     .fecha
        jmp     .vfic
; guarda, se mudou, e refaz a tela
.fecha: jsr     trpnada
        bne     .f1
        ldx     #5                      ; nada marcado num jogo novo: valem as de antes
.f0:    lda     TOLD,x
        cmp     TCHV,x
        bne     .volt
        dex
        bpl     .f0
.f1:    ldx     #11
.f2:    lda     TOLD,x
        cmp     TCHV,x
        bne     .grv
        dex
        bpl     .f2
        bra     .f3
.volt:  ldx     #11
.v1:    lda     TOLD,x
        sta     TCHV,x
        dex
        bpl     .v1
        bra     .f3
.grv:   jsr     salvat
.f3:    jsr     apabar
        lda     #0
        tax
        jsr     setpos
        tia     g_mapa,VDC_DL,2048
        jsr     rodlis
        lda     #$FF
        sta     <miolo
        lda     #0
        jsr     poemio
        stz     <velha
        rts
; A = paginas
trpnp:  lda     TN
        clc
        adc     #8
        clx
.l:     cmp     #9
        bcc     .x
        sbc     #9
        inx
        bra     .l
.x:     txa
        rts
; numero da pagina, no alto
trpnum: lda     #low(C_N)
        ldx     #high(C_N)
        jsr     conja
        lda     #2
        ldx     #24
        ldy     #7
        jsr     brancos
        jsr     trpnp
        cmp     #1
        beq     .x
        pha
        lda     #2
        ldx     #27
        jsr     setpos
        lda     TPAG
        clc
        adc     #'1'
        jsr     putc
        lda     #'/'
        jsr     putc
        pla
        clc
        adc     #'0'
        jsr     putc
.x:     rts
trpval: lda     #low(s_tval)
        ldx     #high(s_tval)
; recado A,X na linha 25
trprec: pha
        phx
        lda     #low(C_F)
        ldx     #high(C_F)
        jsr     conja
        lda     #25
        ldx     #1
        ldy     #30
        jsr     brancos
        lda     #25
        ldx     #1
        jsr     setpos
        plx
        pla
        jmp     puts
; X = linha da pagina: ptr = ficha dela
trpfic: lda     #low(SECTOR+16)
        sta     <ptr
        lda     #high(SECTOR+16)
        sta     <ptr+1
        cpx     #0
        beq     .x
.l:     jsr     trpprx
        dex
        bne     .l
.x:     rts
; X = linha da pagina: A = numero da trapaca
trpidx: txa
        ldy     TPAG
        beq     .x
.l:     clc
        adc     #9
        dey
        bne     .l
.x:     rts
; escreve a linha X nas letras A:0
trpit:  sta     <conj+1
        stz     <conj
        phx
        txa
        asl     a
        clc
        adc     #7
        ldx     #1
        jsr     setpos
        lda     #'['
        jsr     putc
        plx
        phx
        jsr     trpidx
        jsr     trpbit
        and     TBIT,x
        beq     .v
        lda     #'x'
        bra     .p
.v:     lda     #' '
.p:     jsr     putc
        lda     #']'
        jsr     putc
        lda     #' '
        jsr     putc
        plx
        jsr     trpfic
        lda     <ptr
        ldx     <ptr+1
        jmp     puts
; marca ou desmarca a linha escolhida
trptro: ldx     TLIN
        jsr     trpfic
        ldx     TLIN
        jsr     trpidx
        jsr     trpbit
        sta     TAUX
        and     TBIT,x
        bne     .tira
        ldy     #28
        lda     [ptr],y
        clc
        adc     TUSO
        cmp     THDR+8
        beq     .poe
        bcc     .poe
        lda     #low(e_tche)
        ldx     #high(e_tche)
        jmp     trprec
.tira:  sec
        lda     TUSO
        ldy     #28
        sbc     [ptr],y
.poe:   sta     TUSO
        lda     TBIT,x
        eor     TAUX
        sta     TBIT,x
        ldx     #S_MAR
        jsr     toca
        jmp     trpval
; barra na largura toda
trpbar: lda     TLIN
        asl     a
        asl     a
        asl     a
        asl     a
        clc
        adc     #118
        sta     <t1
        lda     #36
        sta     <t0
        clx
.l:     lda     <t1
        sta     TELAB,x
        stz     TELAB+1,x
        lda     <t0
        sta     TELAB+2,x
        stz     TELAB+3,x
        cpx     #56                     ; a ultima passa de 255
        bne     .n
        lda     #1
        sta     TELAB+3,x
        lda     #4
        sta     TELAB+2,x
        lda     #$E8
        bra     .t
.n:     lda     #$E4
        cpx     #0
        bne     .t
        lda     #$E0
.t:     sta     TELAB+4,x
        lda     #$01
        sta     TELAB+5,x
        stz     TELAB+6,x
        sta     TELAB+7,x
        lda     <t0
        clc
        adc     #32
        sta     <t0
        txa
        clc
        adc     #8
        tax
        cpx     #64
        bne     .l
        jmp     mandab


; ------------------------------------------------ idioma: bancos 4 (portugues) e 5 (ingles), sempre em $C000, com os textos nos mesmos lugares
troca:  lda     <ling
        eor     #1
        sta     <ling
        inc     a
        sta     <lingw
        jsr     apling
        lda     #low(TITULO)            ; titulos que ja estao na memoria
        ldx     #high(TITULO)
        jsr     trad
        lda     #low(TIT2)
        ldx     #high(TIT2)
        jsr     trad
        lda     #low(P_TIT)             ; de cima de tudo so ha "Inicio"
        ldx     #high(P_TIT)
        jmp     trad
; se as 18 letras em X:A sao um titulo nosso, em qualquer idioma, poe o do idioma de agora
trad:   sta     <tp
        stx     <tp+1
        ldx     #1
.b:     txa
        clc
        adc     #4
        tam     #6
        phx
        clx
.c:     cly
.d:     lda     [tp],y
        cmp     s_ini,x
        bne     .n
        inx
        iny
        cpy     #LARG
        bne     .d
        jsr     ban
        txa
        sec
        sbc     #LARG
        tax
        cly
.e:     lda     s_ini,x
        sta     [tp],y
        inx
        iny
        cpy     #LARG
        bne     .e
        plx
        rts
.n:     inx                             ; o titulo seguinte
        iny
        cpy     #LARG
        bne     .n
        cpx     #3*LARG
        bne     .c
        ldy     #6                      ; "Busca: "
.f:     lda     [tp],y
        cmp     s_bus2,y
        bne     .g
        dey
        bpl     .f
        jsr     ban
        ldy     #6
.h:     lda     s_bus2,y
        sta     [tp],y
        dey
        bpl     .h
        plx
        rts
.g:     plx
        dex
        bpl     .b
        jmp     ban
fimb3:
        .if     fimb3 > $C000
        .fail   Banco 3 grande demais
        .endif

; ================================================ bancos 4 e 5: textos e rodapes, feitos por montar.py a partir de textos.txt
        .bank   4
        .org    $C000
        .include "textos.s"
        .bank   5
        .org    $C000
        .include "textose.s"

