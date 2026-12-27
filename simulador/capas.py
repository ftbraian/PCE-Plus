"""Provas das capas. Uso: capas.py <sim> <flash nova> <flash anterior> <programa.pce> <CAPAS.DAT> <ligacoes.json> <pasta de trabalho>
1) cada nome real mostra a capa certa (ou o desenho sem capa); 2) lista e botoes iguais a anterior; 3) arquivo de capas estragado nao atrapalha."""
import re, sys, os, json, struct, random, subprocess, pathlib, concurrent.futures as cf
sim, fn, fv, prog, cap, lig, W = [os.path.abspath(x) for x in sys.argv[1:8]]; aqui = pathlib.Path(__file__).resolve().parent; os.makedirs(W, exist_ok=True); os.chdir(W)
D = open(cap, 'rb').read(); nj, ns, nc = struct.unpack('<3H', D[16:22]); L = json.load(open(lig)); CN = sorted({v[0] for v in L.values() if v[0]}); v8 = lambda n: (n * 255 + 3) // 7
def capa(i):
    s = D[512 * (2 + ns) + i * 3584:][:3584]; pal = struct.unpack('<128H', s[3200:3456]); o = []
    for y in range(80):
        for x in range(80):
            b = (y >> 3) * 10 + (x >> 3); k = b * 32 + (y & 7) * 2; t = 7 - (x & 7); n = (s[k] >> t & 1) | (s[k + 1] >> t & 1) << 1 | (s[k + 16] >> t & 1) << 2 | (s[k + 17] >> t & 1) << 3
            w = pal[s[3456 + b] * 16 + n]; o.append((w >> 3 & 7, w >> 6 & 7, w & 7))
    return o
def foto(f, x0=0, y0=0, w=256, h=240):
    d = open(f, 'rb').read().split(b'\n', 3); X = int(d[1].split()[0]); r = d[3]; return b''.join(r[((y0 + y) * X + x0) * 3:((y0 + y) * X + x0 + w) * 3] for y in range(h))
n3 = lambda b: [tuple((b[i + k] * 7 + 127) // 255 for k in range(3)) for i in range(0, len(b), 3)]
def cartao(nome, itens, dat=cap, jogos=()):
    open(nome + '.i', 'w', encoding='utf-8').write('\n'.join(itens)); e = {**os.environ, 'ITENS': nome + '.i'}
    if dat: e['CAPAS'] = dat
    subprocess.run(['python3', str(aqui / 'cartao.py'), nome + '.img', prog, *jogos], check=True, env=e)
def roda(fl, img, rot, sai, *op):
    r = subprocess.run([sim, fl, img, sai, rot, 'jogo', *op], capture_output=True, text=True, env={**os.environ, 'FLASH_SAIDA': '/dev/null'}).stdout
    return r
limpo = lambda r: 'apagar=0 gravar=0' in r and 'gravacoes=0' in r and 'perdidas=0' in r
nomes = sorted(L); P = 12
def nomes_ok(k):
    x = nomes[k::P]; t = f'n{k}'; cartao(t, ['A ' + n for n in x]); chave = lambda n: ''.join(c if ord(c) < 127 else '?' for c in n)[:-4][:55].translate({i: i - 32 for i in range(97, 123)})
    o = sorted(x, key=chave); q = 160; rot = '100:01,104:0,'
    for i in range(len(o)): rot += f'{q}:foto,{q + 2}:40,{q + 5}:0,'; q += 28
    r = roda(fn, t + '.img', rot + f'{q}:fim', t); ruim = [] if limpo(r) else [r]; q = 160; sem = None
    for n in o:
        g = n3(foto(f'{t}-{q}.ppm', 160, 80, 80, 80)); os.remove(f'{t}-{q}.ppm'); q += 28
        if L[n][0]: certo = g == capa(CN.index(L[n][0]))
        else: sem = sem or g; certo = g == sem and len(set(g)) < 9
        if not certo: ruim.append(n)
    os.remove(t + '.img'); return len(o), ruim
def acaso(s):
    r = random.Random(s); q = 100; ant = '100:01,104:0,'; rot = '100:01,104:0,'; q = 140; t = f'a{s}'; f = []
    for _ in range(60):
        b = r.choice(['10', '40', '40', '20', '80', '40', '20', '02', '01']); n = r.choice([3, 4] if b in ('01', '02') else [3, 4, 30, 60]); w = r.choice([14, 20, 40] if b in ('01', '02') else [3, 5, 9, 14, 40]); rot += f'{q}:{b},{q + n}:0,'; ant += f'{q}:{b},{q + n}:0,'
        q += n + w; rot += f'{q - 1}:foto,'; ant += f'{q - 1}:foto,'; f.append(q - 1)
    for u in [int(x) for x in re.findall(r'(\d+):01,', ant)][1:]:    # ate a hora de abrir um jogo: desde a v0.15, o I mostra antes a ficha (provas em ficha.py)
        if 'apagou' in roda(fv, 'ac0.img', ant[:ant.index(f'{u}:01,')].replace(':foto', ':0') + f'{u}:01,{u + 4}:0,{u + 60}:fim', t + 'p'):
            rot, ant, f, q = rot[:rot.index(f'{u}:01,')], ant[:ant.index(f'{u}:01,')], [i for i in f if i < u], u; break
    a, b = roda(fn, 'ac.img', rot + f'{q}:fim', t + 'n'), roda(fv, 'ac0.img', ant + f'{q}:fim', t + 'v'); dif = 0
    for i in f:                                                   # tudo, menos o miolo do cartucho
        A, V = [foto(f'{t}{z}-{i}.ppm') for z in 'nv']; m = lambda z: b''.join(z[y * 768:y * 768 + 768] if not 80 <= y < 160 else z[y * 768:y * 768 + 480] + z[y * 768 + 720:y * 768 + 768] for y in range(216)); dif += m(A) != m(V)
        for z in 'nv': os.remove(f'{t}{z}-{i}.ppm')
    fim = lambda x: re.findall(r'apagou\[\w+-\w+\]|gravacoes=\d+|perdidas=\d+', x); return dif, (fim(a) == fim(b) and 'perdidas=0' in a) or (print(s, fim(a), fim(b)) or False), len(f)
def estrago(c):
    nome, d, op = c; dat = None
    if d is not None: dat = f'e-{nome}.dat'; open(dat, 'wb').write(d)
    cartao('e-' + nome, ['A ' + n for n in it], dat); r = roda(fn, f'e-{nome}.img', '100:01,104:0,180:foto,190:40,194:0,260:foto,261:fim', 'e-' + nome, *op); os.remove(f'e-{nome}.img')
    a, b = foto(f'e-{nome}-180.ppm', 8, 54, 136, 22), foto(f'e-{nome}-260.ppm', 8, 54, 136, 22); c = n3(foto(f'e-{nome}-260.ppm', 160, 80, 80, 80))
    return nome, limpo(r) and a != b, 'com capa' if len(set(c)) > 12 else 'sem capa'
if __name__ == '__main__':
    com = [n for n in nomes if L[n][0]]; it = random.Random(3).sample(com, 40) + ['Zz sem capa.pce']; it = ['Aaa ' + n if i > 40 else n for i, n in enumerate(it)]
    cartao('ac', [('D ' if i % 6 == 0 else 'A ') + n for i, n in enumerate(it)]); cartao('ac0', [('D ' if i % 6 == 0 else 'A ') + n for i, n in enumerate(it)])
    z = bytearray(D); z[1024 + 4:1024 + 512 * ns] = b''.join(b'\xff\xfe' + D[1030 + i * 8:1030 + i * 8 + 6] for i in range(64 * ns))[:512 * ns - 4]
    y = bytearray(D); y[18:20] = b'\xc8\0'
    E = [('sem', None, ()), ('vazio', b'', ()), ('marca', b'X' + D[1:], ()), ('cortado', D[:40000], ()), ('soinicio', D[:512], ()), ('numero', bytes(z), ()), ('lista', bytes(y), ()), ('ruido', D[:512] + random.Random(1).randbytes(300000), ())] + [(f'leitura{n}', D, (f'sderro={n}',)) for n in range(66, 90, 3)]
    with cf.ThreadPoolExecutor(12) as ex:
        a, b, c = [ex.map(f, x) for f, x in ((nomes_ok, range(P)), (acaso, range(48)), (estrago, E))]; a, b, c = list(a), list(b), list(c)
    print('nomes:', sum(x[0] for x in a), '| errados:', sum((x[1] for x in a), [])); print('acaso:', len(b), 'sequencias', sum(x[2] for x in b), 'fotos | fotos diferentes da versao anterior:', sum(x[0] for x in b), '| gravacoes iguais as da versao anterior:', sum(x[1] for x in b)); print('estragos:', c)
