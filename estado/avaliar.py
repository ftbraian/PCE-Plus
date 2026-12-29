"""Prova o save state em cada jogo conhecido de ate 512 KB. Uso: avaliar.py <sim-estado> <pceas> <pasta dos jogos> <no-intro.dat> <pasta de trabalho> <saida.json> [k/n]
Para cada jogo: acha o espaco do desvio, deduz os registradores de video em partidas ao acaso, compara o jogo com e sem o desvio e faz idas e voltas (guarda, desliga, liga, joga outra coisa, volta)."""
import sys, os, re, json, random, struct, subprocess, pathlib, zlib, time, concurrent.futures as cf
sys.dont_write_bytecode = True; aqui = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(aqui)); import gerar as E, entrada as N
REG = bytes([0xAD, 0, 0x10, 0x29, 0x40, 0xF0, 0x0C, 0xA9, 0x90, 0x53, 4, 0x4C, 0, 0x40, 0x20, 0x4E, 0x45, 0x43, 0x20]); LBA = 1000; K = (6, 40, 150, 400); SEG = 160
def flash(d):
    f = bytearray(b'\xff' * (4 << 20)); d = bytearray(d); i = d[:8192 + 18].find(REG)
    if i >= 0: d[i + 5] &= 0x80
    if len(d) == 384 << 10: f[0x180000:0x1c0000] = d[:0x40000]; f[0x200000:0x220000] = d[0x40000:]
    else: f[0x180000:0x180000 + len(d)] = d
    return f
def banco(d): return {384 << 10: 0x70, 768 << 10: 0x60}.get(len(d), 0x40)   # 384 KB: o fim do jogo ocupa os primeiros bancos do bloco 4; 768 KB: a primeira metade dele
def desvio(b): return bytes((0x48, 0x43, 4, 0x48, 0xa9, b, 0x53, 4, 0x20, 0, 0x40, 0x68, 0x53, 4, 0x68))   # pha tma#2 pha lda#b tam#2 jsr$4000 pla tam#2 pla
def curto(b, v=0): return bytes((0x48, 0x43, 4, 0x48, 0xa9, b, 0x53, 4, 0x4c, 3, 0x40))   # 11 bytes; a rotina monta a saida na pilha
def pecas(d, lido, b):                                                # desvio curto: [(lugar, bytes)...]; a primeira e a entrada
    R = []; i = 0x100
    while i < 0x1ff0:
        c = d[i]
        if c in (0, 255) and not lido[i]:
            j = i
            while j < 0x1ff0 and d[j] == c and not lido[j]: j += 1
            R.append((j - i, c, i)); i = j
        else: i += 1
    s = curto(b); f = lambda t, k: ([x for x in R if x[1] == 255 and x[0] >= t + 2] or [x for x in R if x[1] == 0 and x[0] >= t + k])
    x = max(f(11, 8), default=None)
    if x: return [(x[2] + (x[0] - 11) // 2, s)]
    if d[0x1ff0:0x1ff6] != b'\xff' * 6 or any(lido[0x1ff0:0x1ff8]): return None
    x = max((x for x in R if x[1] == 255 and x[0] >= 6 and x[2] + x[0] // 2 > 0x1ff8 - 120), default=None)
    if x: p = x[2] + max(1, (x[0] - 5) // 2); return [(0x1ff0, s[:6] + bytes((0x80, p - 0x1ff8 & 255))), (p, s[6:])]
    x = max(f(7, 8), default=None)
    if x: p = x[2] + max(1, (x[0] - 7) // 2) if x[0] > 7 else x[2]; return [(0x1ff0, s[:4] + b'\x4c' + struct.pack('<H', 0xe000 + p)), (p, s[4:])]
def espaco(d, lido):
    A = []; i = 0x100
    while i < 0x1ff0:
        b = d[i]
        if b in (0, 255) and not lido[i]:
            j = i
            while j < 0x1ff0 and d[j] == b and not lido[j]: j += 1
            m = 4 if j - i >= 26 else 1                                  # num vazio curto, so FF, com folga de 1
            if j - i >= 26 or b and j - i >= 20: A.append((j - i - 2 * m, i + m))
            i = j
        else: i += 1
    return max(A) if A else None
def liga(d, off, R, mot, ident, pc=None, calma=0, ent=0):                                       # flash com o jogo, o desvio e a rotina, como o menu grava
    f = flash(d); b = banco(d); v = d[0x1ff8:0x1ffa]; g = desvio(b) + b'\x4c' + v; f[0x180000 + off:0x180000 + off + 18] = g; f[0x181ff8:0x181ffa] = struct.pack('<H', 0xe000 + off)
    if pc:
        f[0x180000 + off:0x180000 + off + 18] = d[off:off + 18]; f[0x181ff8:0x181ffa] = struct.pack('<H', 0xe000 + pc[0][0])
        for p, x in pc: f[0x180000 + p:0x180000 + p + len(x)] = x
    m = bytearray(mot); calma and E.calma(m); m[0x3a:0x3c] = v; m[0x20] = 128; m[0x24] = 1; m[0x25:0x29] = struct.pack('>I', LBA); m[0x29:0x2d] = struct.pack('>I', LBA + 1); m[0x30:0x34] = ident; c = E.codigo(R); m[0xa00:0xa00 + len(c)] = c; E.tela(m, R); ent and N.poe(m, len(c), d, struct.unpack('<H', v)[0])
    m[0xc00:0xc0c] = b''.join(struct.pack('<I', LBA + 128 * k) for k in range(3)); o = 0x200000 + (b - 0x40) * 8192; f[o:o + len(m)] = m; return f
def comeco(r):
    e = []; q = 240
    while q < 1200: e += [(q, r.choice(['08', '01', '08'])), (q + 6, '0')]; q += r.randint(45, 110)
    return e
def acaso(r, a, b):
    e = []; q = a
    while q < b: e.append((q, r.choice(['01', '20', '40', '80', '10', '21', '11', '41', '02', '00']))); q += r.randint(5, 40)
    return e + [(b, '0')]
JA = {x['crc']: x for x in json.load(open(os.environ['JA'])) if 'regras' in x} if os.environ.get('JA') else {}
def jogo(a):
    sim, W, n, d, mot, sp0 = a; g = f'{W}/j{zlib.crc32(d):08x}'; T0 = time.time(); pc = None; r0 = {'nome': n, 'crc': '%08X' % zlib.crc32(d), 'tamanho': len(d)}
    def roda(s, ev, fotos, fim, **k):
        e = sorted(ev + [(q, 'foto') for q in fotos] + [(fim, 'fim')], key=lambda x: x[0]); x = subprocess.run([sim, g + '.b', g + '.i', g + s, ','.join(f'{q}:{b}' for q, b in e), 'jogo', *(['seis'] if k.pop('seis', 0) else [])], capture_output=True, text=True, timeout=120, env={**os.environ, 'FLASH_SAIDA': '/dev/null', 'DESPEJO': g + '.m', 'SDGRAVA': '1', **k}); F = []
        for q in fotos:
            p = pathlib.Path(f'{g}{s}-{q}.ppm'); F.append(p.read_bytes() if p.exists() else b''); p.exists() and p.unlink()
        return x.stdout, F
    try:
        vet, ini = struct.unpack('<H', d[0x1ff8:0x1ffa])[0], struct.unpack('<H', d[0x1ffe:0x2000])[0]
        if vet < 0x2000: return {**r0, 'mal': 'interrupcao fora do lugar'}   # fora do banco 0 tudo bem: o desvio repoe os bancos antes de saltar
        open(g + '.b', 'wb').write(flash(d)); open(g + '.i', 'wb').truncate(1 << 20); lido = bytearray(8192); am = []; vivo = 0
        ja = JA.get(r0['crc'])                                            # medidas do jogo puro ja feitas com o mesmo simulador
        for s in range(0 if ja else 6):
            r = random.Random(s); ev = comeco(r) + acaso(r, 1200, 4500); t, F = roda('a', ev, [2000, 4000], 4501, ESPIA=g + '.e', LIDOS=g + '.l'); L = open(g + '.l', 'rb').read()[:8192]; lido = bytearray(x | y for x, y in zip(lido, L)); e = open(g + '.e', 'rb').read()
            vivo += any(len({f[i:i + 3] for i in range(20, len(f) - 2, 3)}) > 3 for f in F); am += [(struct.unpack('<20i', e[o:o + 80]), e[o + 80:o + 8272]) for o in range(0, len(e) - 8271, 8272)][20:]
        if not ja and not vivo: return {**r0, 'mal': 'nao roda no simulador'}
        if not ja and len(am) < 600: return {**r0, 'mal': 'poucos avisos de quadro'}
        sp = sp0 if sp0 and sp0[1] >= 18 and not any(lido[sp0[0]:sp0[0] + 18]) else None
        if ja:
            sp = ja['espaco']
            if 'entrada' in ja: r0['entrada'] = 1
            if 'pecas' in ja: r0['pecas'] = ja['pecas']; pc = [(p, bytes.fromhex(b)) for p, b in ja['pecas']]
        if not sp:
            x = espaco(d, lido)
            if not x:
                pc = pecas(d, lido, banco(d))
                if not pc:                                                # nada livre: ocupa o comeco da rotina de video do jogo (entrada.py)
                    if vet < 0xe000 or not N.leva(d, vet): return {**r0, 'mal': 'sem espaco para o desvio'}
                    pc = [(vet & 0x1fff, curto(banco(d)))]; r0['entrada'] = 1
                r0['pecas'] = [(p, b.hex()) for p, b in pc]; x = (0, pc[0][0])
            sp = [x[1], min(x[0], 512)]
        R, falta = (ja['regras'], ja['falta']) if ja else E.regras(am); tam = len(E.codigo(R)); r0.update(espaco=sp, vetor=vet, regras=R, falta=falta, codigo=tam)
        if tam + (len(N.saida(d, vet)) if 'entrada' in r0 else 0) > 512: return {**r0, 'mal': 'regras grandes demais'}
        r = random.Random(50); ev = comeco(r) + acaso(r, 1200, 3000); Q = [900, 1500, 2100, 2700, 3000]; _, A = roda('s', ev, Q, 3001)
        for calma in (0, 1):
            open(g + '.b', 'wb').write(liga(d, sp[0], R, mot, zlib.crc32(d).to_bytes(4, 'little'), pc, calma, 'entrada' in r0)); t, C = roda('c', ev, Q, 3001); dif = lambda u, v: round(sum(x != y for x, y in zip(u[::3], v[::3])) / (len(u) // 3), 4) if u and len(u) == len(v) else 1
            r0['desvio'] = [dif(x, y) for x, y in zip(A, C)]; V = []
            for s in range(int(os.environ.get('VEZES', 8))):
                r = random.Random(900 + s); q = r.randint(1300, 4200); q2 = r.choice([400, r.randint(700, 1200), r.randint(1300, 3000)]); f = open(g + '.i', 'wb'); f.seek(LBA * 512); f.write(E.SALVO[:352 * 512]); f.truncate(1 << 20); f.close()
                fim = lambda q: [(q - 4, '04'), (q + SEG, '0')] + acaso(random.Random(s + 1), q + SEG + 8, q + SEG + 390)
                t, F = roda('i', seis=s % 2 and os.environ.get('SEIS') != '0', ev=comeco(r) + acaso(r, 1200, q - 5) + fim(q) + [(q, '14')], fotos=[q + SEG + k for k in K], fim=q + SEG + 401); r2 = random.Random(s + 70); t2, H = roda('v', seis=s % 2 and os.environ.get('SEIS') != '0', ev=[x for x in comeco(r2) + acaso(r2, 1200, 9999) if x[0] < q2 - 5] + fim(q2) + [(q2, '44')], fotos=[q2 + SEG + k for k in K], fim=q2 + SEG + 401)
                [open(f"{os.environ['FOTOS']}/{zlib.crc32(d):08X}-{s}-{l}{i}.ppm", 'wb').write(z) for l, Y in (('a', F), ('b', H)) for i, z in enumerate(Y)] if os.environ.get('FOTOS') else None
                gr = [int(re.search(r'gravacoes=(\d+)', x)[1]) if 'gravacoes=' in x else -1 for x in (t, t2)]; ok = gr == [149, 1] and all('perdidas=0' in x and 'cfg8=0' in x and 'cfg=03 map=43' in x for x in (t, t2)); V.append([q, q2, gr, ok, [dif(x, y) for x, y in zip(F, H)], [len({f[i:i + 3] for i in range(20, len(f) - 2, 3)}) for f in F + H]])
            if all(y[2] == [149, 1] for y in V): break
            r0.setdefault('rapido', V)
        if calma: r0['calma'] = 1
        return {**r0, 'voltas': V, 's': round(time.time() - T0)}
    except Exception as e: return {**r0, 'mal': 'erro ' + repr(e)[:150]}
    finally: [p.unlink() for p in pathlib.Path(W).glob(pathlib.Path(g).name + '*')]
def conhecidos(orig, dat):
    ok = {x.upper() for x in re.findall(r'crc ([0-9A-Fa-f]{8})', open(dat, encoding='utf-8', errors='replace').read())}; C = {}
    for p in sorted(pathlib.Path(orig).rglob('*')):
        if p.suffix.lower() == '.pce' and p.name[0] != '.':
            d = p.read_bytes(); d = d[len(d) % 8192:]; h = '%08X' % zlib.crc32(d)
            if (h in ok) != bool(os.environ.get('FORA')) and len(d) <= 512 << 10 and not (h not in ok and 'Sounds' in p.name): C.setdefault(h, (p.name[:-4], d))   # FORA=1: so as versoes fora do catalogo
    return C
if __name__ == '__main__':
    sim, pceas, orig, dat, W, sai = [os.path.abspath(x) for x in sys.argv[1:7]]; k, n = map(int, (sys.argv[7] if len(sys.argv) > 7 else '0/1').split('/')); os.makedirs(W, exist_ok=True); C = conhecidos(orig, dat); mot = bytes(E.motor(pceas))
    ac = {x['crc']: x['espaco'] for x in json.load(open(aqui.parent / 'trapacas/acervo.json')).values()}; L = [(sim, W, n_, d, mot, ac.get(h)) for h, (n_, d) in sorted(C.items(), key=lambda x: x[1][0])]; so = os.environ.get('SO'); L = [x for x in L if so in x[2]] if so else L[k::n]
    with cf.ProcessPoolExecutor(int(os.environ.get('N', 20))) as ex: json.dump(list(ex.map(jogo, L)), open(sai, 'w'))
