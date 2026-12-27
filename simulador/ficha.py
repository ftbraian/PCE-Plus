"""Provas da ficha do jogo. Uso: ficha.py <sim> <flash.bin> <programa.pce> <pasta dos jogos> <saida (CAPAS, FOTOS, FICHAS)> <pasta de trabalho>
Botoes rapidos ao acaso na ficha: a tela final tem de ser igual a da mesma situacao alcancada devagar; favoritos e jogo aberto conferidos."""
import sys, os, random, pathlib, concurrent.futures as cf
A = sys.argv; SA = os.path.abspath(A[5]); A[:] = A[:5] + [A[6]]; sys.dont_write_bytecode = True; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); import trapacas as P, favoritos_leitura as FL
ARQ = {k: f'{SA}/{k}.DAT' for k in ('CAPAS', 'FOTOS', 'FICHAS')}; os.environ.update(ARQ)
o = lambda n: next(pathlib.Path(P.orig).rglob(n)); J = sorted([o(n) for n in ('R-Type (J).pce', "Bonk's Adventure (U).pce", "Bomberman '93 (U).pce", 'Gradius (J).pce')], key=lambda p: p.name.upper()) + [sorted(pathlib.Path(P.orig, 'PCE PD').rglob('*.pce'))[3]]
J.sort(key=lambda p: p.name[:-4].upper()); TR = [('%08X' % P.zlib.crc32(P.corta(p.read_bytes()))) in P.C for p in J]
def foto(n, q): return open(f'{n}-{q}.ppm', 'rb').read()
def acaso(s):
    r = random.Random(s); n = f'f{s}'; im = P.cartao(n, J); m = P.Mao().b('01', w=60); i = r.randrange(len(J)); [m.b('40', w=12) for _ in range(i)]; m.q += 60; a = m.foto(); op = 0; fav = 0; v = [0, 1, 2] if TR[i] else [0, 2]
    m.b('01', w=r.randint(8, 40)); 
    for _ in range(r.randint(0, 12)):
        w = r.choice([2, 2, 3, 5, 9, 20])
        k = r.choice(['40', '10', 'fav', '20', '04'])
        if k == 'fav':
            while v[op] != 2: m.b('40', 2, w); op = (op + 1) % len(v)
            m.b('01', 2, w); fav ^= 1
        else: m.b(k, 2, w); op = (op + {'40': 1, '10': -1}.get(k, 0)) % len(v)
    m.q += 60; b = m.foto(); m.b('02', w=80); c = m.foto(); m.b('01', w=r.choice([3, 8, 60])); m.b(r.choice(['01', '08'])); s1, ok = P.roda(im, m, n, 1800); d = J[i].read_bytes(); e = P.espera(d); f = P.flash(n + '.f', len(e)) == e; fv = FL.tema_fav(im)[1] == ([J[i].name[:-4]] if fav else [])
    im = P.cartao(n + 'r', J); m = P.Mao().b('01', w=60); [m.b('40', w=30) for _ in range(i)]; m.q += 90; a2 = m.foto(); m.b('01', w=90)
    if fav: [m.b('40', w=30) for _ in range(v.index(2))]; m.b('01', w=60); [m.b('10', w=30) for _ in range(v.index(2))]
    [m.b('40', w=30) for _ in range(op)]; m.q += 90; b2 = m.foto(); m.b('02', w=120); c2 = m.foto(); s2, o2 = P.roda(im, m, n + 'r', 5)
    R = dict(sim=ok and o2, lista=foto(n, a) == foto(n + 'r', a2), ficha=foto(n, b) == foto(n + 'r', b2), volta=foto(n, c) == foto(n + 'r', c2), jogo=f, fav=fv); 
    if not fav: R['igual'] = foto(n, c) == foto(n, a)
    P.limpa(n); P.limpa(n + 'r'); return f'{s} {J[i].name}', all(R.values()) or ({k for k in R if not R[k]}, op, fav, s1[-160:])
def estrago(c):                                                    # arquivo ausente ou ruim: a ficha abre, joga e volta
    k, t = c; n = f'x{k}{t}'; d = open(ARQ[k], 'rb').read(); x = dict(sem=None, vazio=b'', curto=d[:700], ruido=d[:512] + random.Random(1).randbytes(60000), texto=d[:512 * 12] + b''.join(d[q:q + 16] + random.Random(q).randbytes(496) for q in range(512 * 12, len(d), 512)), marca=b'X' + d[1:])[t]
    if x is None: os_e = ''
    else: open(n + '.d', 'wb').write(x); os_e = n + '.d'
    im = CART(n, k, os_e); m = P.Mao().b('01', w=90); a = m.foto(); m.b('01', w=90); b = m.foto(); m.b('02', w=120); c = m.foto(); m.b('01', w=60).b('01'); s, ok = P.roda(im, m, n, 1800); e = P.espera(J[0].read_bytes()); R = ok and foto(n, a) == foto(n, c) != foto(n, b) and P.flash(n + '.f', len(e)) == e; P.limpa(n); return f'{k} {t}', R or s
def CART(n, k, v):                                                 # cartao com um dos arquivos trocado
    import subprocess; e = {**os.environ, k: v, 'DADOS': n + '.y'}; open(n + '.y', 'wb').write(P.criar.vazio()); subprocess.run(['python3', str(P.aqui / 'cartao.py'), n + '.img', P.prog] + [str(j) for j in J], check=True, env=e); return n + '.img'
def listas(m1):                                                    # ficha aberta pelos favoritos e recentes: volta para a mesma lista; abre certo
    n = 'l' + m1; im = P.cartao(n, J); m = P.Mao().b('01', w=60).b('01', 45, 60).b('40').b('01', 45, 60); e = P.espera(J[1].read_bytes())
    if m1 == 'recentes': m.b('01', w=60).b('01'); P.roda(im, m, n, 1500); m = P.Mao().b('08', 45, 200)
    else: m.b('02', 45, 200).b('40')
    m.q += 90; a = m.foto(); m.b('01', w=90).b('40', w=20).b('02', w=120); b = m.foto(); m.b('01', w=60).b('01'); s, ok = P.roda(im, m, n, 1800); R = ok and foto(n, a) == foto(n, b) and P.flash(n + '.f', len(e)) == e; P.limpa(n); return m1, R or s
if __name__ == '__main__':
    with cf.ThreadPoolExecutor(int(os.environ.get('FIOS', 10))) as ex:
        E = [(k, t) for k in ARQ for t in ('sem', 'vazio', 'curto', 'ruido', 'marca')] + [('FICHAS', 'texto')]
        for f, x in ((estrago, E), (listas, ('favoritos', 'recentes')), (acaso, range(int(os.environ.get('VEZES', 60))))):
            r = list(ex.map(f, x)); print(f.__name__, len(r), 'certos:', sum(k is True for _, k in r)); [print('  ', n, str(k)[:400]) for n, k in r if k is not True]
