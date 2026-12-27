"""Provas dos sons do menu. Uso: sons.py <sim> <flash.bin> <programa.pce> <pasta dos jogos> <pasta saida (*.DAT)> <pasta de trabalho>
WAV=<arquivo>: grava uma amostra dos cinco sons."""
import sys, os, re, struct, pathlib, concurrent.futures as cf
sys.argv[7:] = []; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); import idioma as I; T = I.T
def fonte():
    s = (pathlib.Path(__file__).resolve().parent.parent / 'menu/menu.s').read_text(encoding='utf-8'); s = s[s.index('\ntsom:'):s.index('\nonda:')]; R = [[]]
    for l in s.splitlines():
        m = re.search(r'SPAS\s+(\d+),(\d+),(\d+)', l)
        if m: R[-1].append(tuple(map(int, m.groups())))
        elif re.search(r'\bdb\s+0', l): R.append([])
    return dict(zip(('mov', 'ok', 'vol', 'mar', 'avi'), R[1:6]))
S = fonte(); Q = 119318.0                                           # ciclos por quadro, aproximado
def som(n, m, im, d=5, fl=None):
    e = dict(SOMLOG=n + '.log'); s, k = I.roda(im, m, n, d, fl, **e); L = [(int(a), int(b), int(c, 16), int(v, 16)) for a, b, c, v in (l.split() for l in open(n + '.log'))]; f = N = 0; R = []; ton = 0
    for c, q, o, v in L:                                            # passos (ciclo, quadro, nota, volume) e silencios
        if o == 0x802: f = f & 0xF00 | v
        if o == 0x803: f = f & 0xFF | (v & 15) << 8
        if o == 0x804: R.append((c, q, f, v & 31 if v & 128 else -1))
        if o == 0xC01: ton = v & 1
    return s, k, [r for r in R if r[1] > 5], ton, L
def corta(R):                                                       # separa em sons: termina no silencio (-1)
    X = []; a = []
    for r in R:
        if r[3] < 0:
            if a: X.append((a, r[0]))
            a = []
        else: a.append(r)
    return X, a
def qual(a, fim):                                                   # nome do som e maior erro de duracao, em quadros
    for n, p in S.items():
        if [(x[2], x[3]) for x in a] == [(f, v) for f, v, _ in p]: t = [x[0] for x in a] + [fim]; return n, max(abs((t[i + 1] - t[i]) / Q - p[i][2]) for i in range(len(p)))
    return '?', 99
def toques(_):                                                      # um botao de cada vez, em varias telas
    n = 'toq'; im = I.cartao(n, I.dad(1)); m = I.M(); E = []; b = lambda k, e, h=4, w=70: (m.b(k, h, w), E.extend(e))
    b('40', ['mov']); b('10', ['mov']); b('01', ['ok'], w=150); b('40', ['mov']); b('01', ['ok'], w=150); b('40', ['mov']); b('40', ['mov']); b('01', ['?'], w=150); b('02', ['vol'], w=150)   # '?': escolher, cortado pelo som de marcar
    b('02', ['vol'], w=150); b('04', ['ok']); b('02', ['vol'])
    s, k, R, ton, L = som(n, m, im); X, r = corta(R); V = [qual(*x) for x in X]; T.limpa(n); return n, (k and not r and not ton and [v[0] for v in V if v[0] != 'mar'] == E and max(v[1] for v in V if v[0] != '?') < 1.3) or (E, V, r, ton, s)
def marca(_):                                                       # segurar I: escolhe e depois marca; o aviso de lista vazia
    n = 'mar'; im = I.cartao(n, I.dad(1)); m = I.M(); m.b('01', w=150).b('01', 45, 120); s, k, R, ton, L = som(n, m, im); V = [qual(*x) for x in corta(R)[0]]; T.limpa(n); return n, (k and [v[0] for v in V] == ['ok', 'ok', 'mar'] and max(v[1] for v in V) < 1.3) or (V, s)
def desliga(l):                                                     # Menu > Sons: cala, fica depois de desligar, e volta
    n = f'des{l}'; im = I.cartao(n, I.dad(l)); m = I.M(); m.b('04', w=50).b('10').b('10').b('10').b('01', w=60); q = m.q; m.b('40', w=40).b('02', w=100).b('40').b('01', w=150)
    s, k, R, ton, L = som(n, m, im); A = [r for r in R if r[1] > q and r[3] > 0]; g = I.aj(im); R1 = [k, not A, not ton, g[14] == 1, g[13] in (0, l)]
    m = I.M(); m.b('40').b('01', w=150).b('01', w=100).b('02', w=100); s, k, R, ton, L = som(n, m, im); R1 += [k, not [r for r in R if r[3] > 0]]
    m = I.M(); m.b('04', w=50).b('10').b('10').b('10').b('01', w=60); s, k, R, ton, L = som(n, m, im); V = [qual(*x)[0] for x in corta(R)[0]]; R1 += [V == ['mar'], not ton]; m.b('02', w=100); s, k, R, ton, L = som(n, m, im); R1 += [I.aj(im)[14] in (0, 1)]
    T.limpa(n); return n, all(R1) or (R1, V, g[:16])
def velhos(v):                                                      # valor estranho no ajuste: ligado (so 1 desliga)
    n = f'val{v}'; im = I.cartao(n, T.criar.vazio()[:512 * 73] + T.criar.parte(36, 0, 1, bytes(14) + bytes([v])) + T.criar.vazio()[512 * 74:]); m = I.M(); m.b('40', w=60); s, k, R, ton, L = som(n, m, im); T.limpa(n); return n, k and bool([r for r in R if r[3] > 0]) == (v != 1) or s
def abre(i):                                                        # jogo aberto: calado, temporizador parado e sem aviso pendente antes de apagar
    n = f'abr{i}'; im = I.cartao(n, I.dad(1)); m = I.M(); m.b('01', w=60); [m.b('40', w=20) for _ in range(i)]; m.b('01', w=60).b('01'); q = m.q
    s, k, R, ton, L = som(n, m, im, 260); u = max([r[1] for r in R], default=0); M = [x for x in L if x[2] == 0x1403]; C = [x for x in L if x[2] == 0xC01]; X, r = corta([x for x in R if x[1] < q + 400]); T.limpa(n); return n, (k and not r and not ton and M[-1][0] > C[-1][0] - 1) or (r, ton, C[-2:], M[-2:], s)
def acaso(sem):                                                     # botoes ao acaso: todo som termina, nenhum passo muito longo
    import random; r = random.Random(900 + sem); n = f'som{sem}'; im = I.cartao(n, I.dad(1)); m = I.M(); [m.b(r.choice(['01', '40', '40', '10', '20', '80', '02', '02', '04', '08']), r.choice([3, 4, 45]), r.choice([8, 15, 30, 80])) for _ in range(30)]; s, k, R, ton, L = som(n, m, im, 300)
    t = [(R[i + 1][0] - R[i][0]) / Q for i in range(len(R) - 1) if R[i][3] > 0]; T.limpa(n); return n, (k and R and (R[-1][3] <= 0 or 'aberto=0' in s) and max(t) < 8) or (k, R[-1:], max(t or [0]), s)
def wav(p):
    F = 44100; o = [4,9,14,18,22,25,27,29,30,31,31,30,29,28,27,26,24,22,19,16,13,10,8,6,4,3,2,1,1,1,1,2]; b = []; ph = 0
    for n in S:
        for f, v, d in S[n]:
            hz = 3579545 / 32 / f; a = 10 ** (-(31 - v) * 1.5 / 20) if v else 0
            for _ in range(int(F * d / 59.8)): ph = (ph + hz / F) % 1; b.append(int((o[int(ph * 32)] - 15.5) / 15.5 * a * 20000))
        b += [0] * (F // 2)
    d = struct.pack(f'<{len(b)}h', *b); open(p, 'wb').write(b'RIFF' + struct.pack('<I', 36 + len(d)) + b'WAVEfmt ' + struct.pack('<IHHIIHH', 16, 1, 1, F, F * 2, 2, 16) + b'data' + struct.pack('<I', len(d)) + d)
if __name__ == '__main__':
    if os.environ.get('WAV'): wav(os.path.abspath(os.path.join(os.environ.get('PWD', '.'), os.environ['WAV'])))
    P = [(toques, 0), (marca, 0), (desliga, 1), (desliga, 2)] + [(velhos, v) for v in (0, 1, 2, 255)] + [(abre, i) for i in range(3)] + [(acaso, i) for i in range(int(os.environ.get('VEZES', 40)))]
    with cf.ThreadPoolExecutor(int(os.environ.get('FIOS', 12))) as x:
        for f in cf.as_completed([x.submit(f, a) for f, a in P]):
            n, r = f.result(); print('OK' if r is True else 'FALHA', n, '' if r is True else str(r)[:900])
