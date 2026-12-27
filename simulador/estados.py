"""Provas do save state pelo menu. Uso: estados.py <sim> <flash.bin> <menu.pce> <aprovados.json> <pasta dos jogos> <pasta saida (*.DAT)> <pasta de trabalho>
JOGOS=k/n: cada jogo aprovado aberto pela ficha, guarda, desliga, liga, volta; imagem igual. ESTRAGOS=1: arquivos ausentes ou estragados, vaga de outro jogo, energia cortada, cartao que recusa."""
import sys, os, re, json, random, struct, subprocess, pathlib, zlib, concurrent.futures as cf
sim, fl, menu, ap, orig, dat, W = [os.path.abspath(x) for x in sys.argv[1:8]]; B = pathlib.Path(__file__).resolve().parent.parent; os.makedirs(W, exist_ok=True); VG = os.path.abspath(os.environ.get('VAGAS') or B / 'estado/vagas.json'); os.chdir(W); sys.dont_write_bytecode = True
AP = {x['crc']: x for x in json.load(open(ap))}; ACH = {}
for p in [q for r in [orig] + [x for x in os.environ.get('MAIS', '').split(',') if x] for q in sorted(pathlib.Path(r).rglob('*'))]:
    if p.suffix.lower() == '.pce' and p.name[0] != '.':
        d = p.read_bytes(); d = d[len(d) % 8192:]; h = '%08X' % zlib.crc32(d)
        if h in AP: ACH.setdefault(h, p)
K = (6, 40, 150); SEG = 160
def cartao(n, *jogos, **e):
    y = {**os.environ, **{k: f'{dat}/{v}.DAT' for k, v in dict(CAPAS='CAPAS', DADOS='DADOS', TRAPACAS='TRAPACAS', FICHAS='FICHAS', FOTOS='FOTOS', ESTADO='ESTADOS', SALVO='SALVOS', SALVO2='SALVOS2').items()}, 'SALVO_PARTIDO': '1', **e}; subprocess.run(['python3', str(B / 'simulador/cartao.py'), n + '.img', menu, *map(str, jogos)], check=True, env=y)
def roda(n, ev, fotos, fim, *op):
    e = sorted([(q, b) for q, b in ev] + [(q, 'foto') for q in fotos] + [(fim, 'fim')], key=lambda x: x[0]); x = subprocess.run([sim, fl, n + '.img', n, ','.join(f'{q}:{b}' for q, b in e), 'jogo', *op], capture_output=True, text=True, env={**os.environ, 'SDGRAVA': '1', 'FLASH_SAIDA': '/dev/null', 'DESPEJO': n + '.m', 'SDLISTA': n + '.l'}).stdout; F = []
    for q in fotos: p = pathlib.Path(f'{n}-{q}.ppm'); F.append(p.read_bytes() if p.exists() else b''); p.exists() and p.unlink()
    return x, F
AB = [(150, '01'), (154, '0'), (220, '01'), (224, '0'), (300, '01'), (304, '0')]
TR = [(150, '01'), (154, '0'), (220, '01'), (224, '0'), (280, '40'), (284, '0'), (310, '01'), (314, '0'), (400, '01'), (404, '0'), (440, '08'), (444, '0')]   # com a primeira trapaca ligada
def comeco(r): q = 800; e = []; [e.extend([(q + i * 90, r.choice(['08', '01', '08'])), (q + i * 90 + 6, '0')]) for i in range(9)]; return e
def acaso(r, a, b):
    e = []; q = a
    while q < b: e.append((q, r.choice(['01', '20', '40', '80', '10', '21', '11', '41', '02', '00']))); q += r.randint(5, 40)
    return e + [(b, '0')]
def fim(q, s, b): return [(q - 4, '04'), (q, b), (q + SEG, '0')] + acaso(random.Random(s + 1), q + SEG + 8, q + SEG + 145)
def ida(n, s, q=2600, ab=AB, *op): r = random.Random(s); return roda(n, ab + comeco(r) + acaso(r, 1650, q - 5) + fim(q, s, '14'), [q + SEG + k for k in K], q + SEG + 151, *op)
def vem(n, s, q=1300, ab=AB, *op): return roda(n, ab + [(900, '08'), (906, '0')] + fim(q, s, '44'), [q + SEG + k for k in K], q + SEG + 151, *op)
def dif(x, y): return [round(sum(a != b for a, b in zip(u[::3], v[::3])) / (len(u) // 3), 4) if u and len(u) == len(v) else 1 for u, v in zip(x, y)]
gr = lambda t: int(re.search(r'gravacoes=(\d+)', t)[1]) if 'gravacoes=' in t else -1
def limpa(n): [p.unlink() for p in pathlib.Path('.').iterdir() if p.name.startswith((n + '.', n + '-'))]
TRN = {x['crc'] for x in json.load(open(B / 'trapacas/acervo.json')).values()}
def um(a):
    i, (h, p) = a; n = f'j{h}'; cartao(n, p, SPC=str((8, 16, 32, 64, 128)[i % 5])); ab = TR if h in TRN and i % 2 and not os.environ.get('SEMTRAPACA') else AB
    t, F = ida(n, i, 2600, ab); t2, H = vem(n, i, 1300, AB if ab is AB else [(150, '08'), (154, '0')]); ok = gr(t) >= 150 and gr(t2) <= 6 and all(int(re.search(r'perdidas=(\d+)', x)[1]) < 100 and 'cfg8=0' in x and 'cfg=03 map=43 aberto=0' in x for x in (t, t2)); limpa(n); return p.name, dif(F, H), ok, (gr(t), gr(t2)), t[t.find('cfg='):t.find('cfg=') + 24] + t[t.find('perdidas'):].strip() + t2[t2.find('perdidas'):].strip(), 'trapaca' if ab is TR else '', any(len({f[j:j + 3] for j in range(20, len(f) - 2, 3)}) > 3 for f in F)
def mapa(img):                                                     # setor do cartao -> setor do SALVOS.DAT, pela FAT
    f = open(img, 'rb'); m = f.read(512); p = struct.unpack('<I', m[454:458])[0]; f.seek(p * 512); b = f.read(512); spc = b[13]; res = struct.unpack('<H', b[14:16])[0]; nf = b[16]; fz, = struct.unpack('<I', b[36:40]); root, = struct.unpack('<I', b[44:48]); f.seek((p + res) * 512); fat = f.read(fz * 512); D = p + res + nf * fz
    def ch(c):
        while 2 <= c < 0x0ffffff7: yield c; c = struct.unpack('<I', fat[c * 4:c * 4 + 4])[0] & 0x0fffffff
    def ls(c):
        d = b''.join((f.seek((D + (k - 2) * spc) * 512), f.read(spc * 512))[1] for k in ch(c)); return {d[i:i + 11]: struct.unpack('<H', d[i + 26:i + 28])[0] | struct.unpack('<H', d[i + 20:i + 22])[0] << 16 for i in range(0, len(d), 32) if d[i] not in (0, 0xe5) and d[i + 11] & 15 != 15}
    P = ls(ls(root)[b'PCEPLUS    ']); return {n: {D + (c - 2) * spc + j: i * spc + j for i, c in enumerate(ch(P[k])) for j in range(spc)} for n, k in (('S', b'SALVOS  DAT'), ('T', b'SALVOS2 DAT'), ('D', b'DADOS   DAT')) if k in P}
def corte(k):
    n = f'c{k}'; p = J0; cartao(n, p); cl = lambda a, b: subprocess.run(['cp', '-c', a, b], check=True); ida(n, 5); r1 = vem(n, 5)[1]; cl(n + '.img', n + '.z'); ida(n, 9, 2900); r2 = vem(n, 5)[1]; cl(n + '.z', n + '.img'); t, _ = ida(n, 9, 2900, AB, f'sdcorte={k}'); f = vem(n, 5)[1]; x = 1 if f == r1 else 2 if f == r2 else 0; limpa(n); return ('corte', k), x and r1 != r2 and 'fim=5' in t, x
def estrago(nome):
    n = 'e' + nome; e = {}; o = (); d = bytearray(open(f'{dat}/ESTADOS.DAT', 'rb').read()); m = None
    if nome == 'semestados': e = {'ESTADO': ''}
    if nome in ('semsalvos2', 'so1'): e = {'SALVO2': ''}         # semsalvos2: jogo do segundo arquivo, sem ele; so1: jogo do primeiro, que nao depende do segundo
    if nome == 'semsalvos': e = {'SALVO': ''}
    if nome == 'marcaestados': d[3] ^= 1; m = 1
    if nome == 'curtoestados': d = d[:512 * 6]; m = 1
    if nome == 'zeros': d = bytearray(len(d)); m = 1
    if nome == 'ruido': d = d[:512] + bytearray(random.Random(1).randbytes(len(d) - 512)) if hasattr(random.Random, 'randbytes') else d[:512] + bytearray(os.urandom(len(d) - 512)); m = 1
    if nome == 'versao':                                              # outro jogo com o mesmo nome: as somas nao batem
        g = bytearray(J0.read_bytes()); g[len(g) % 8192 + 0x1000] ^= 0xff; os.makedirs('v', exist_ok=True); open(f'v/{J0.name}', 'wb').write(g)
    if m: open(n + '.dat', 'wb').write(d); e = {'ESTADO': os.path.abspath(n + '.dat')}
    if nome == 'poucas': open(n + '.dat', 'wb').write(open(f'{dat}/SALVOS.DAT', 'rb').read(384 * 512 * max(1, 0))); e = {'SALVO': os.path.abspath(n + '.dat')}
    if nome == 'marcasalvos': open(n + '.dat', 'wb').write(bytes(384 * 512 * 384)); e = {'SALVO': os.path.abspath(n + '.dat')}
    if nome == 'bloco4': e = {'SPC': '4'}
    if nome == 'nega': o = ('sdnega',)
    cartao(n, f'v/{J0.name}' if nome == 'versao' else segundo()[0] if nome == 'semsalvos2' else J0, **e); r = random.Random(3); ev = AB + comeco(r) + acaso(r, 1650, 1990); q = 2000; z, F = roda(n, ev + [(q - 4, '04'), (q, '14'), (q + 100, '0')], [q + 60, 2500, 2900], 2901, *o); M = mapa(n + '.img'); G = [int(x) for x in open(n + '.l').read().split()]; fora = [x for x in G if x not in M['D']]; verm = F[0][-3:] == F[0][20:23] and False
    cores = len({F[0][j:j + 3] for j in range(20, len(F[0]) - 2, 3)}); vivo = 'cfg=03 map=43 aberto=0' in z and 'perdidas=0' in z and any(len({f[j:j + 3] for j in range(20, len(f) - 2, 3)}) > 3 for f in F); limpa(n); return nome, vivo and (len(fora) > 140 if nome in ('ok', 'so1') else not fora), (len(fora), cores, max(set(F[0][j:j + 3] for j in range(20, len(F[0]) - 2, 3)), key=F[0].count).hex())
def outra(J1=None):                                                     # dois jogos: cada um na sua vaga, e so nela
    J1 = J1 or JB; n = f'dois{zlib.crc32(J1.name.encode()):x}'; a, b = J0, J1; cartao(n, a, b); L = sorted([a, b], key=lambda p: p.name.upper()); AB2 = [(150, '01'), (154, '0'), (200, '40'), (204, '0'), (240, '01'), (244, '0'), (320, '01'), (324, '0')]
    M = mapa(n + '.img'); M = {**M['S'], **{k: v + 384 * 384 for k, v in M['T'].items()}}; V = json.load(open(VG)); import importlib.util as u; sp = u.spec_from_file_location('tg', B / 'trapacas/gerar.py'); T = u.module_from_spec(sp); sp.loader.exec_module(T); vg = [V['%08X' % T.nome(p.name[:-4])] for p in L]; R = []
    t, F1 = ida(n, 1); s1 = {M[int(x)] // 384 for x in open(n + '.l').read().split() if int(x) in M}; t, F2 = ida(n, 2, 2600, AB2); s2 = {M[int(x)] // 384 for x in open(n + '.l').read().split() if int(x) in M}; _, G1 = vem(n, 1); _, G2 = vem(n, 2, 1300, AB2); limpa(n); return 'dois jogos: ' + J1.name, s1 == {vg[0]} and s2 == {vg[1]} and max(dif(F1, G1) + dif(F2, G2)) < .02, (s1, s2, vg, dif(F1, G1), dif(F2, G2))
J0 = next(p for p in ACH.values() if p.name == 'R-Type (J).pce'); JB = next(p for p in ACH.values() if p.name.startswith('Bomberman (U)'))
def copia():                                                       # o mesmo jogo com outro nome: guarda num, volta no outro
    a = J0; L = [q for q in pathlib.Path(os.environ['MAIS']).rglob('*.pce') if q.name[0] != '.' and q.name != a.name and (lambda d: d[len(d) % 8192:])(q.read_bytes()) == (lambda d: d[len(d) % 8192:])(a.read_bytes())]
    if not L: return 'copia', False, 'nao ha'
    b = L[0]; n = 'copia'; cartao(n, a, b); AB2 = [(150, '01'), (154, '0'), (200, '40'), (204, '0'), (240, '01'), (244, '0'), (320, '01'), (324, '0')]; t, F = ida(n, 1); t2, G = vem(n, 1, 1300, AB2); limpa(n); return 'copia ' + b.name, max(dif(F, G)) < .02 and gr(t2) <= 6, dif(F, G)
def segundo():                                                     # jogos com vaga no SALVOS2.DAT: o primeiro, o ultimo e o Neutopia
    import importlib.util as u; sp = u.spec_from_file_location('tg', B / 'trapacas/gerar.py'); T = u.module_from_spec(sp); sp.loader.exec_module(T); V = json.load(open(VG)); L = sorted((V['%08X' % T.nome(p.name[:-4])], p) for p in ACH.values() if V.get('%08X' % T.nome(p.name[:-4]), 0) >= 384); return [p for i, (v, p) in enumerate(L) if i in (0, len(L) - 1)] + [p for p in ACH.values() if p.name.startswith('Neutopia (U)')]
if __name__ == '__main__':
    with cf.ThreadPoolExecutor(int(os.environ.get('N', 12))) as ex:
        if os.environ.get('JOGOS'):
            k, m = map(int, os.environ['JOGOS'].split('/')); R = list(ex.map(um, list(enumerate(sorted(ACH.items(), key=lambda x: x[1].name)))[k::m] if not os.environ.get('SO') else [(z, x) for z, x in enumerate(sorted(ACH.items(), key=lambda x: x[1].name)) if x[1].name[:-4] in os.environ['SO'].split('|')])); print('jogos', len(R), '| certos', sum(x[2] and max(x[1][:2]) <= .03 for x in R)); [print('  ', x) for x in R if not (x[2] and max(x[1][:2]) <= .03)]
        if os.environ.get('ESTRAGOS'):
            Z = [ex.submit(outra)] + ([ex.submit(copia)] if os.environ.get('MAIS') else []) + [ex.submit(outra, p) for p in segundo()] + [ex.submit(estrago, x) for x in ('ok', 'semestados', 'semsalvos', 'semsalvos2', 'so1', 'marcaestados', 'curtoestados', 'zeros', 'ruido', 'versao', 'marcasalvos', 'bloco4', 'nega')] + [ex.submit(corte, k) for k in (2, 3, 4, 5, 20, 60, 120, 146, 148, 149, 150, 151)]
            for z in Z: x = z.result(); print('OK ' if x[1] else 'MAL', x[0], x[2])
