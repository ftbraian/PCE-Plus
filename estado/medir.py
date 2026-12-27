import sys,os,json,random,struct,subprocess,pathlib,zlib,collections,concurrent.futures as cf
B,k,q=sys.argv[1],*map(int,sys.argv[2].split('/')); K=json.load(open('../dat/k.json'))['G']; C={}
sys.path.insert(0,B+'/trapacas')
import re
dat=open('../dat/no-intro.dat',encoding='utf-8',errors='replace').read(); ok={x.upper() for x in re.findall(r'crc ([0-9A-Fa-f]{8})',dat)}
for p in sorted(pathlib.Path(B+'/original').rglob('*')):
    if p.suffix.lower()=='.pce' and p.name[0]!='.':
        d=p.read_bytes(); d=d[len(d)%8192:]; h='%08X'%zlib.crc32(d)
        if h in ok: C.setdefault(h,(p.name,d))
L=sorted(C.values())[k::q]; base=bytearray(open('../flm.bin','rb').read()); T=open('sd.img','rb') if 0 else None
SQ,LQ=1500,300; J=[]
def ent(q0,seed,n=420):                              # botoes depois do ponto: iguais nas duas partidas
    r=random.Random(seed); s='';q=q0+6
    while q<q0+n: a=r.choice(['01','20','40','80','10','21','02','00']); w=r.randint(8,40); s+=f'{q}:{a},'; q+=w
    return s
def um(x):
    i,(n,d)=x; f=bytearray(base); f[0x180000:0x280000]=b'\xff'*0x100000
    if len(d)==384<<10: f[0x180000:0x1c0000]=d[:0x40000]; f[0x1c0000:0x200000]=d[:0x40000]; f[0x200000:0x220000]=d[0x40000:]; f[0x220000:0x240000]=d[0x40000:]; f[0x240000:0x260000]=d[0x40000:]; f[0x260000:0x280000]=d[0x40000:]
    else:
        e=d
        while len(e)<1<<20: e+=e[:len(d)]
        f[0x180000:0x180000+max(len(d),1<<20)]=e[:max(len(d),1<<20)]
    g=f'g{k}-{i}'; open(g+'.bin','wb').write(f); pre=''.join(f'{q}:08,{q+6}:0,' for q in (260,420,560,700,840,980))+''.join(f'{q}:01,{q+6}:0,' for q in (620,770,910,1050,1150,1250,1350))
    pre=','.join(sorted(pre.strip(',').split(','),key=lambda z:int(z.split(':')[0])))+','
    def go(nome,rot,**e):
        r=subprocess.run(['./sime',g+'.bin','../fi/w/nada.img',g+nome,rot,'jogo'],capture_output=True,text=True,env={**os.environ,'FLASH_SAIDA':'/dev/null','DESPEJO':g+nome+'.m',**e}).stdout; return r
    R={}; F=(30,150,400); junta=lambda t:','.join(sorted(t.strip(',').split(','),key=lambda z:int(z.split(':')[0])))
    cor=lambda z:len(set(z[j:j+3] for j in range(15,len(z),3)))
    try:
        go('t',junta(pre+ent(1420,i+5000,1500))+',2950:fim',ESPIA=g+'.t'); t=open(g+'.t','rb').read(); N=len(t)//8272      # aprende em outra partida
        if N<40: return n,len(d),'sem aviso de quadro'
        am=[(struct.unpack('<20i',t[o:o+80]),t[o+80:o+8272]) for o in range(0,N*8272,8272)]; am=am[N//4:]; ap={}
        for v in list(range(5,16))+[19]:
            col=[a[0][v]&0xffff for a in am]
            if len(set(col))==1: ap[v]=('c',col[0]); continue
            c=[a for a in range(8191) if a>>8!=1]
            for a in am:
                x=a[0][v]&0xffff; mk=0x1ff if v==8 else 0x3ff if v in(6,7) else 0xffff
                c=[z for z in c if (a[1][z]|a[1][z+1]<<8)&mk==x&mk]
                if not c: break
            if c: ap[v]=('s',c[0]); continue
            c=[z for z in range(8192) if z>>8!=1]; hi={x>>8 for x in col}
            if len(hi)==1:                                        # so a metade baixa muda
                for a in am:
                    x=a[0][v]&255; c=[z for z in c if a[1][z]==x]
                    if not c: break
                if c: ap[v]=('b',c[0],hi.pop()<<8)
        R['falta']=[v for v in list(range(5,16))+[19] if v not in ap]
        for k2,SQ in enumerate((1500,2300)):
            meio=ent(1420,i+99,SQ-1440) if SQ>1500 else ''
            s=go('r',junta(pre+meio+ent(SQ,i)+','.join(f'{SQ+a}:foto' for a in F))+f',{SQ+421}:fim',SALVA=f'{SQ}:{g}.e')
            if 'estado=1' not in s: R[k2]='sem aviso'; continue
            fr=[open(f'{g}r-{SQ+a}.ppm','rb').read() for a in F]
            if max(map(cor,fr))<4: R[k2]='tela vazia'; continue
            E=bytearray(open(g+'.e','rb').read()); o=8192+65536+1024+16; assert struct.unpack('<i',E[o+20:o+24])[0]<65536
            rm=E[:8192]; mk=0; lido=bytes(E)
            for v,x in ap.items():
                z=x[1] if x[0]=='c' else rm[x[1]]|(rm[x[1]+1]<<8 if x[0]=='s' else x[2]); E[o+v*4:o+v*4+4]=struct.pack('<i',z); mk|=1<<v
            open(g+'.a','wb').write(E); q={}
            for m_,arq,b in (('tudo','.e',0x1ffffff),('leitura','.e',0),('deduz','.a',mk)):
                s=go(m_,junta(ent(LQ,i)+','.join(f'{LQ+a}:foto' for a in F))+f',{LQ+421}:fim',CARREGA=f'{LQ}:{g}{arq}:{b:x}')
                if 'estado=2' not in s: q[m_]=9; continue
                fo=[open(f'{g}{m_}-{LQ+a}.ppm','rb').read() for a in F]
                q[m_]=max(sum(a!=b for a,b in zip(x[::3],y[::3]))/(len(x)//3) if len(x)==len(y) else 1 for x,y in zip(fr[:2],fo[:2]))
            R[k2]=q
        return n,len(d),R
    except Exception as e: return n,len(d),'erro '+repr(e)[:80]
    finally:
        for z in pathlib.Path('.').glob(g+'*'): z.unlink()
open('../fi/w/nada.img','ab').close() if os.path.exists('../fi/w') else None
with cf.ThreadPoolExecutor(5) as ex: R=list(ex.map(um,enumerate(L)))
json.dump(R,open(f'r{k}.json','w'))
