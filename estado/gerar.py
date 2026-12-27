"""Monta o ESTADO.DAT de um jogo (teste). Uso: gerar.py <pceas> <sim-estado> <flash.bin do menu> <jogo.pce> <ESTADO.DAT> <SALVO.DAT vazio>
Deduz os registradores de video em partidas no simulador: valor fixo, ou copia que o jogo mantem na RAM."""
import sys, os, re, collections, json, struct, subprocess, pathlib, random, tempfile, zlib
sys.dont_write_bytecode = True; aqui = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(aqui.parent / 'trapacas')); import gerar as G
def amostras(sim, fl, d, sem, tmp):
    f = bytearray(open(fl, 'rb').read()); f[0x180000:0x280000] = b'\xff' * 0x100000; f[0x180000:0x180000 + len(d)] = d; open(f'{tmp}/f', 'wb').write(f); open(f'{tmp}/n', 'wb').truncate(1 << 20); r = random.Random(sem); q = 250; rot = ''
    while q < 1100: b = r.choice(['08', '01']); rot += f'{q}:{b},{q + 6}:0,'; q += r.randint(40, 120)
    while q < 4500: rot += f"{q}:{r.choice(['01','20','40','80','10','21','11','41','02','00'])},"; q += r.randint(5, 40)
    subprocess.run([sim, f'{tmp}/f', f'{tmp}/n', 'x', rot + f'{q}:fim', 'jogo'], env={**os.environ, 'ESPIA': f'{tmp}/e', 'FLASH_SAIDA': '/dev/null', 'DESPEJO': f'{tmp}/m'}, stdout=subprocess.DEVNULL, check=True, cwd=tmp)
    t = open(f'{tmp}/e', 'rb').read(); return [(struct.unpack('<20i', t[o:o + 80]), t[o + 80:o + 8272]) for o in range(0, len(t) - 8271, 8272)]
def regras(am):
    R, falta = [], []; livre = [a for a in range(8191) if a >> 8 != 1]
    for v in [5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 19]:
        col = [a[0][v] & 0xffff for a in am]
        if len(set(col)) == 1: R.append((v, 0, col[0] & 255, col[0] >> 8, 0)); continue
        mk = 0x1ff if v == 8 else 0x3ff if v in (6, 7) else 0xffff; c = livre
        for a in am: c = [z for z in c if (a[1][z] | a[1][z + 1] << 8) & mk == a[0][v] & mk]
        if c: R.append((v, 1, c[0] & 255, 0x20 + (c[0] >> 8), 0)); continue
        if len({x >> 8 for x in col}) == 1:
            c = livre
            for a in am: c = [z for z in c if a[1][z] == a[0][v] & 255]
            if c: R.append((v, 2, c[0] & 255, 0x20 + (c[0] >> 8), col[0] >> 8)); continue
        M = collections.Counter(col); m = None                     # modo: byte da RAM que decide o valor. Exato, ou o que mais acerta
        for z in livre:
            t = {}
            for a, x in zip(am[::11], col[::11]): t.setdefault(a[1][z], collections.Counter())[x] += 1
            if len(t) > 12: continue
            k = sum(max(c.values()) for c in t.values()) / len(am[::11]) - len(t) / 300
            if m is None or k > m[0]: m = (k, z)
        t = {}
        for a, x in zip(am, col): t.setdefault(a[1][m[1]], collections.Counter())[x] += 1
        k = sum(max(c.values()) for c in t.values()) / len(am); t = sorted(((c.most_common(1)[0][0], b, sum(c.values())) for b, c in t.items()), key=lambda x: -x[2])[:12]
        t = [(b, x & 255, x >> 8) for x, b, _ in t]; R.append((v, 3, m[1] & 255, 0x20 + (m[1] >> 8), len(t)) + sum(t, ()))
        if k < 1: falta.append((v, round(k, 4)))
    return R, falta
def codigo(R):                                                    # regras -> rotina que so usa A (st0, st1, st2, lda e desvios)
    o = b''
    for v, t, lo, hi, x, *m in R:
        o += bytes((3, v)); L = bytes((0xad, lo, hi)); N = bytes((0xad, *struct.pack('<H', (lo | hi << 8) + 1 & 0xffff)))
        if t == 0: o += bytes((0x13, lo, 0x23, hi))
        elif t == 1: o += L + b'\x8d\x02\0' + N + b'\x8d\x03\0'
        elif t == 2: o += L + b'\x8d\x02\0' + bytes((0x23, x))
        else:
            q = [m[i:i + 3] for i in range(0, len(m), 3)]; o += L; f = b''
            for i, (b, l, h) in enumerate(q[1:]): f += bytes((0xc9, b, 0xd0, 6, 0x13, l, 0x23, h, 0x80, (len(q) - 2 - i) * 10 + 4))
            o += f + bytes((0x13, q[0][1], 0x23, q[0][2]))
    return o + b'\x60'
TAM = 0x1600                                                      # $4000 a $55FF; $4C00 a $4DFF e do menu (lugar dos blocos da vaga)
def letras():                                                     # as do menu, com "a" acentuado no lugar do acento grave
    import importlib.util as u; sp = u.spec_from_file_location('graficos', aqui.parent / 'menu/graficos.py'); g = u.module_from_spec(sp); sp.loader.exec_module(g)
    with tempfile.TemporaryDirectory() as t: k = g.gera(str(aqui.parent / 'teste-leitura/font8x8_basic.h'), t)['cod']['á'] - 32; b = (pathlib.Path(t) / 'letras.bin').read_bytes()
    L = bytearray(b[:768]); L[512:520] = b[k * 8:k * 8 + 8]; L[728:736] = bytes(5) + b'\xff' * 3; L[744:752] = b'\xff' * 2 + bytes(6); return bytes(L)
def tela(m, R):                                                   # menu do jogo: tempos da VRAM e largura da tela deste jogo
    v = {r[0]: r for r in R}; f = lambda i: v[i][2] | v[i][3] << 8 if v.get(i, (0, 1))[1] == 0 else None
    m[0x2d] = (f(9) or 0) & 15; w = f(11); m[0x2e] = max(0, min(16, ((w & 127) + 1 - 32) // 2)) if w is not None else 0
def motor(pceas):
    with tempfile.TemporaryDirectory() as t:
        (pathlib.Path(t) / 'motor.s').write_bytes((aqui / 'motor.s').read_bytes()); (pathlib.Path(t) / 'letras.bin').write_bytes(letras()); r = subprocess.run([pceas, '-raw', 'motor.s'], cwd=t, capture_output=True, text=True); assert (pathlib.Path(t) / 'motor.pce').exists(), r.stdout; return bytearray((pathlib.Path(t) / 'motor.pce').read_bytes()[:TAM].ljust(TAM, b'\xff'))
def calma(m):                                                          # entrada sem a conferencia rapida, para os poucos jogos em que ela nao percebe o SELECT
    i = m.index(b'\x60\xda\x5a', 0x40); m[1:3] = struct.pack('<H', 0x4001 + i); return m
SALVO = b'PCE-PLUS SALVO 1'.ljust(352 * 512, b'\0')
if __name__ == '__main__':
    pceas, sim, fl, jogo, sai, sv = [os.path.abspath(x) for x in sys.argv[1:7]]; d = open(jogo, 'rb').read(); d = d[len(d) % 8192:]
    g = [x for x in json.load(open(aqui.parent / 'trapacas/acervo.json')).values() if x['crc'] == '%08X' % zlib.crc32(d)][0]
    with tempfile.TemporaryDirectory() as t: am = sum((amostras(sim, fl, d, s, t)[10:] for s in range(6)), [])
    R, falta = regras(am); print(len(am), 'amostras; regras:', R, 'aproximados:', falta)
    m = motor(pceas); m[0x30:0x40] = struct.pack('<IHHBBH', G.nome(pathlib.Path(jogo).name[:-4]), 0, g['espaco'][0], 88, 0, g['vetor']) + G.somas(d[:8192]); r = codigo(R); assert len(r) <= 512; m[0xa00:0xa00 + len(r)] = r; tela(m, R)
    open(sai, 'wb').write(m); open(sv, 'wb').write(SALVO)
