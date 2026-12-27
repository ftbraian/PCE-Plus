# Compara cada jogo puro com o mesmo jogo levando a nossa rotina, sem guardar nada: pega imagem estragada so pelo desvio. Uso: puro.py <aprovados.json> <resultado.json>, numa pasta de trabalho vazia. Acima de 0.2: olhar as fotos em cd/ (sorteio ou defeito?)
import sys,os,subprocess,random,json,zlib,pathlib,concurrent.futures as cf
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True; import avaliar as A
B=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); mot=bytes(A.E.motor(B+'/ferramentas/pceas')); D={}
for p in [q for z in ('original','colecao') for q in pathlib.Path(B,z).rglob('*.pce') if q.name[0]!='.']: d=p.read_bytes(); d=d[len(d)%8192:]; D['%08X'%zlib.crc32(d)]=d
os.makedirs('cd',exist_ok=True); open('cd/v.i','wb').truncate(1<<20)
def dif(u,v): return sum(x!=y for x,y in zip(u[15::9],v[15::9]))/(len(u[15::9])) if u and len(u)==len(v) else 1
def f(x):
    d=D[x['crc']]; pc=[(p,bytes.fromhex(b)) for p,b in x['pecas']] if 'pecas' in x else None; R=[]; g='cd/'+x['crc']
    for s in range(3):
        r=random.Random(50+s); ev=A.comeco(r)+A.acaso(r,1200,2400); Q=[700,1190,2000,2399]; F=[]
        for k,(fx,V) in enumerate(((A.flash(d),[0]),(A.liga(d,x['espaco'][0],x['regras'],mot,b'abcd',pc),range(-20,21,4)))):
            open(g+'.b','wb').write(fx); e=sorted(ev+[(q+v,'foto') for q in Q for v in V]+[(2500,'fim')],key=lambda z:z[0]); t=subprocess.run([B+'/ferramentas/sim',g+'.b','cd/v.i',g+'_%d%d'%(s,k),','.join(f'{z}:{b}' for z,b in e),'jogo'],capture_output=True,text=True,env={**os.environ,'FLASH_SAIDA':'/dev/null'}); fim='fim=1' in t.stdout
            F.append({q:[(lambda p:p.read_bytes() if p.exists() else b'')(pathlib.Path(f'{g}_{s}{k}-{q+v}.ppm')) for v in V] for q in Q})
            for q in Q:
                for v in V:
                    if k and v: 
                        z=pathlib.Path(f'{g}_{s}{k}-{q+v}.ppm'); z.exists() and z.unlink()
        R.append([round(min(dif(F[0][q][0],y) for y in F[1][q]),3) for q in Q]+[fim])
    os.unlink(g+'.b'); open('cmpd.txt','a').write(json.dumps([x['nome'],x['crc'],R])+chr(10)); return x,R
if __name__=='__main__':
    L=json.load(open(sys.argv[1])); 
    with cf.ProcessPoolExecutor(22) as ex: R=list(ex.map(f,L,chunksize=2))
    json.dump([(x['nome'],x['crc'],r) for x,r in R],open(sys.argv[2],'w')); print(len(R),'todas as fotos <5%:',sum(all(z<.05 for y in r for z in y[:4]) for _,r in R),'acabou mal',[x['nome'] for x,r in R if not all(y[4] for y in r)])
