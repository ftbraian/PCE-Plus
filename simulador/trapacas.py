"""Provas das trapacas. Uso: trapacas.py <sim> <flash.bin> <programa.pce> <pasta dos jogos> <pasta de trabalho>
Marca trapacas ao acaso em cada jogo do acervo, abre e compara a flash com o arquivo + rotina, byte a byte."""
import sys, os, json, random, struct, zlib, pathlib, subprocess, concurrent.futures as cf
sim, fl, prog, orig, W = [os.path.abspath(x) for x in sys.argv[1:6]]; aqui = pathlib.Path(__file__).resolve().parent; os.makedirs(W, exist_ok=True); os.chdir(W); sys.dont_write_bytecode = True
sys.path[:0] = [str(aqui.parent / 'trapacas'), str(aqui.parent / 'dados'), str(aqui)]; import gerar, criar
AC = json.load(open(aqui.parent / 'trapacas/acervo.json')); C = {g['crc']: g for g in AC.values()}; REG = bytes(b ^ 255 for b in bytes([0x52,0xFF,0xEF,0xD6,0xBF,0x0F,0xF3,0x56,0x6F,0xAC,0xFB,0xB3,0xFF,0xBF,0xDF,0xB1,0xBA,0xBC,0xDF]))
A = [p for p in sorted(pathlib.Path(orig).rglob('*')) if p.suffix.lower() == '.pce' and p.name[0] != '.']; corta = lambda d: d[len(d) % 8192:]
T = {}
for p in A: d = p.read_bytes(); k = '%08X' % zlib.crc32(corta(d)); k in C and T.setdefault(k, p)
def rotina(g, m):
    r, u = b'\x48', None
    for i in m:
        for e, v in g['trapacas'][i][1]:
            if v != u: r += bytes((0xa9, v)); u = v
            r += b'\x8d' + struct.pack('<H', 0x2000 + e)
    return r + b'\x68\x4c' + struct.pack('<H', g['vetor'])
def espera(d, g=None, m=()):                                       # o que tem de estar na flash
    d = bytearray(corta(d)); i = d[:8210].find(REG)
    if m: r = rotina(g, m); o = g['espaco'][0]; d[o:o + len(r)] = r; d[0x1ff8:0x1ffa] = struct.pack('<H', 0xe000 + o)
    if i >= 0: d[i + 5] &= 0x80
    return bytes(d)
def flash(f, n): x = open(f, 'rb').read(); return x[0x180000:0x1c0000] + x[0x200000:0x200000 + n - 0x40000] if n == 384 << 10 else x[0x180000:0x180000 + n]
def cartao(n, jogos, trap=True, dad=None):
    A2 = [(os.path.basename(j)[:-4], open(j, 'rb').read()) for j in jogos]; e = {**os.environ}; open(n + '.y', 'wb').write(dad or criar.vazio()); e['DADOS'] = n + '.y'
    if trap: open(n + '.t', 'wb').write(trap if isinstance(trap, bytes) else gerar.monta(AC, A2)[0]); e['TRAPACAS'] = n + '.t'
    subprocess.run(['python3', str(aqui / 'cartao.py'), n + '.img', prog] + [str(j) for j in jogos], check=True, env=e); return n + '.img'
class Mao:
    def __init__(s): s.q, s.r = 170, ''
    def b(s, x, n=4, w=14): s.r += f'{s.q}:{x},{s.q + n}:0,'; s.q += n + w; return s
    def foto(s): s.r += f'{s.q}:foto,'; s.q += 2; return s.q - 2
    def tela(s): return s.b('01', w=60).b('01', w=60).b('40').b('01', w=60)       # entra em JOGOS, ficha, Trapacas
def roda(im, m, n, d, *op):
    s = subprocess.run([sim, fl, im, n, m.r + f'{m.q + d}:fim', 'jogo', *op], capture_output=True, text=True, env={**os.environ, 'SDGRAVA': '1', 'FLASH_SAIDA': n + '.f', 'DESPEJO': n + '.m'}).stdout; return s, 'perdidas=0' in s and 'cfg8=0' in s
def limpa(n): [p.unlink() for p in pathlib.Path('.').iterdir() if p.name.startswith((n + '.', n + '-'))]
def marca(m, g, r, tudo=False):                                    # aperta I em cada escolhida; devolve as que cabem
    t = len(g['trapacas']); q = min(100, (g['espaco'][1] - 5) // 5); alvo = sorted(range(t) if tudo else r.sample(range(t), r.randint(1, min(t, 6)))); ok, uso, p, l = [], 0, 0, 0
    for a in alvo:
        P, L = divmod(a, 9)
        while p < P: m.b('20', w=40); p += 1; l = min(l, min(9, t - 9 * p) - 1)
        while l < L: m.b('40'); l += 1
        while l > L: m.b('10'); l -= 1
        m.b('01'); n = len(g['trapacas'][a][1])
        if uso + n <= q: ok.append(a); uso += n
    return ok
def jogo(a):
    i, (k, p) = a; g = C[k]; d = p.read_bytes(); n = f'j{i}'; r = random.Random(i); im = cartao(n, [p]); m = Mao().tela(); ok = marca(m, g, r, i % 3 == 0); m.b('08'); s, o = roda(im, m, n, 700 + len(d) // 400); e = espera(d, g, ok); f = flash(n + '.f', len(e))
    dif = [j for j in range(len(e)) if e[j] != f[j]] if e != f else []; x = open(n + '.y', 'rb').read(); limpa(n); return p.name, 'cfg8=0' in s and 'cfg=03 map=43' in s and not dif or (ok, len(dif), dif[:4], s)
def par(): return T['CEC3D28A'], T['F207ECAE']                     # R-Type I e II (J)
def caso(nome):
    a, b = par(); ga, gb = C['CEC3D28A'], C['F207ECAE']; da, db = a.read_bytes(), b.read_bytes(); n = 'c' + nome; ea, eb = (lambda m=(): espera(da, ga, m)), (lambda m=(): espera(db, gb, m)); L = 256 << 10; F = lambda: flash(n + '.f', L); R = []
    if nome == 'lembra':                                           # desliga e liga: o RUN abre com as mesmas; outro jogo esquece
        im = cartao(n, [a, b]); m = Mao().tela(); m.b('40').b('01').b('08'); s, o = roda(im, m, n, 1500); R.append(o and F() == ea([1]))
        s, o = roda(im, Mao().b('08'), n, 1700); R.append(o and F() == ea([1]))
        s, o = roda(im, Mao().b('01', w=60).b('40', w=20).b('01', w=60).b('01'), n, 1500); R.append(o and F() == eb())
        s, o = roda(im, Mao().b('01', w=60).b('01', w=60).b('01'), n, 1500); R.append(o and F() == ea())
    if nome == 'desmarca':
        im = cartao(n, [a, b]); m = Mao().tela(); m.b('01').b('40').b('01').b('02', w=60).b('02', w=60).b('01', w=60).b('01'); s, o = roda(im, m, n, 1500); R.append(o and F() == ea([0, 1]))
        m = Mao().tela(); m.b('01').b('40').b('01').b('08'); s, o = roda(im, m, n, 1500); R.append(o and F() == ea())
    if nome == 'so olhar':                                         # olhar as do outro jogo sem marcar nao apaga as de antes
        im = cartao(n, [a, b]); m = Mao().tela(); m.b('01').b('02', w=60).b('02', w=60).b('40', w=20).b('01', w=60).b('40').b('01', w=60).b('02', w=60).b('02', w=60).b('10', w=20).b('01', w=60).b('01'); s, o = roda(im, m, n, 1500); R.append(o and F() == ea([0]))
    if nome == 'versao':                                           # mesmo nome, conteudo diferente: avisa e nao marca
        t = gerar.monta(AC, [(a.name[:-4], da)])[0]; os.makedirs('v', exist_ok=True); x = bytearray(da); x[len(da) % 8192 + 4000] ^= 1; open('v/' + a.name, 'wb').write(x); im = cartao(n, ['v/' + a.name], t); m = Mao().tela(); m.b('01', w=60).b('02', w=60).b('01', w=60).b('01'); s, o = roda(im, m, n, 1500); R.append(o and F() == espera(bytes(x)))
    if nome == 'trocado':                                          # marcou, e depois o arquivo do cartao mudou: abre sem
        im = cartao(n, [a]); s, o = roda(im, Mao().tela().b('01').b('02', w=60), n, 30); y = open(im, 'rb').read(200 << 20); i = y.index(corta(da)[4000:4100]) ; f = open(im, 'r+b'); f.seek(i); f.write(bytes([y[i] ^ 1])); f.close(); x = bytearray(da); x[len(da) % 8192 + 4000] ^= 1
        s, o = roda(im, Mao().b('01', w=60).b('01', w=60).b('01', w=200).b('01'), n, 1500); R.append(o and F() == espera(bytes(x)))
    if nome in ('sem', 'ruido', 'curto', 'vazio', 'zeros'):        # TRAPACAS.DAT ausente ou estragado
        t = gerar.monta(AC, [(a.name[:-4], da)])[0]; im = cartao(n, [a], dict(sem=False, ruido=t[:512] + random.Random(3).randbytes(len(t) - 512), curto=t[:700], vazio=b'x', zeros=t[:1024] + bytes(len(t) - 1024))[nome]); m = Mao().b('01', w=60).b('01', w=60); q = m.foto(); m.b('01'); s, o = roda(im, m, n, 1500); R.append(o and F() == ea())
    if nome == 'cabecalho':
        os.makedirs('h', exist_ok=True); open('h/' + a.name, 'wb').write(bytes(512) + corta(da)); im = cartao(n, ['h/' + a.name]); m = Mao().tela(); m.b('01').b('08'); s, o = roda(im, m, n, 1500); R.append(o and F() == ea([0]))
    if nome == 'favorito':                                         # as marcas nao mexem em tema nem favoritos, e valem pela lista de favoritos
        im = cartao(n, [a, b]); m = Mao(); m.b('01', w=60).b('01', 45, 60).b('04', w=30).b('10').b('10').b('10').b('10').b('10').b('01', w=30).b('02', w=60).b('02', 45, 200).b('01', w=60).b('40').b('01', w=60).b('40').b('40').b('01').b('08'); s, o = roda(im, m, n, 2000)
        import favoritos_leitura as fv; R.append(o and F() == ea([2])); R.append(fv.tema_fav(im) == (1, [a.name[:-4]]))
    limpa(n); return nome, all(R) or (R, s)
if __name__ == '__main__':
    N = ['lembra', 'desmarca', 'so olhar', 'versao', 'trocado', 'sem', 'ruido', 'curto', 'vazio', 'zeros', 'cabecalho', 'favorito']; k, q = map(int, os.environ.get('PARTE', '0/1').split('/'))
    with cf.ThreadPoolExecutor(int(os.environ.get('FIOS', 14))) as ex:
        a = ex.map(caso, N) if k == 0 else []; J = list(ex.map(jogo, [x for x in enumerate(sorted(T.items())) if x[0] % q == k]))
        for n, r in a: print(n, 'OK' if r is True else f'FALHA {r}')
        print('jogos:', len(J), '| certos:', sum(r is True for _, r in J)); [print('  ', n, str(r)[:400]) for n, r in J if r is not True]
