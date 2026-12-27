"""Prova de instante: guarda em muitos quadros seguidos e confere que o jogo segue vivo. Pega travas raras, que dependem do momento (ex.: relogio da musica pendente ao voltar).
Uso: como estados.py; FASES=n (padrao 6), SO="nome|nome", PARTE=k/n. Conta quadros em que o jogo parou de vez (opcode invalido) ou que a tela ficou igual ate o fim, com a mesma partida sem guardar como referencia."""
import sys, os, re, zlib, pathlib, concurrent.futures as cf
sys.dont_write_bytecode = True; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); import estados as X
NF = int(os.environ.get('FASES', 6)); G = sorted(X.ACH.values(), key=lambda p: p.name)
if os.environ.get('SO'): G = [p for p in G if p.name[:-4] in os.environ['SO'].split('|')]
if os.environ.get('PARTE'): k, m = map(int, os.environ['PARTE'].split('/')); G = G[k::m]
def f(p):
    n = f'f{zlib.crc32(str(p).encode()):x}'; X.cartao(n, p, SPC='32'); R = []
    for i in range(NF):
        q = 2300 + i * 53; t, F = X.ida(n, i, q); a = re.search(r'fim=(\d)', t)[1]; g = X.gr(t); t2, H = X.vem(n, i, 1300 + i * 17); b = re.search(r'fim=(\d)', t2)[1]; d = X.dif(F, H)
        if a != '1' or b != '1' or g < 150 or max(d) > .03: R.append((i, q, 'guardou' if g >= 150 else f'grav={g}', 'fim', a, b, d))
    X.limpa(n); return p.name, R
if __name__ == '__main__':
    with cf.ThreadPoolExecutor(int(os.environ.get('N', 12))) as ex: L = list(ex.map(f, G))
    print('jogos', len(L), '| sem nenhum problema', sum(not r for _, r in L), '| TRAVAS', sum(x[4] != '1' or x[5] != '1' for _, r in L for x in r)); [print('  ', n[:60], r) for n, r in L if r]
