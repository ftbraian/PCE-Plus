import sys; B=sys.argv[1]; s=open(B+'/menu/menu.s').read()
def r(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r('TROT    = $3000','''ESTOK   = $34CB                 ; 1 = este jogo abre com save state
ESTT    = $34CC                 ; ha trapacas
ESTC    = $34CD                 ; 4 primeiro cluster do ESTADO.DAT
ESTE    = $34DD                 ; ate onde a conferencia chegou
ESTL    = $34D1                 ; 4 primeiro bloco do SALVO.DAT
ESTA    = $34D5                 ; 8 parametros prontos: ler a marca, gravar o rascunho
TROT    = $3000''')
r('; ---- tela das trapacas do jogo escolhido\n',open('est0.s').read()+'; ---- tela das trapacas do jogo escolhido\n')
r('; ------------------------------------------------ apaga, grava e abre: daqui nao se volta ao menu\n',open('est1.s').read()+'; ------------------------------------------------ apaga, grava e abre: daqui nao se volta ao menu\n')
r('        jsr     regiao\n        jmp     parte\n','        lda     ESTOK\n        beq     .ne\n        jsr     estgra\n.ne:    jsr     regiao\n        jmp     parte\n')
r('        jsr     trpabre\n','        jsr     trpabre\n        jsr     estabre\n')
r('''trpdiz: lda     TROTN
        ora     TROTN+1
        beq     .x
''','''trpdiz: lda     ESTOK
        beq     .sn
        DIZ     20,2,C_N,s_cest
        bra     .se
.sn:    DIZ     20,2,C_N,s_sest
        lda     ESTE
        ora     #'0'
        jsr     putc
.se:    lda     ESTT
        beq     .x
''')
r('"PCE-PLUS v0.15"','"Teste de save state 2"')
r('"!MENU",0,0,0,"PCE"','"!TEST",0,0,0,"PCE"')
r('"o !MENU PCEPLUS.PCE"','"o !TESTE ESTADO.PCE"')
import os,shutil; os.makedirs('mt/menu',exist_ok=True)
for a in ('graficos.py','montar.py'): shutil.copy(B+'/menu/'+a,'mt/menu/'+a)
os.makedirs('mt/previa',exist_ok=True); shutil.copy(B+'/previa/previa.py','mt/previa/previa.py'); open('mt/menu/menu.s','w').write(s)
