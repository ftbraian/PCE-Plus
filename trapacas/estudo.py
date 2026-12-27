"""Estudo: codigos do acervo aplicados aos jogos, no simulador. Uso: estudo.py <pasta do projeto> <sim>, numa pasta com cht/, m1.pce e flm.bin"""
import re,json,pathlib,subprocess,os,sys,struct,collections,concurrent.futures as cf
B,sim=sys.argv[1:3]; W=os.path.abspath('tr'); S=os.getcwd(); p=json.load(open('cht/p.json'))
R={'J':'Japan','U':'USA'}; jog={}
for f in pathlib.Path(B+'/original').rglob('*.pce'):
    m=re.match(r'^(.*?) \(([JU])\)\.pce$',f.name)
    if m: jog[(m[1].lower(),R[m[2]])]=f
C={}
for i,n in enumerate(p):
    m=re.match(r'^(.*?) \((Japan|USA)[^)]*\)',n.split('/')[-1]); 
    if not m or (m[1].lower(),m[2]) not in jog: continue
    s=open(f'cht/{i}.cht',encoding='utf-8',errors='replace').read(); k=[]
    for v in re.findall(r'_code\s*=\s*"([^"]+)"',s):
        q=[re.fullmatch(r'1f([01][0-9a-f]{3}):([0-9a-f]{2})',x.lower()) for x in v.split('+')]
        if all(q): k+= [(int(x[1],16),int(x[2],16)) for x in q]
    if k: C.setdefault(jog[(m[1].lower(),m[2])],[]).extend(k)
def livre(b,n):                                      # espaco vazio no banco 0, longe dos vetores e do comeco
    best=None
    for v in (0xff,0):
        for m in re.finditer(bytes([v])+b'{%d,}'%(n+8),b[0x100:0x1ff0]):
            if best is None or len(m[0])>best[1]: best=(0x100+m.start()+4,len(m[0]))
    return best
def um(a):
    i,(f,cod)=a; d=f.read_bytes(); d=d[len(d)%8192:]; b=bytearray(d); vet=[0xffff & struct.unpack('<H',d[o:o+2])[0] for o in (0x1ff8,0x1ffe)]
    u=dict(cod); u=list(u.items())[:3]; n=5*len(u)+5; inv=0
    # jogos americanos vem com os bits invertidos em alguns arquivos: vetor de partida fora de E000-FFFF
    if vet[1]<0xe000: return f.name,'vetor estranho'
    l=livre(b[:8192],n)
    if not l: return f.name,'sem espaco'
    if vet[0]<0xe000: return f.name,'interrupcao fora do banco 0'
    c=b'\x48'+b''.join(bytes([0xa9,v,0x8d])+struct.pack('<H',0x2000+e) for e,v in u)+b'\x68\x4c'+struct.pack('<H',vet[0])
    b[l[0]:l[0]+len(c)]=c; b[0x1ff8:0x1ffa]=struct.pack('<H',0xe000+l[0]); o=[]
    for nome,x in (('o',d),('t',bytes(b))):
        g=f'{W}/{i}{nome}'; open(g+'.pce','wb').write(x)
        subprocess.run(['python3',B+'/simulador/cartao.py',g+'.img','m1.pce',g+'.pce'],check=True,cwd=S)
        subprocess.run([sim,'flm.bin',g+'.img',g,'150:01,154:0,200:01,204:0,1500:foto,1900:08,1910:0,2300:foto,2301:fim','jogo'],cwd=S,stdout=subprocess.DEVNULL,env={**os.environ,'DESPEJO':g+'.m','FLASH_SAIDA':'/dev/null'})
        try: ft=[open(f'{g}-{q}.ppm','rb').read() for q in (1500,2300)]
        except OSError: ft=[b'x']*2
        o.append((open(g+'.m','rb').read()[:8192],[len(set(z[i:i+3] for i in range(20,len(z),3)))>2 for z in ft],ft))
        for z in pathlib.Path(W).glob(f'{i}{nome}*'): z.unlink()
    ok=sum(o[1][0][e]==v for e,v in u); ant=sum(o[0][0][e]==v for e,v in u)
    r='roda, codigo aplicado' if o[1][1][1] and ok==len(u) else 'roda, codigo nem sempre fica' if o[1][1][1] else 'preta nos dois' if not o[0][1][1] else 'quebrou'
    return f.name,r,ok,ant,len(u)
with cf.ThreadPoolExecutor(16) as ex: r=list(ex.map(um,enumerate(sorted(C.items()))))
print(len(jog),'jogos (J)/(U) |',len(C),'com codigo de memoria'); print(collections.Counter(x[1] for x in r)); [print(x) for x in r if x[1] in('quebrou','preta nos dois','roda, codigo nem sempre fica')][:0]; print([x for x in r if x[1] in ('quebrou','roda, codigo nem sempre fica','interrupcao fora do banco 0')][:20])
