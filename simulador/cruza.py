"""Ponto guardado na versao anterior volta na nova? Argumentos do estados.py (versao nova); no ambiente: OF flash, OM menu, OD pasta dos .DAT e OA aprovados.json da versao anterior; Q=quantos jogos."""
import sys,os,random,subprocess,pathlib,json,concurrent.futures as cf
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True; import estados as X
OF,OM,OD=[os.environ[k] for k in ('OF','OM','OD')]; V={x['crc'] for x in json.load(open(os.environ['OA']))}
def velho(n,p):
    y={**os.environ,**{k:f'{OD}/{v}.DAT' for k,v in dict(CAPAS='CAPAS',DADOS='DADOS',TRAPACAS='TRAPACAS',FICHAS='FICHAS',FOTOS='FOTOS',ESTADO='ESTADOS',SALVO='SALVOS',SALVO2='SALVOS2').items()},'SALVO_PARTIDO':'1'}; subprocess.run(['python3',str(X.B/'simulador/cartao.py'),n+'.img',OM,str(p)],check=True,env=y)
def ida18(n,s):
    r=random.Random(s); q=2600; ev=X.AB+X.comeco(r)+X.acaso(r,1650,q-5)+X.fim(q,s,'14'); F=[]; Q=[q+X.SEG+k for k in X.K]; e=sorted(ev+[(z,'foto') for z in Q]+[(q+X.SEG+151,'fim')],key=lambda z:z[0])
    t=subprocess.run([X.sim,OF,n+'.img',n,','.join(f'{a}:{b}' for a,b in e),'jogo'],capture_output=True,text=True,env={**os.environ,'SDGRAVA':'1','FLASH_SAIDA':'/dev/null'}).stdout
    for z in Q: p=pathlib.Path(f'{n}-{z}.ppm'); F.append(p.read_bytes() if p.exists() else b''); p.exists() and p.unlink()
    return t,F
def f(a):
    i,p=a; n=f'z{i}'; velho(n,p); t,F=ida18(n,i); mp=X.mapa(n+'.img'); I=open(n+'.img','rb'); Y={}
    for k,arq in (('S','SALVOS'),('T','SALVOS2')):
        s=f'{n}.{arq}'; subprocess.run(['cp','-c',os.path.realpath(f'{OD}/{arq}.DAT'),s],check=True); os.chmod(s,0o644); h=open(s,'r+b')
        for sec,o in mp[k].items(): 
            if o>=os.path.getsize(s)//512: continue
            I.seek(sec*512); b=I.read(512)
            if any(b): h.seek(o*512); h.write(b)
        h.close(); Y['SALVO' if k=='S' else 'SALVO2']=os.path.abspath(s)
    X.cartao(n,p,**Y); t2,H=X.vem(n,i); d=X.dif(F,H); g=(X.gr(t),X.gr(t2)); X.limpa(n); return p.name,d,g
G=sorted((p for h,p in X.ACH.items() if h in V),key=lambda p:p.name); random.Random(5).shuffle(G); G=G[:int(os.environ.get('Q',60))]
with cf.ThreadPoolExecutor(10) as ex: L=list(ex.map(f,enumerate(G)))
ruim=[x for x in L if max(x[1])>.03 or x[2][0]<150]; print(len(L),'pontos da v0.18; voltam iguais',len(L)-len(ruim)); [print('  ',x) for x in ruim]
