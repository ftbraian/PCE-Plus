"""Abre pelo menu todos os jogos que nao tem save state e compara com a versao anterior: ninguem trava, e quem tinha imagem continua com imagem.
Uso: abertura.py <sim> <flash.bin> <programa.pce> <aprovados.json> <original> <saida> <pasta de trabalho>; ANTES=flash:programa da versao anterior; MAIS=outras colecoes; N=ao mesmo tempo."""
import sys, os, re, zlib, pathlib, subprocess, concurrent.futures as cf
AN = [os.path.abspath(x) for x in os.environ['ANTES'].split(':')]; OR = [os.path.abspath(sys.argv[5]), os.path.abspath(os.environ['MAIS'])]
sys.dont_write_bytecode = True; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); import mjogo as Z; X = Z.X
com = {zlib.crc32(p.read_bytes()) for p in X.ACH.values()}; L = {}
for d in OR:
    for p in sorted(pathlib.Path(d).rglob('*')):
        if p.suffix.lower() == '.pce' and not p.name.startswith(('._', '!MENU')) and 8192 <= p.stat().st_size <= 2621952: c = zlib.crc32(p.read_bytes()); c in com or L.setdefault(c, p)
def f(a):
    c, p = a; n = f'q{c:x}'; X.cartao(n, p); ev = [(150, '01'), (154, '0'), (220, '01'), (224, '0'), (300, '01'), (304, '0')] + [(q + d, x) for q in (1500, 1700, 1900, 2100) for d, x in ((0, '08'), (6, '0'))]; R = []
    for fl in (X.fl, AN[0]):
        X.fl, v = fl, X.fl
        t = subprocess.run([X.sim, fl, n + '.img', n, ','.join(f'{q}:{x}' for q, x in sorted(ev + [(q, 'foto') for q in (1650, 2090, 2400)] + [(2402, 'fim')], key=lambda e: e[0])), 'jogo'], capture_output=True, text=True).stdout; X.fl = v
        I = [pathlib.Path(f'{n}-{q}.ppm') for q in (1650, 2090, 2400)]; k = max([Z.cores(i.read_bytes()) for i in I if i.exists()] or [0]); [i.unlink() for i in I if i.exists()]
        R.append((re.search(r'fim=(\d)', t)[1] if 'fim=' in t else '-', 'aberto=0' in t, k))
    X.limpa(n); return p.name, R
if __name__ == '__main__':
    k, m = map(int, os.environ.get('PARTE', '0/1').split('/'))
    with cf.ThreadPoolExecutor(int(os.environ.get('N', 6))) as ex: S = list(ex.map(f, list(L.items())[k::m]))
    pior = [(n, r) for n, r in S if (r[0][0] != '1' and r[1][0] == '1') or (r[1][1] and not r[0][1]) or (r[1][2] > 3 and r[0][2] < 3)]; melhor = [(n, r) for n, r in S if r[1][0] != '1' and r[0][0] == '1' or r[0][2] > 3 and r[1][2] < 3]
    print('jogos', len(S), 'abertos', sum(r[0][1] and r[0][0] == '1' for _, r in S), '| pior que antes', len(pior), '| melhor', len(melhor)); [print('  PIOR', *x) for x in pior]; [print('  melhor', *x) for x in melhor]
