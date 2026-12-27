"""Prova do menu dentro do jogo (SELECT+lado). Uso: como estados.py; PARTE=k/n, SO="nome|nome", FASE=n (muda o instante), N=partidas ao mesmo tempo.
Para cada jogo: (1) abre o menu, anda nele e continua: a imagem segue igual a da mesma partida parada sem menu; (2) guarda pelo menu, sai pelo menu:
o bloco 3 volta a ser o nosso programa, a lista abre na pasta com o jogo escolhido, nada gravado fora dos nossos arquivos; (3) desliga, liga (comeca no inicio), abre e volta ao ponto pelo menu: imagem igual."""
import sys, os, re, zlib, random, pathlib, subprocess, concurrent.futures as cf
sys.dont_write_bytecode = True; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); import estados as X
JAN = int(os.environ.get('JANELA', 60)); FA = int(os.environ.get('FASE', 0)); G = sorted(X.ACH.values(), key=lambda p: p.name); PR = open(X.menu, 'rb').read(); IN = open(X.fl, 'rb').read(); IN, IN2 = IN[:0x180000], IN[0x280000:]
if os.environ.get('SO'): G = [p for p in G if p.name[:-4] in os.environ['SO'].split('|')]
if os.environ.get('PARTE'): k, m = map(int, os.environ['PARTE'].split('/')); G = G[k::m]
b = lambda q, x, n=4: [(q, x), (q + n, '0')]
def roda(n, ev, F, fim):
    e = sorted([(q, x) for q, x in ev] + [(q, 'foto') for q in F] + [(fim, 'fim')], key=lambda x: x[0])
    t = subprocess.run([X.sim, X.fl, n + '.img', n, ','.join(f'{q}:{x}' for q, x in e), 'jogo'], capture_output=True, text=True, env={**os.environ, 'SDGRAVA': '1', 'FLASH_SAIDA': n + '.f', 'DESPEJO': n + '.m', 'SDLISTA': n + '.l'}).stdout; I = []
    for q in F: p = pathlib.Path(f'{n}-{q}.ppm'); I.append(p.read_bytes() if p.exists() else b''); p.exists() and p.unlink()
    return t, I
cores = lambda f: len({f[z:z + 3] for z in range(15, len(f) - 2, 3)})
def perto(a, L): return min(X.dif([a], [x])[0] for x in L)                # a volta pode cair alguns quadros antes ou depois
bom = lambda t: 'fim=1' in t and 'cfg8=0' in t and int(re.search(r'perdidas=(\d+)', t)[1]) < 100
def f(a):
    i, p = a; n = f'k{zlib.crc32(str(p).encode()):x}'; X.cartao(n, p, SPC=str((8, 16, 32, 64, 128)[i % 5])); r = random.Random(i); q = 2300 + FA * 53 + i % 7; lado = ('24', '84')[i % 2]; pl = X.AB + X.comeco(r) + X.acaso(r, 1650, q - 5); de = []; R = {}
    M = (6, 40, 150); viz = range(-12, 13); t0, I0 = roda(n, pl + [(q - 4, '04'), (q, '14'), (q + 160, '0')] + de, [q + 160 + k + d for k in M for d in viz], q + 331)   # parado, sem menu
    t1, I1 = roda(n, pl + [(q - 4, '04'), (q, lado)] + b(q + 40, '0') + b(q + 70, '40') + b(q + 90, '10') + [(q + 110, '01'), (q + 160, '0')] + de, [q + 100] + [q + 160 + k for k in M], q + 331)
    R['continua'] = [perto(x, I0[j * len(viz):(j + 1) * len(viz)]) for j, x in enumerate(I1[1:])]; R['fim1'] = bom(t0) and bom(t1) and 'aberto=0' in t1; R['menu'] = cores(I1[0]) == 3; R['vivo'] = any(cores(x) > 3 for x in I1[1:] + I0)
    s = q + 160; t2, I2 = roda(n, pl + [(q - 4, '04'), (q, lado)] + b(q + 40, '0') + b(q + 70, '40') + [(q + 90, '01'), (s, '0')] + de + [(s + 400, '0')] + [(s + 420, '04'), (s + 424, lado), (s + 450, '0')] + b(s + 490, '10') + b(s + 520, '01') + b(s + 550, '01'), [s + 200, s + 260], s + 1100)
    m = open(n + '.m', 'rb').read(); fl = open(n + '.f', 'rb').read(); mp = X.mapa(n + '.img'); ok = set(mp['S']) | set(mp['T']) | set(mp['D']); g = [int(x) for x in open(n + '.l').read().split()]
    R['fim2'] = bom(t2) and 'aberto=1' in t2; R['programa'] = fl[0x180000:0x180000 + len(PR)] == PR; R['interno'] = fl[:0x180000] == IN and fl[0x280000:] == IN2; R['lugar'] = m[0x1a00:0x1a00 + 55].split(b'\0')[0].decode('latin1')[:40] == ''.join(c if ord(c) < 127 else '?' for c in p.name[:-4])[:40] and m[0x9f] == 1; R['fora'] = len([x for x in g if x not in ok])
    e = 1300 + i % 11; t3, I3 = roda(n, X.AB + [(900, '08'), (906, '0'), (e - 4, '04'), (e, lado)] + b(e + 40, '0') + b(e + 70, '40') + b(e + 90, '40') + [(e + 110, '01'), (e + 400, '0')] + [(z - s + e + 400, x) for z, x in de], [120] + [e + 600 + d for d in range(-JAN, JAN + 1, 1)], e + 601 + JAN)
    R['fim3'] = bom(t3) and 'aberto=0' in t3; R['ponto'] = perto(I2[0], I3[1:]); X.limpa(n)
    ruim = [k for k, v in R.items() if (v is False) or (k == 'fora' and v) or (k == 'ponto' and v > .03) or (k == 'continua' and max(v) > .03)]; return p.name, ruim, R
if __name__ == '__main__':
    with cf.ThreadPoolExecutor(int(os.environ.get('N', 6))) as ex: L = list(ex.map(f, enumerate(G)))
    print('jogos', len(L), 'sem problema', sum(not r for _, r, _ in L)); [print('  ', n[:60], r, R) for n, r, R in L if r]
