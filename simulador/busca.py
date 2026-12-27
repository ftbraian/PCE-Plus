"""Provas da busca. Uso: busca.py <sim> <flash.bin> <programa.pce> <cartao.img completo> <pasta com os mesmos arquivos> <pasta de trabalho>
O cartao tem de ter a colecao em pastas, na mesma arrumacao da pasta indicada. Precisa de jogos chamados R-Type."""
import sys, os, re, struct, random, subprocess, pathlib, concurrent.futures as cf
sim, fl, prog, img, orig, W = [os.path.abspath(x) for x in sys.argv[1:7]]; aqui = pathlib.Path(__file__).resolve().parent; os.makedirs(W, exist_ok=True); os.chdir(W)
T = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
def escreve(txt, q, l=0, c=0, d=6):
    r = ''
    def b(x):
        nonlocal r, q
        r += f'{q}:{x},{q + d // 2}:0,'; q += d
    for ch in txt:
        L, C = (4, c) if ch == ' ' else divmod(T.index(ch), 9)
        for _ in range(abs(L - l)): b('40' if L > l else '10')
        for _ in range(abs(C - c)): b('20' if C > c else '80')
        l, c = L, C; b('01')
    return r, q
def busca(txt, q=160):                                             # segura SELECT, escreve, RUN
    r, q2 = escreve(txt, q + 60); return f'{q}:04,{q + 45}:0,' + r + f'{q2 + 4}:08,{q2 + 8}:0,', q2 + 10
def roda(cart, rot, nome, *op, flash='/dev/null'):
    s = subprocess.run([sim, fl, cart, nome, rot, 'jogo', *op], capture_output=True, text=True, env={**os.environ, 'DESPEJO': nome + '.m', 'FLASH_SAIDA': flash}).stdout
    d = open(nome + '.m', 'rb').read(); os.remove(nome + '.m'); return s, d[:8192], d[8192:]
def lista(ram, v, m=0xffff):
    tot = struct.unpack('<H', ram[0x90:0x92])[0]; o = []
    if ram[0x1BA4] == 2 and ram[0x1BA7:0x1BA9] == b'\0\0': return o   # nada combinou: ORD ainda tem a leitura anterior
    for k in struct.unpack(f'<{tot}H', ram[0x1600:0x1600 + tot * 2]):
        k &= m; assert k < 512, ('ORD com marca', hex(k), tot, ram[0x1BA2:0x1BB3].hex())
        f = v[0x8000 + k * 64:][:64]; p = v[0x8000 + (511 - f[63]) * 64:][:55]
        o.append((f[:55].split(b'\0')[0].decode(), p.split(b'\0')[0].decode('latin1').strip(), struct.unpack('<I', f[60:63] + b'\0')[0]))
    return o
vis = lambda n: ''.join(c if ord(c) < 127 else '?' for c in n)[:55]; norm = lambda n: re.sub('[^A-Z0-9]', '', n.upper()); limpo = lambda s: 'apagar=0 gravar=0' in s and 'gravacoes=0' in s and 'perdidas=0' in s
A = [(vis(p.name[:-4]), vis(p.parent.name) if p.parent != pathlib.Path(orig) else 'In\x82cio', p.stat().st_size) for p in pathlib.Path(orig).rglob('*') if p.is_file() and p.name.lower().endswith('.pce') and p.name[0] != '.']
esp = lambda q: sorted((a for a in A if all(w in norm(a[0]) for w in q.split())), key=lambda a: a[0].upper())
def textos():
    r = random.Random(5); t = ['RTYPE', 'R TYPE', 'KNIGHT RIDER', 'STREET FIGHTER 2', 'BOMBERMAN 94', 'ZZZQ', 'PCEPLUS', 'MENU', '240P', 'SOLDIER SUPER', 'ESCONDIDO', 'A B C D E F G H ', 'XXXXXXXXXXXXXXXX']
    while len(t) < 36:
        n = norm(r.choice(A)[0]); i = r.randrange(max(1, len(n) - 4)); t.append(n[i:i + r.choice([3, 4, 6, 9])])
    return t
def um(i):
    t = tx[i]; r, q = busca(t); s, ram, v = roda(img, r + f'{q + 1500}:fim', f'q{i}'); g, e = lista(ram, v), esp(t.strip())
    ok = limpo(s) and sorted(g) == sorted(e) and [x[0].upper() for x in g] == [x[0].upper() for x in e]
    return t, len(e), ok or (len(g), [x for x in g if x not in e][:3], [x for x in e if x not in g][:3], s)
def foto(n, q): d = open(f'{n}-{q}.ppm', 'rb').read(); os.remove(f'{n}-{q}.ppm'); return d
def volta(modo):                                                   # entra na 3a pasta, vai a pagina 3, linha 4; busca; sai: tem de estar no mesmo lugar
    q = 150; r = ''
    for b in ('40', '40', '01', '20', '20', '40', '40', '40'): r += f'{q}:{b},{q + 4}:0,'; q += 30
    q += 60; a = q; r += f'{q}:foto,'; q += 10
    if modo == 'nada': r += f'{q}:04,{q + 45}:0,{q + 60}:02,{q + 64}:0,'; q += 70
    else:
        t, q = busca('RTYPE' if modo != 'nenhum' else 'QQQ', q); r += t
        if modo == 'para': r += f'{q + 12}:02,{q + 16}:0,'; q += 40
        elif modo == 'nenhum': r += f'{q + 900}:01,{q + 904}:0,'; q += 930
        else: r += f'{q + 900}:02,{q + 904}:0,'; q += 930
        r += f'{q}:02,{q + 90}:0,{q + 100}:02,{q + 104}:0,'; q += 110  # segura II: apaga tudo, sem fechar; outro toque fecha
    s, _, _ = roda(img, r + f'{q + 150}:foto,{q + 151}:fim', 'v' + modo); return modo, limpo(s) and foto('v' + modo, a) == foto('v' + modo, q + 150)
def tema(_):                                                       # SELECT abre as opcoes; SELECT com outro botao, nao; o tema muda e volta
    r = '160:foto,165:04,170:0,200:foto,205:02,209:0,260:foto,270:04,273:44,276:0,320:10,324:0,380:foto,381:fim'; roda(img, r, 'te'); f = [foto('te', q) for q in (160, 200, 260, 380)]
    return 'opcoes', f[0] == f[2] == f[3] and f[1] != f[0]
def abre(modo):                                                    # o jogo aberto pelo resultado fica igual ao arquivo (20: o desvio do save state)
    n, p = {'lista': ('R-Type (J)', 0), 'outra': ('Bomberman \'94 (J)', 0)}[modo]; e = esp(norm(n)); k = [x[0] for x in e].index(n); r, q = busca(norm(n)[:16]); q += 900
    for _ in range(k): r += f'{q}:40,{q + 4}:0,'; q += 12
    s, _, _ = roda(img, r + f'{q}:01,{q + 4}:0,{q + 60}:01,{q + 64}:0,{q + 2500}:fim', 'ab' + modo, flash='ab' + modo + '.f'); d = open(next(pathlib.Path(orig).rglob(n + '.pce')), 'rb').read(); d = d[len(d) % 8192:]; f = open('ab' + modo + '.f', 'rb').read(); os.remove('ab' + modo + '.f')
    m = f[0x180000:0x180000 + len(d)]; dif = sum(a != b for a, b in zip(m, d)); return 'abre ' + n, (dif <= 1 or dif == 20) and 'cfg=03 map=43' in s or (dif, s)
def cartao(nome, itens, **e):
    open(nome + '.i', 'w').write('\n'.join(itens)); subprocess.run(['python3', str(aqui / 'cartao.py'), nome + '.img', prog], check=True, env={**os.environ, 'ITENS': nome + '.i', **e}); return nome + '.img'
def cheio(c):
    nome, itens, txt, n = c; im = cartao(nome, itens); r, q = busca(txt); s, ram, v = roda(im, r + f'{q + 2500}:foto,{q + 2501}:02,{q + 2505}:0,{q + 2600}:fim', nome); g = lista(ram, v, 0x1ff); foto(nome, q + 2500); os.remove(im)
    return nome, limpo(s) and len(g) == n and ram[0xDF] == (n != len(itens)) or (len(g), ram[0xDF], s)
def erro(n):                                                       # leitura que falha no meio: avisa ou recupera, nunca grava nem trava
    r, q = busca('RTYPE'); s, ram, v = roda(img, r + f'{q + 1200}:02,{q + 1204}:0,{q + 1300}:fim', f'e{n}', f'sderro={n}'); g = lista(ram, v, 0x1ff); return f'erro {n}', limpo(s) and all(x in A for x in g) and (g == esp('RTYPE') or ram[0xDF] == 2 or sorted(g) == sorted(esp('RTYPE'))) or (len(g), ram[0xDF], s)
def vivo(sem):                                                     # escreve e apaga ao acaso, tambem durante a leitura; a contagem, os 3 nomes e a lista tem de estar certos
    r = random.Random(1000 + sem); n = f'l{sem}'; q = 220; rot = '160:04,205:0,'; t = ''; l = c = 0; alvo = r.choice(['RTYPE', 'STREET FIGHTER', 'BOMBERMAN 94', 'SOLDIER', 'ER', 'OU', 'NINJA', 'Q9X']) if sem % 2 else norm(r.choice(A)[0])[:r.randint(2, 7)]; certo = False
    for _ in range(r.randint(3, 14)):
        if t and r.random() < .3: rot += f'{q}:02,{q + 3}:0,'; q += 6; t = t[:-1]
        else:
            ch = alvo[len(t)] if len(t) < len(alvo) and alvo.startswith(t) else r.choice('AERSOT ')
            if len(t) == 16 or ch == ' ' and (not t or t[-1] == ' '): continue
            x, q = escreve(ch, q, l, c); rot += x; L, C = (4, c) if ch == ' ' else divmod(T.index(ch), 9); l, c = L, C; t += ch
        q += r.choice([0, 0, 3, 20, 60, 400])
    lis = r.random() < .5 and t.strip(); 
    if lis: rot += f'{q}:08,{q + 3}:0,'; q += 4
    q += 2600; s, ram, v = roda(img, rot + f'{q}:fim', n); e = esp(t); fn, = struct.unpack('<H', ram[0x1BA7:0x1BA9]); let = len(t.replace(' ', ''))
    if lis and ram[0xDF] == 1: g = lista(ram, v); ok = len(e) > 400 and 400 < len(g) == fn and set(g) <= set(e)   # nao coube: avisa e mostra o que coube
    elif lis: g = lista(ram, v); ok = (sorted(g) == sorted(e) and [x[0].upper() for x in g] == [x[0].upper() for x in e]) if e else fn == 0
    elif let < 2: ok = ram[0x1BA4] == 0
    else: p = [v[0x8000 + k * 64:][:55].split(b'\0')[0].decode() for k in struct.unpack('<3H', ram[0x1BA9:0x1BAF])[:min(3, fn)]]; ok = ram[0x1BA4] == 2 and fn == len(e) and [x.upper() for x in p] == [x[0].upper() for x in e[:3]]
    return f'vivo {sem} [{t}]{"+RUN" if lis else ""}', limpo(s) and ok and ram[0x1B00:0x1B11].split(b'\0')[0].decode() == t or (fn, len(e), ram[0x1BA2:0x1BB2].hex(), s)
def cruza(modo):                                                   # do resultado para favoritos, Sobre ou uma pasta, e de volta ao teclado: a conta tem de sair certa
    r, q = busca('RTYPE'); q += 900
    def b(x, n=4, w=26):
        nonlocal r, q
        r += f'{q}:{x},{q + n}:0,'; q += n + w
    if modo == 'favoritos': b('02', 45, 200); b('01', w=200); b('04', 45, 900)
    if modo == 'sobre': b('04'); b('10'); b('10'); b('01'); b('01'); b('02'); b('02', w=60); r += f'{q}:foto,'; q += 5; b('02', w=400)
    if modo == 'pasta': b('02', w=300); b('02', 90, 30); b('02', w=300); b('01', w=300); b('04', 45, 60); x, q2 = escreve('RT', q, 0, 4); r += x; q = q2 + 900
    s, ram, v = roda(img, r + f'{q}:fim', 'z' + modo); fn, = struct.unpack('<H', ram[0x1BA7:0x1BA9]); t = 'RT' if modo == 'pasta' else 'RTYPE'
    if modo == 'sobre': foto('zsobre', int(re.findall(r'(\d+):foto', r)[0]))
    return 'cruza ' + modo, limpo(s) and ram[0x1BA4] == 2 and fn == len(esp(t)) and ram[0x1B00:0x1B08].split(b'\0')[0].decode() == t or (fn, len(esp(t)), ram[0x1B00:0x1B08], ram[0x1BA2:0x1BB2].hex(), s)
def recusa(_):                                                     # jogo recusado: II ainda volta para a pasta de cima
    im = cartao('rc', ['A Zz.pce']); b = bytearray(open(im, 'rb').read()); i = next(i for i in range(0, len(b), 32) if b[i + 8:i + 11] == b'PCE' and b[i + 11] == 32 and b[i + 26:i + 28] == struct.pack('<H', 1000)); b[i + 28:i + 32] = struct.pack('<I', 1 << 18); open(im, 'wb').write(b);   # diz ter 256 KB, mas a FAT acaba antes
    r = '150:01,154:0,200:01,204:0,250:01,254:0,320:foto,330:01,334:0,360:02,364:0,390:02,394:0,460:foto,461:fim'; s, ram, v = roda(im, '140:foto,' + r, 'rc'); a, _, b = foto('rc', 140), foto('rc', 320), foto('rc', 460); return 'recusa', limpo(s) and a == b or s
if __name__ == '__main__':
    tx = textos(); C = [('muitos', [f'A Jogo {i:03}.pce' for i in range(700)], 'JOGO', 504), ('pastas', [f'D P{i}' for i in range(300)] + ['A Jogo.pce'], 'JOGO', 1), ('cabe', [f'A Jogo {i:03}.pce' for i in range(300)], 'JOGO', 300)]
    with cf.ThreadPoolExecutor(14) as ex:
        a = ex.map(um, range(len(tx))); o = [ex.map(f, x) for f, x in ((volta, ('nada', 'lista', 'para', 'nenhum')), (tema, (0,)), (abre, ('lista', 'outra')), (cheio, C), (erro, range(150, 475, 25)), (recusa, (0,)), (cruza, ('favoritos', 'sobre', 'pasta')), (vivo, range(int(os.environ.get('VEZES', 60)))))]
        tv = list(o.pop()); print('vivo:', len(tv), '| certos:', sum(k is True for _, k in tv)); [print(n, k) for n, k in tv if k is not True]
        a = list(a); print('textos:', len(a), '| certos:', sum(x[2] is True for x in a), '| maior resultado:', max(x[1] for x in a)); [print(x) for x in a if x[2] is not True]
        for x in o:
            for n, k in x: print(n, 'OK' if k is True else f'FALHA {k}')
