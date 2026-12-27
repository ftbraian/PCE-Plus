"""Provas da troca de idioma. Uso: idioma.py <sim> <flash.bin> <programa.pce> <pasta dos jogos> <pasta saida (*.DAT)> <pasta de trabalho> [flash da versao anterior]
ANTIGO=<pasta>: arquivos .DAT da versao anterior."""
import sys, os, random, struct, pathlib, subprocess, concurrent.futures as cf
A = sys.argv; SA = os.path.abspath(A[5]); FV = os.path.abspath(A[7]) if len(A) > 7 else None; A[:] = A[:5] + [A[6]]; AN = os.environ.get('ANTIGO') and os.path.abspath(os.environ['ANTIGO'])
sys.dont_write_bytecode = True; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); import trapacas as T, favoritos_leitura as FL
o = lambda n: next(pathlib.Path(T.orig).rglob(n)); J = sorted([o(n) for n in ('R-Type (J).pce', "Bonk's Adventure (U).pce", "Bomberman '93 (U).pce", 'Gradius (J).pce')], key=lambda p: p.name.upper()); PR = open(T.prog, 'rb').read()
SV = 'vazio.sv'; open(SV, 'wb').write(b''.join(b'PCE-PLUS SALVO 1'.ljust(384 * 512, b'\0') for _ in range(40)))
def arq(d, **t): return {k: f'{d}/{v}.DAT' for k, v in dict(CAPAS='CAPAS', FOTOS='FOTOS', FICHAS='FICHAS', ESTADO='ESTADOS', TRAPACAS='TRAPACAS').items()} | {'SALVO': SV} | t if sys.version_info >= (3, 9) else {}
def dad(l=0, tema=0): return T.criar.vazio()[:512 * 73] + T.criar.parte(36, 0, 1, bytes([tema]) + bytes(12) + bytes([l])) + T.criar.vazio()[512 * 74:]
def cartao(n, d=None, prog=None, **t):
    open(n + '.y', 'wb').write(d or T.criar.vazio()); subprocess.run(['python3', str(T.aqui / 'cartao.py'), n + '.img', prog or T.prog] + [str(j) for j in J], check=True, env={**os.environ, **arq(t.pop('D', SA), **t), 'DADOS': n + '.y'}); return n + '.img'
def roda(im, m, n, d=5, fl=None, **e):
    s = subprocess.run([T.sim, fl or T.fl, im, n, m.r + f'{m.q + d}:fim', 'jogo'], capture_output=True, text=True, env={**os.environ, 'SDGRAVA': '1', 'FLASH_SAIDA': n + '.f', 'DESPEJO': n + '.m', **e}).stdout; return s, 'perdidas=0' in s and 'cfg8=0' in s
def foto(n, q): return open(f'{n}-{q}.ppm', 'rb').read()
def aj(im): return T.criar.le(FL.dados(im))[36][1]                 # ajustes: tema em 0, idioma em 13
def M(q=0): m = T.Mao(); m.q += q; return m
def troca(m, k=1): m.b('04', w=50).b('10').b('10').b('10').b('10'); [m.b('01', w=30) for _ in range(k)]; return m.b('02', w=80)
def passeio(m, F):                                                 # as telas todas
    m.b('01', w=150); F.append(m.foto()); m.b('04', w=40); F.append(m.foto()); m.b('02', w=60).b('01', w=150); F.append(m.foto()); m.b('40').b('01', w=80); F.append(m.foto()); m.b('02', w=150).b('02', w=150); m.b('04', 45, 60); F.append(m.foto()); m.b('02', w=60).b('02', w=150); F.append(m.foto()); return m
def guarda(l):                                                     # troca, desliga e liga: a escolha fica; tema, favorito e a tela sao os mesmos de quem ja ligou nesse idioma
    n = f'g{l}'; im = cartao(n, dad(3 - l, 1)); a = M(); a.b('01', w=60).b('01', 45, 60).b('02', w=60); troca(a); s, k = roda(im, a, n); R = [k, aj(im)[0] == 1, aj(im)[13] == l, FL.tema_fav(im)[1] == [J[0].name[:-4]]]; F = []; m = passeio(M(60), F); s, k = roda(im, m, n); R.append(k); X = [foto(n, q) for q in F]
    i2 = cartao(n + 'r', dad(l, 1)); a = M(); a.b('01', w=60).b('01', 45, 60); roda(i2, a, n + 'r'); s, k = roda(i2, m, n + 'r'); R += [k, X == [foto(n + 'r', q) for q in F], len(set(X)) == 6 or len(set(X)) == 5]; T.limpa(n); T.limpa(n + 'r'); return n, all(R) or (R, s)
def titulo(c):                                                     # troca com favoritos, recentes, resultado da busca ou uma pasta abertos: igual a quem ja estava no idioma
    onde, l = c; n = f't{onde}{l}'; f = []
    for d in (dad(3 - l), dad(l)):
        im = cartao(n + str(len(f)), d); a = M(); a.b('01', w=60).b('01', 45, 60).b('01', w=60).b('08'); roda(im, a, n + str(len(f)), 600); m = M(60)
        if onde == 'favoritos': m.b('02', 45, 200)
        if onde == 'recentes': m.b('08', 45, 200)
        if onde == 'busca': m.b('04', 45, 60); [m.b('20') for _ in range(6)]; m.b('01').b('40').b('20').b('20').b('01', w=300).b('08', w=300)   # GR
        if onde == 'pasta': m.b('01', w=90)
        if onde == 'raiz': m.q += 60
        troca(m, 1 if not f else 2); m.q += 150; Q = [m.foto()]; m.b('02', w=200); Q.append(m.foto()); m.b('01', w=200); Q.append(m.foto()); s, k = roda(im, m, n + str(len(f))); f.append(([foto(n + str(len(f)), q) for q in Q], k)); T.limpa(n + str(len(f) - 1))
    return n, f[0] == f[1] and f[0][1] or ([a == b for a, b in zip(f[0][0], f[1][0])], s)
def raizfav(l):                                                    # favorito da raiz guardado num idioma e visto no outro: ", em Inicio" acompanha
    n = f'r{l}'; im = cartao(n, dad(3 - l)); a = M(); [a.b('40') for _ in range(7)]; a.b('01', 45, 60); roda(im, a, n); m = M(); troca(m); m.b('02', 45, 200); q = m.foto(); s, k = roda(im, m, n); X = foto(n, q)
    i2 = cartao(n + 'r', dad(l)); roda(i2, a, n + 'r'); m = M(); m.b('02', 45, 200); m.q += 100; q = m.foto(); s, k2 = roda(i2, m, n + 'r'); r = k and k2 and X == foto(n + 'r', q) and FL.tema_fav(i2)[1] != []; T.limpa(n); T.limpa(n + 'r'); return n, r or s
def acaso(sem):                                                    # os mesmos botoes nos dois idiomas: mesmo jogo aberto e mesmos favoritos, recentes e trapacas
    r = random.Random(sem); m = M(); B = [(r.choice(['01', '01', '40', '40', '40', '10', '20', '80', '02', '04', '08']), r.choice([3, 4, 4, 4, 45]), r.choice([12, 20, 40, 90])) for _ in range(r.randint(8, 40))]; [m.b(*x) for x in B]; X = []
    for l in (1, 2):
        n = f'a{sem}-{l}'; n = f'a{sem}l{l}'; im = cartao(n, dad(l)); s, k = roda(im, m, n, 900); d = T.criar.le(FL.dados(im)); c = {p: bytes(v[1]) for p, v in d.items()}; t = c.pop(36); x = open(n + '.f', 'rb').read(); u = open(n + '.m', 'rb').read()[0xFA]; ab = 'aberto=0' in s
        X.append((k, {p: b''.join(v[i * 124:i * 124 + 68] + v[i * 124 + 86:i * 124 + 124] for i in range(4)) for p, v in c.items()}, t[:13], b'x'.join((x[:0x200022], x[0x200023:0x202022], x[0x202023:])), ab)); T.limpa(n)
    return n, (X[0] == X[1] and X[0][0]) or [a == b for a, b in zip(*X)]
def velho(sem):                                                    # portugues: imagem igual a da versao anterior com os mesmos botoes (fora do Menu, que ganhou uma linha)
    r = random.Random(500 + sem); m = M(120); F = []
    for _ in range(r.randint(6, 25)): m.b(r.choice(['01', '40', '40', '10', '20', '80', '02', '08']), r.choice([3, 4, 4, 4, 45]), r.choice([40, 90])); r.random() < .4 and (setattr(m, 'q', m.q + 160), F.append(m.foto()))
    X = []
    for v, fl, D, pr in (('v', FV, AN or SA, T.prog), ('n', None, SA, None)):
        n = f'v{sem}{v}'; im = cartao(n, None, pr, D=D); s, k = roda(im, m, n, 700, fl); X.append((k, [foto(n, q) for q in F], {p: [bytes(v[1][i * 124:i * 124 + 56] + v[1][i * 124 + 64:i * 124 + 124]) for i in range(4)] for p, v in T.criar.le(FL.dados(im)).items()})); T.limpa(n)   # sem o lugar e o tamanho: o proprio menu cresceu
    return f'v{sem}', X[0] == X[1] and X[0][0] or (X[0][0], X[1][0], [a == b for a, b in zip(X[0][1], X[1][1])], X[0][2] == X[1][2])
def mistura(c):                                                    # arquivos da versao anterior com o menu em ingles: abre, volta, sem tela estranha
    k, t = c; n = f'x{k}{t}'; V = f'{AN or SA}/{dict(ESTADO="ESTADOS").get(k, k)}.DAT'; d = open(V, 'rb').read(); x = dict(velho=d, sem=None, curto=d[:700], ruido=d[:512] + random.Random(1).randbytes(60000))[t]
    if x is not None: open(n + '.d', 'wb').write(x)
    im = cartao(n, dad(2), **{k: '' if x is None else n + '.d'}); F = []; m = passeio(M(60), F); m.b('01', w=60).b('01', w=60).b('01'); s, ok = roda(im, m, n, 1800); e = T.espera(J[0].read_bytes()); g = T.flash(n + '.f', len(e)); T.limpa(n); return n, ok and sum(a != b for a, b in zip(g, e)) <= 20 or s   # 20: o desvio do save state
def outros(_):                                                     # valor estranho guardado: portugues; sem DADOS.DAT a troca vale ate desligar
    R = []; F = []; m = passeio(M(60), F); X = []
    for i, l in enumerate((0, 1, 3, 200)): im = cartao(f'o{i}', dad(l)); s, k = roda(im, m, f'o{i}'); X.append([foto(f'o{i}', q) for q in F]); R.append(k); T.limpa(f'o{i}')
    return 'outros', all(R) and X[0] == X[1] == X[2] == X[3] or (R, s)
if __name__ == '__main__':
    k, q = map(int, os.environ.get('PARTE', '0/1').split('/'))
    P = [(guarda, 1), (guarda, 2), (outros, 0), (raizfav, 1), (raizfav, 2)] + [(titulo, (w, l)) for w in ('favoritos', 'recentes', 'busca', 'pasta', 'raiz') for l in (1, 2)] + [(mistura, (a, t)) for a in ('FICHAS', 'TRAPACAS', 'ESTADO') for t in ('velho', 'sem', 'curto', 'ruido')] + [(acaso, i) for i in range(int(os.environ.get('VEZES', 80)))] + ([(velho, i) for i in range(int(os.environ.get('VEZES', 80)))] if FV else [])
    with cf.ThreadPoolExecutor(int(os.environ.get('FIOS', 12))) as ex: L = list(ex.map(lambda a: (a[0].__name__,) + tuple(a[0](a[1])), P[k::q]))
    for f in dict.fromkeys(x[0] for x in L): y = [x for x in L if x[0] == f]; print(f, len(y), 'certos', sum(x[2] is True for x in y)); [print('  ', x[1], str(x[2])[:400]) for x in y if x[2] is not True]
