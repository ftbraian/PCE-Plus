"""Provas do save state. Uso: provar.py <sim> <flash.bin> <menu.pce> <jogo.pce> <ESTADO.DAT> <SALVO.DAT> <pasta de trabalho>
Joga ao acaso, guarda, segue jogando; desliga; liga, joga outra coisa, volta e repete os mesmos botoes: imagem e RAM tem de ser iguais."""
import sys, os, random, subprocess, pathlib, struct, concurrent.futures as cf
sim, fl, menu, jogo, est, sal, W = [os.path.abspath(x) for x in sys.argv[1:8]]; aqui = pathlib.Path(__file__).resolve().parent; B = aqui.parent; os.makedirs(W, exist_ok=True); os.chdir(W)
def cartao(n, **e):
    y = {**os.environ, 'DADOS': f'{B}/saida/DADOS.DAT', 'TRAPACAS': f'{B}/saida/TRAPACAS.DAT', 'ESTADO': est, 'SALVO': sal, **e}; subprocess.run(['python3', f'{B}/simulador/cartao.py', n + '.img', menu, jogo], check=True, env=y); return n + '.img'
def roda(im, n, ev, fotos, fim, *op):
    e = sorted([(q, b) for q, b in ev] + [(q, 'foto') for q in fotos] + [(fim, 'fim')], key=lambda x: x[0]); return subprocess.run([sim, fl, im, n, ','.join(f'{q}:{b}' for q, b in e), 'jogo', *op], capture_output=True, text=True, env={**os.environ, 'SDGRAVA': '1', 'FLASH_SAIDA': '/dev/null', 'DESPEJO': n + '.m', 'SDLISTA': n + '.l'}).stdout
AB = [(150, '01'), (154, '0'), (220, '01'), (224, '0'), (280, '01'), (284, '0')]                     # pasta, ficha, jogar
TRAP = [(150, '01'), (154, '0'), (220, '01'), (224, '0'), (260, '40'), (264, '0'), (280, '01'), (284, '0'), (330, '01'), (334, '0'), (350, '40'), (354, '0'), (370, '01'), (374, '0'), (400, '08'), (404, '0')]
def acaso(r, a, b, run=False):
    e = []; q = a
    while q < b: e.append((q, r.choice(['01', '20', '40', '80', '10', '21', '11', '41', '02', '00'] + (['08'] if run else [])))); q += r.randint(5, 40)
    return e + [(b, '0')]
def inicio(r): e = []; q = 700; [e.extend([(q + i * 90, r.choice(['08', '01'])), (q + i * 90 + 6, '0')]) for i in range(9)]; return e
K = (6, 40, 150, 400); SEG = 160
def ram(n): return open(n + '.m', 'rb').read()[:8192]
def limpa(n): [p.unlink() for p in pathlib.Path('.').iterdir() if p.name.startswith((n + '.', n + '-'))]
def ida(n, im, s, op, ab, q): r = random.Random(s); ev = ab + inicio(r) + acaso(r, 1600, q - 2) + [(q, '14'), (q + SEG, '0')] + acaso(random.Random(s + 1), q + SEG + 8, q + SEG + 390); t = roda(im, n, ev, [q + SEG + k for k in K], q + SEG + 401, *op); return t, [open(f'{n}-{q + SEG + k}.ppm', 'rb').read() for k in K], ram(n)
def vem(n, im, s, op, ab, q, outro): r = random.Random(outro); ev = ab + (inicio(r) + acaso(r, 1600, q - 2) if q > 1600 else []) + [(q, '44'), (q + SEG, '0')] + acaso(random.Random(s + 1), q + SEG + 8, q + SEG + 390); t = roda(im, n, ev, [q + SEG + k for k in K], q + SEG + 401, *op); return t, [open(f'{n}-{q + SEG + k}.ppm', 'rb').read() for k in K], ram(n)
def dif(x, y): return [round(sum(a != b for a, b in zip(u[::3], v[::3])) / (len(u) // 3), 4) if len(u) == len(v) else 1 for u, v in zip(x, y)]
def par(s):
    n = f'p{s}'; r = random.Random(s * 7); op = ('seis',) if s % 3 == 1 else (); ab = TRAP if s % 4 == 3 else AB; q = r.randint(1500, 4200); q2 = r.choice([900, r.randint(1200, 1590), r.randint(1700, 3500)]); im = cartao(n, SPC=str(r.choice([8, 16, 32, 64, 128])), **({} if s % 2 else {'SALVO_PARTIDO': '1'}))
    t, f, m = ida(n, im, s, op, ab, q); t2, g, m2 = vem(n, im, s, op, AB if ab is AB else [(150, '08'), (154, '0')], q2, s + 1000); d = dif(f, g); dm = sum(a != b for a, b in zip(m, m2)); ok = all('perdidas=0' in x and 'cfg8=0' in x and 'cfg=03 map=43 aberto=0' in x for x in (t, t2)); limpa(n); return f'{s} {op} q={q} q2={q2} trap={ab is TRAP}', d, dm, ok
def salvo(im):                                                    # setores do SALVO.DAT (inteiro no cartao falso)
    d = open(im, 'rb'); b = d.read(80 << 20); i = b.index(b'PCE-PLUS SALVO 1'); assert not i % 512; return i // 512
def lidos(n): return {int(x) for x in open(n + '.l').read().split()}
def clona(a, b): subprocess.run(['cp', '-c', a, b], check=True)          # clone do APFS: a imagem de 4 GB nao e copiada de verdade
def corte(k):                                                      # guarda 1; ao guardar 2, a energia cai na gravacao k: a volta tem de dar em 1, ou em 2 se ja estava pronto
    n = f'c{k}'; im = cartao(n, SALVO_PARTIDO='1'); ida(n, im, 5, (), AB, 2000); r1 = vem(n, im, 5, (), AB, 1300, 77)[1:]
    q = 2600; r = random.Random(9); ev = AB + inicio(r) + acaso(r, 1600, q - 2) + [(q, '14'), (q + SEG, '0')]; clona(im, n + '.z'); roda(im, n, ev, [], q + SEG + 5); r2 = vem(n, im, 5, (), AB, 1300, 77)[1:]
    clona(n + '.z', im); t = roda(im, n, ev, [], q + SEG + 5, f'sdcorte={k}'); f = vem(n, im, 5, (), AB, 1300, 77)[1:]; x = 1 if f == r1 else 2 if f == r2 else 0; limpa(n); return k, x, 'fim=5' in t, r1 != r2
def sem(op, **e):                                                  # sem poder guardar: o jogo tem de abrir e seguir, sem gravar nada alem dos recentes
    n = 'e' + op; o = ()
    if op == 'marca': d = bytearray(open(sal, 'rb').read()); d[3] ^= 1; open('m.dat', 'wb').write(d); e = {'SALVO': os.path.abspath('m.dat')}
    if op == 'semsalvo': e = {'SALVO': ''}
    if op == 'semestado': e = {'ESTADO': ''}
    if op == 'bloco4': e = {'SPC': '4'}
    if op == 'curto': open('u.dat', 'wb').write(open(sal, 'rb').read()[:-512]); e = {'SALVO': os.path.abspath('u.dat')}
    if op == 'nega': o = ('sdnega',)
    im = cartao(n, **e); a = [ram(n) for _ in (0,) if roda(im, n, AB + inicio(random.Random(3)) + acaso(random.Random(4), 1600, 2700), [2690], 2701)][0]; fa = open(n + '-2690.ppm', 'rb').read()
    q = 2000 if op != 'volta' else 1700; t = roda(im, n, AB + inicio(random.Random(3)) + [(1600, '0'), (1700, '44' if op == 'vazio' else '14'), (1860, '0')], [1850, 2690], 2701, *o); g = open(n + '-2690.ppm', 'rb').read(); cor = open(n + '-1850.ppm', 'rb').read()[-3:]
    vivo = len(set(g[j:j + 3] for j in range(15, len(g), 3))) > 3; k = len(lidos(n)); limpa(n); return op, 'jogo segue:', vivo, 'setores gravados:', k, 'certo:', 'perdidas=0' in t and 'cfg=03 map=43 aberto=0' in t, 'cor', tuple(cor)
if __name__ == '__main__':
    if os.environ.get('SO') != 'pares':
        with cf.ThreadPoolExecutor(12) as ex:
            c = list(ex.map(corte, [2, 3, 4, 5, 18, 19, 60, 100, 146, 147, 148, 149, 150, 151])); print('cortes:', [(k, x, a) for k, x, a, _ in c], '| certos:', all(x and (x == 1 or k >= 148) for k, x, _, _ in c), '| as duas diferem:', all(d for *_, d in c))
            [print('  ', *x) for x in ex.map(sem, ['vazio', 'marca', 'semsalvo', 'semestado', 'bloco4', 'curto', 'nega'])]
    N = int(os.environ.get('VEZES', 24))
    with cf.ThreadPoolExecutor(14) as ex:
        R = list(ex.map(par, range(N))); print('idas e voltas:', N, '| imagem igual:', sum(not any(x[1]) for x in R), '| registradores e mapa certos:', sum(x[3] for x in R)); [print('  ', x) for x in R if any(x[1]) or not x[3]]
