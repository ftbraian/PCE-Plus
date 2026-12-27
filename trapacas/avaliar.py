"""Prova cada trapaca no simulador e escolhe onde por a rotina. Uso: avaliar.py <sim> <original> <pasta cht> <no-intro.dat> <pasta de trabalho> <acervo.json>
So versao exata: o CRC do arquivo tem de estar na lista No-Intro com o mesmo nome do arquivo de trapacas."""
import sys, os, re, json, struct, zlib, pathlib, subprocess, collections, concurrent.futures as cf
sys.dont_write_bytecode = True
from traduz import PT
sim, orig, cht, dat, W, sai = [os.path.abspath(x) for x in sys.argv[1:7]]; os.makedirs(W, exist_ok=True)
REG = bytes([0x52,0xFF,0xEF,0xD6,0xBF,0x0F,0xF3,0x56,0x6F,0xAC,0xFB,0xB3,0xFF,0xBF,0xDF,0xB1,0xBA,0xBC,0xDF]); REG = bytes(b ^ 255 for b in REG)
crc = {}
for m in re.finditer(r'game \(\s*name "([^"]+)".*?rom \((.*?)\)\s*\n\)', open(dat, encoding='utf-8').read(), re.S):
    for c in re.findall(r'crc ([0-9A-Fa-f]{8})', m[2]): crc[c.upper()] = m[1]
P = json.load(open(cht + '/p.json')); arq = [(n.split('/')[-1][:-4], i) for i, n in enumerate(P)]
def trapacas(nome):
    r, ja = [], set()
    for n, i in arq:
        if n != nome and not n.startswith(nome + ' ('): continue
        s = open(f'{cht}/{i}.cht', encoding='utf-8', errors='replace').read()
        for a, b in re.findall(r'cheat(\d+)_code\s*=\s*"([^"]*)"', s):
            x = re.search(rf'cheat{a}_desc\s*=\s*"([^"]*)"', s); c = [re.fullmatch(r'1f([01][0-9a-f]{3}):([0-9a-f]{2})', q.strip().lower()) for q in b.split('+')]
            if not b or not all(c) or not x or not PT.get(x[1].strip()): continue
            c = [(int(m[1], 16), int(m[2], 16)) for m in c]
            if str(c) in ja or len(c) > 5: continue
            ja.add(str(c)); t = PT[x[1].strip()]; k = 2
            while t in [y[0] for y in r]: t = f'{PT[x[1].strip()][:22]} ({k})'; k += 1
            r.append((t, c))
    return r
def rotina(cs, vet):                                               # guarda A, repoe os valores, segue para a interrupcao do jogo
    r, u = b'\x48', None
    for e, v in cs:
        if v != u: r += bytes((0xa9, v)); u = v
        r += b'\x8d' + struct.pack('<H', 0x2000 + e)
    return r + b'\x68\x4c' + struct.pack('<H', vet)
def cabe(cs): return 5 * len(cs) + 5
def flash(d):                                                      # como o menu grava: blocos 3 e 4 (384 KB: o fim no 4), 3 a 7 no de 2,5 MB, e o byte da regiao
    f = bytearray(b'\xff' * (4 << 20)); d = bytearray(d); i = d[:8192 + 18].find(REG)
    if i >= 0: d[i + 5] &= 0x80
    if len(d) == 384 << 10: f[0x180000:0x1c0000] = d[:0x40000]; f[0x200000:0x220000] = d[0x40000:]
    else: f[0x180000:0x180000 + len(d)] = d
    return f
Q = (900, 1700, 2600, 3500); BT = [8, 1, 8, 1, 0x20, 1, 0x10, 1, 8, 1, 0x40, 1]
rot = ','.join(sorted([f'{300 + 45 * k}:{BT[k % 12]:02x},{306 + 45 * k}:0' for k in range(70)], key=lambda x: int(x.split(':')[0]))); T = []
for x in rot.split(','): T.append((int(x.split(':')[0]), x))
rot = ','.join(x for _, x in sorted(T + [(q, f'{q}:foto') for q in Q] + [(3600, '3600:fim')]))
rot2 = ','.join(['600:08,606:0'] + [f'{q}:foto' for q in Q] + ['3600:fim'])   # segundo jeito, para jogos que nao passam do primeiro: quase sem botoes
def roda(f, n, rot):
    n = f'{W}/{n}'; open(n + '.b', 'wb').write(f); r = subprocess.run([sim, n + '.b', '/dev/null', n, rot, 'jogo'], capture_output=True, text=True, env={**os.environ, 'DESPEJO': n + '.m', 'LIDOS': n + '.l', 'FLASH_SAIDA': '/dev/null'}); v = []
    for q in Q:
        try: z = open(f'{n}-{q}.ppm', 'rb').read(); os.remove(f'{n}-{q}.ppm'); v.append(len({z[i:i + 3] for i in range(20, len(z) - 2, 3)}) > 2)
        except OSError: v.append(None)
    m, l = open(n + '.m', 'rb').read(8192), open(n + '.l', 'rb').read(); [os.remove(n + e) for e in ('.b', '.m', '.l')]; return v, m, l, 'fim=1' in r.stdout
def jogo(a):
    k, (f, nome, d, tr) = a; vet, ini = struct.unpack('<H', d[0x1ff8:0x1ffa])[0], struct.unpack('<H', d[0x1ffe:0x2000])[0]
    if ini < 0xe000: return nome, 'vetor estranho', None
    if vet < 0xe000: return nome, 'interrupcao fora do banco 0', None
    fl = flash(d); rt = rot; v0, m0, l0, ok = roda(fl, f'{k}o', rt)
    if ok and not any(v0): rt = rot2; v0, m0, l0, ok = roda(fl, f'{k}o', rt)
    if not ok or not any(v0): return nome, 'nao roda no simulador', None
    areas = []; i = 0x100                                          # espacos iguais (FF ou 00), nunca lidos, com folga de 4 bytes
    while i < 0x1ff0:
        b = d[i]
        if b in (0, 255) and not l0[i]:
            j = i
            while j < 0x1ff0 and d[j] == b and not l0[j]: j += 1
            if j - i >= 18: areas.append((j - i - 8, i + 4))
            i = j
        else: i += 1
    if not areas: return nome, 'sem espaco', None
    tam, off = max(areas); tam = min(tam, 512); bons = []; mal = []
    for n, (t, c) in enumerate(tr):
        if cabe(c) > tam: mal.append((t, 'nao cabe')); continue
        r = rotina(c, vet); g = bytearray(fl); o = 0x180000 + off; g[o:o + len(r)] = r; g[0x181ff8:0x181ffa] = struct.pack('<H', 0xe000 + off)
        v, m, l, k2 = roda(g, f'{k}t{n}', rt)
        if not k2 or any(x and not y for x, y in zip(v0, v)): mal.append((t, f'tela preta {v0}{v}')); continue
        if not l[off]: mal.append((t, 'rotina nunca roda')); continue
        bons.append((t, c, sum(m[e] == x for e, x in c) == len(c)))
    if not bons: return nome, 'nenhuma passou', mal
    return nome, 'ok', dict(crc='%08X' % zlib.crc32(d), tamanho=len(d), espaco=[off, tam], vetor=vet, trapacas=[[t, c] for t, c, _ in bons]), mal, sum(not z for *_, z in bons)
if __name__ == '__main__':
    L = {}
    for f in sorted(pathlib.Path(orig).rglob('*')):
        if f.suffix.lower() != '.pce' or f.name[0] == '.': continue
        d = f.read_bytes(); d = d[len(d) % 8192:]; n = crc.get('%08X' % zlib.crc32(d))
        if n and n not in L and (t := trapacas(n)): L[n] = (f, n, d, t)
    A = list(enumerate(L.values())); p, q = map(int, os.environ.get('PARTE', '0/1').split('/')); A = [a for a in A if a[0] % q == p]
    with cf.ThreadPoolExecutor(int(os.environ.get('FIOS', 14))) as ex: R = list(ex.map(jogo, A))
    print(len(R), 'jogos |', collections.Counter(r[1] for r in R)); G = {r[0]: r[2] for r in R if r[1] == 'ok'}
    print('trapacas boas', sum(len(g['trapacas']) for g in G.values()), '| com valor reescrito pelo jogo no fim', sum(r[4] for r in R if r[1] == 'ok')); [print('  fora:', r[0], r[1], (r[3] if r[1] == 'ok' else r[2]) or '') for r in R if r[1] != 'ok' or r[3]]
    json.dump(G, open(sai, 'w'), ensure_ascii=False, indent=0)
