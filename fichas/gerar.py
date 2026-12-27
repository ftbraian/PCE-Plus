"""Monta o FICHAS.DAT. Uso: gerar.py <pasta dados> <capas/ligacoes.json> <pasta dos jogos> <FICHAS.DAT>
Setor 0 e lista como no TRAPACAS.DAT, com a marca "PCE-PLUS FICHAS1". Um setor por jogo: codigo do nome (4), 12 zeros e textos prontos:
linha (13 a 21), coluna (1 a 18), 1 = letra fraca, texto, 0. Linha 0 = fim."""
import sys, json, re, struct, zlib, pathlib
sys.dont_write_bytecode = True; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / 'trapacas')); import gerar as G
GEN = {"Action": 'Ação', "Shoot'em Up": 'Nave', 'Platform': 'Plataforma', 'Sports': 'Esporte', 'Role-playing (RPG)': 'RPG', 'Racing': 'Corrida', 'Board': 'Tabuleiro', 'Strategy': 'Estratégia', 'Puzzle': 'Raciocínio', 'Adventure': 'Aventura', 'Shooter': 'Tiro', 'Pinball': 'Pinball', 'Gambling': 'Apostas', 'Fighting': 'Luta', 'Simulation': 'Simulação', 'Sports with Animals': 'Esporte', 'Quiz': 'Perguntas', "Beat'em Up": 'Pancadaria', 'Lightgun Shooter': 'Tiro'}
ING = {'Ação': 'Action', 'Nave': "Shoot'em up", 'Plataforma': 'Platform', 'Esporte': 'Sports', 'RPG': 'RPG', 'Corrida': 'Racing', 'Tabuleiro': 'Board', 'Estratégia': 'Strategy', 'Raciocínio': 'Puzzle', 'Aventura': 'Adventure', 'Tiro': 'Shooter', 'Pinball': 'Pinball', 'Apostas': 'Gambling', 'Luta': 'Fighting', 'Simulação': 'Simulation', 'Perguntas': 'Quiz'}   # a metade de cima do setor (a partir de 272) traz os mesmos textos em ingles
ROT = {'Ano': 'Year', 'Jogadores': 'Players', 'Gênero': 'Genre', 'Produtora': 'Developer', 'Editora': 'Publisher'}
CUR = {'Turbo Technologies, Inc.': 'Turbo Technologies', 'Brøderbund Software': 'Broderbund', 'Radiance Software / Interactive Designs': 'Radiance Software', 'Advance Communication Company': 'Advance Commun.', 'Adventure Planning Service': 'Adventure Planning', 'Kindle Imagine Develop': 'Kindle Imagine', 'Manley and Associates': 'Manley & Assoc.', 'Victor Entertainment': 'Victor Ent.'}
lim = lambda n: re.sub(r'[&*/:`<>?\\|"]', '_', n)
def le(d):
    C, N = {}, {}
    for f, k in (('releaseyear', 'releaseyear'), ('genre', 'genre'), ('maxusers', 'users'), ('developer', 'developer'), ('publisher', 'publisher')):
        for b in re.split(r'\ngame \(', open(f'{d}/m-{f}.dat', encoding='utf-8').read())[1:]:
            v = re.search(r'\n\t' + k + r' "?([^"\n]+)"?', b); c = re.search(r'crc ([0-9A-Fa-f]{8})', b); n = re.search(r'comment "([^"]+)"', b)
            if v and c: C.setdefault(c[1].upper(), {})[f] = v[1]
            if v and n: N.setdefault(lim(n[1]), {})[f] = v[1]
    return C, N
def curto(t): t = CUR.get(t, t); return t if len(t) <= 18 else t[:18].rsplit(' ', 1)[0]
def ficha(y, en=0):
    R = lambda a: ROT[a] if en else a
    o = b''; P = lambda l, c, f, t: bytes((l, c, f)) + G.txt(t) + b'\0'; l = 13
    j = y.get('maxusers'); an = y.get('releaseyear'); an = an if an and an < '2000' else None
    for a, v in (('Ano', an), ('Jogadores', j and ('1' if j == '1' else ('1 to ' if en else '1 a ') + j)), ('Gênero', GEN.get(y.get('genre')))):
        if v and a == 'Gênero' and en: v = ING.get(v, v)
        a = R(a)
        if v: assert len(a) + 1 + len(v) <= 18, v; o += P(l, 1, 1, a) + P(l, len(a) + 2, 0, v); l += 1
    for l, a, v in ((17, 'Produtora', y.get('developer')), (20, 'Editora', y.get('publisher'))):
        if v: o += P(l, 1, 1, R(a)) + P(l + 1, 1, 0, curto(v))
    assert len(o) < 220; return o
def monta(dados, lig, arquivos):
    C, N = le(dados); J = {}; ex = 0
    for n, d in arquivos:
        y = C.get('%08X' % zlib.crc32(d[len(d) % 8192:])); ex += bool(y)
        if not y: v = (lig.get(n + '.pce') or [None])[0]; y = v and N.get(v[:-4])
        f = ficha(y).ljust(256, b'\0') + ficha(y, 1) if y and ficha(y) else b''
        if f: J.setdefault(G.nome(n), (f, n))
    L = sorted(J); ni = -(-len(L) // 64); i = b''.join(struct.pack('<IHBB', k, 1 + ni + q, 1, 0) for q, k in enumerate(L))
    c = b''.join((struct.pack('<I', k) + bytes(12) + J[k][0]).ljust(512, b'\0') for k in L)
    return b'PCE-PLUS FICHAS1' + (bytes([ni, 0]) + struct.pack('<H', len(L))).ljust(496, b'\0') + i.ljust(ni * 512, b'\xff') + c, len(L), ex
if __name__ == '__main__':
    A = [(p.name[:-4], p.read_bytes()) for p in sorted(pathlib.Path(sys.argv[3]).rglob('*')) if p.suffix.lower() == '.pce' and p.name[0] != '.']
    d, n, ex = monta(sys.argv[1], json.load(open(sys.argv[2])), A); open(sys.argv[4], 'wb').write(d); print(n, 'fichas;', ex, 'pela versao exata;', len(d), 'bytes')
