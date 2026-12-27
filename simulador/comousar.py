"""Prova das telas Como usar e Sobre, nos dois idiomas e tres temas. Uso: comousar.py <sim> <flash.bin> <programa.pce> <pasta dos jogos> <pasta saida (*.DAT)> <pasta de trabalho>; VEZES=sequencias.
Botoes ao acaso: cada foto tem de ser igual a da pagina que a conta diz; ao sair, o Menu e a lista voltam como antes."""
import sys, os, random, pathlib, concurrent.futures as cf
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); import idioma as I
N = 6; CIMA, BAIXO, DIR, ESQ = '10', '40', '20', '80'
def igual(a, b, e):                                                # no Menu, o desenho dentro do cartucho muda depois de uma tela cheia (desde a v0.13)
    if a == b or e not in ('como', 'sobre') or len(a) != len(b): return a == b
    w, h = map(int, a.split(b'\n', 2)[1].split()); c = len(a) - w * h * 3; z = h * 176 // 240; x = w * 150 // 256
    return all(a[c + y * w * 3:][:x * 3 if y < z else w * 3] == b[c + y * w * 3:][:x * 3 if y < z else w * 3] for y in range(h))
def ref(a):
    l, t = a; n = f'cr{l}{t}'; im = I.cartao(n, I.dad(l, t)); m = I.M(); m.b(BAIXO, w=60); F = {'lista': m.foto()}
    m.b('04', w=50).b(CIMA, w=30); F['sobre'] = m.foto(); m.b(CIMA, w=30); F['como'] = m.foto(); m.b('01', w=50)
    for k in range(N): F[k] = m.foto(); m.b('01', w=50)
    F['volta'] = m.foto(); m.b('02', w=60).b(BAIXO, w=30).b('01', w=50); F['cred'] = m.foto(); s, ok = I.roda(im, m, n); f = {k: I.foto(n, q) for k, q in F.items()}
    return a, f, ok and f['volta'] == f[0] and len({f[k] for k in f if k != 'volta'}) == len(f) - 1
def um(a):
    sem, R = a; r = random.Random(sem); l, t = r.randint(1, 2), r.randint(0, 2); f = R[l, t]; n = f'cu{sem:05d}'; im = I.cartao(n, I.dad(l, t)); m = I.M(); m.b(BAIXO, w=60).b('04', w=50).b(CIMA, w=30).b(CIMA, w=30); e = 'como'; F = []
    for _ in range(r.randint(10, 40)):
        if e == 'como': b = r.choice(['01', '01', BAIXO])
        elif e == 'sobre': b = r.choice(['01', '01', CIMA])
        else: b = r.choice(['01', '01', DIR, DIR, DIR, ESQ, ESQ, CIMA, BAIXO, '08'] + ['02', '04'][:r.randint(0, 2)])
        m.b(b, r.choice([3, 4, 4, 8] + [30] * (b in ('01', '02', '04'))), w=r.choice([40, 60]))
        if e == 'como': e = 0 if b == '01' else 'sobre'
        elif e == 'sobre': e = 'cred' if b == '01' else 'como'
        elif e == 'cred': e = 'sobre' if b in ('01', '02', '04') else e
        elif b in ('02', '04'): e = 'como'
        elif b == '01': e = (e + 1) % N
        elif b == DIR: e = min(e + 1, N - 1)
        elif b == ESQ: e = max(e - 1, 0)
        F.append((m.foto(), e))
    if e not in ('como', 'sobre'): m.b('02', w=60)
    m.b('02', w=100); F.append((m.foto(), 'lista')); s, ok = I.roda(im, m, n); R1 = [igual(I.foto(n, q), f[x], x) for q, x in F]
    [p.unlink() for p in pathlib.Path('.').glob(n + '*')]; return sem, ok, [(i, F[i][1]) for i, v in enumerate(R1) if not v]
if __name__ == '__main__':
    with cf.ThreadPoolExecutor(int(os.environ.get('FIOS', 6))) as ex:
        L = list(ex.map(ref, [(l, t) for l in (1, 2) for t in range(3)])); print('referencias', len(L), 'certas', sum(x[2] for x in L)); R = {a: f for a, f, _ in L}
        U = list(ex.map(um, [(s, R) for s in range(int(os.environ.get('VEZES', 60)))])); print('acaso', len(U), 'certas', sum(ok and not e for _, ok, e in U)); [print('  ', str(u)[:200]) for u in [u for u in U if u[2] or not u[1]][:10]]
