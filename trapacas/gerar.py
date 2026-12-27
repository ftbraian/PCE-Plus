"""Monta o TRAPACAS.DAT para os jogos de uma pasta. Uso: gerar.py <acervo.json> <pasta dos jogos> <TRAPACAS.DAT>
Setor 0: "PCE-PLUS CODIGO1", setores da lista (1), 0, jogos (2), setores das trapacas (2). As fichas vem duas vezes: em portugues e, tantos setores adiante, em ingles. Lista: codigo do nome (4), setor (2), trapacas (1), 0; em ordem.
Jogo, um setor a cada 9 trapacas: codigo do nome (4), versao (2), lugar da rotina (2), quantos valores cabem (1), 0, interrupcao do jogo (2), somas do 1o banco (2+2);
depois 9 fichas de 48: nome (28), valores (1), ate 5 x endereco (2) e valor (1)."""
import sys, json, zlib, struct, pathlib, importlib.util
def _en():
    s = importlib.util.spec_from_file_location("traduz", pathlib.Path(__file__).resolve().parent / "traduz.py"); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m.EN
EN = _en()
def somas(b):
    x = y = 0
    for v in b: x = (x + v) & 65535; y = (y + x) & 65535
    return struct.pack('<HH', x, y)
EX = {c: 128 + i for i, c in enumerate('áéíóúãõçê')}; EX.update({'â': 142, 'ô': 143})
txt = lambda t: bytes(EX.get(c, ord(c)) for c in t)
def nome(n): return zlib.crc32(''.join(c if 32 <= ord(c) < 127 else '?' for c in n)[:55].upper().encode())
def jogo(k, g, d, en=0):
    tr = g['trapacas'][:45]; corpo = b''.join((txt(t).ljust(28, b'\0') + bytes([len(c)]) + b''.join(struct.pack('<HB', 0x2000 + e, v) for e, v in c)).ljust(48, b'\0') for t, c in tr); assert all(len(t) < 28 for t, _ in tr)
    pt = corpo
    if en: corpo = b''.join((txt(EN[t]).ljust(28, b'\0') + pt[i * 48 + 28:][:20]) for i, (t, _) in enumerate(tr)); assert len(corpo) == len(pt) and all(len(EN[t]) < 28 for t, _ in tr) and len({EN[t] for t, _ in tr}) == len(tr), [(t, EN[t]) for t, _ in tr]
    cab = struct.pack('<IHHBBH', k, zlib.crc32(pt) & 65535, g['espaco'][0], min(100, (g['espaco'][1] - 5) // 5), 0, g['vetor']) + somas(d[:8192])
    return b''.join((cab + corpo[i:i + 432]).ljust(512, b'\0') for i in range(0, len(corpo), 432)), len(tr)
def monta(ac, arquivos):
    C = {g['crc']: g for g in ac.values()}; J = {}; rep = set()
    for n, d in arquivos:
        d = d[len(d) % 8192:]; k = nome(n); c = '%08X' % zlib.crc32(d)
        if k in J and J[k][0] != c: rep.add(k)
        J[k] = (c, d, n)
    L = sorted(k for k, (c, _, _) in J.items() if c in C and k not in rep); ni = -(-len(L) // 64); idx = b''; corpo = b''; ing = b''
    for k in L: s, n = jogo(k, C[J[k][0]], J[k][1]); idx += struct.pack('<IHBB', k, 1 + ni + len(corpo) // 512, n, 0); corpo += s; ing += jogo(k, C[J[k][0]], J[k][1], 1)[0]
    return b'PCE-PLUS CODIGO1'.ljust(16) + (bytes([ni, 0]) + struct.pack('<HH', len(L), len(corpo) // 512)).ljust(496, b'\0') + idx.ljust(ni * 512, b'\xff') + corpo + ing, [J[k][2] for k in L]
if __name__ == '__main__':
    A = [(p.name[:-4], p.read_bytes()) for p in sorted(pathlib.Path(sys.argv[2]).rglob('*')) if p.suffix.lower() == '.pce' and p.name[0] != '.']
    d, L = monta(json.load(open(sys.argv[1])), A); open(sys.argv[3], 'wb').write(d); print(len(L), 'jogos', len(d), 'bytes')
