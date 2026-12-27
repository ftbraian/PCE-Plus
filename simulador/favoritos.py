"""Provas de favoritos, recentes e ajustes. Uso: favoritos.py <sim> <flash.bin> <programa.pce> <pasta de trabalho>
Compara o DADOS.DAT com um modelo, com botoes ao acaso, e confere que nada fora dele e gravado."""
import sys, os, re, struct, random, subprocess, pathlib, shutil, concurrent.futures as cf
sim, fl, prog, W = [os.path.abspath(x) for x in sys.argv[1:5]]; aqui = pathlib.Path(__file__).resolve().parent; os.makedirs(W, exist_ok=True); os.chdir(W)
sys.path.insert(0, str(aqui.parent / 'dados')); sys.dont_write_bytecode = True; import criar
N = [f'Jogo {i:02} {"abcdefghij"[i % 10] * (i % 37)} fim.pce' for i in range(24)] + ['Nome muito comprido que passa de cinquenta e cinco letras com folga (J).pce']; N.sort(key=lambda n: n[:-4][:55].upper()); vis = [n[:-4][:55] for n in N]
def cartao(nome, itens=None, dados=True, **e):
    open(nome + '.i', 'w').write('\n'.join('A ' + n for n in (itens or N))); x = {**os.environ, 'ITENS': nome + '.i', **e}
    if dados: open(nome + '.dad', 'wb').write(dados if isinstance(dados, bytes) else criar.vazio()); x['DADOS'] = nome + '.dad'
    subprocess.run(['python3', str(aqui / 'cartao.py'), nome + '.img', prog], check=True, env=x); return nome + '.img'
def onde(im, curto):                                               # entrada na pasta PCEPLUS ou JOGOS -> (posicao da entrada, setores do arquivo)
    f = open(im, 'rb'); f.seek(2048 * 512); b = f.read(512); spc = b[13]; res, = struct.unpack('<H', b[14:16]); fsz, = struct.unpack('<I', b[36:40]); F = 2048 + res; D = F + b[16] * fsz
    def cad(c):
        r = []
        while 2 <= c < 0x0ffffff8: r += [D + (c - 2) * spc + i for i in range(spc)]; f.seek(F * 512 + c * 4); c = struct.unpack('<I', f.read(4))[0] & 0x0fffffff
        return r
    def acha(ss, n):
        for s in ss:
            f.seek(s * 512); d = f.read(512)
            for i in range(0, 512, 32):
                if d[i:i + 11] == n and d[i + 11] != 15: return s * 512 + i, cad(d[i + 26] | d[i + 27] << 8 | d[i + 20] << 16)
    for pasta in (b'PCEPLUS    ', b'JOGOS      '):
        p = acha(cad(2), pasta); r = p and acha(p[1], curto)
        if r: return r
def dados(im): f = open(im, 'rb'); return b''.join((f.seek(s * 512), f.read(512))[1] for s in onde(im, b'DADOS   DAT')[1][:128])
def fav(im): return criar.le(dados(im))
def fichas(d, a, b): return [x[i * 124:i * 124 + 124] for k in range(a, b) if k in d for x in [d[k][1]] for i in range(4) if x[i * 124]]
nome = lambda x: x[:55].split(b'\0')[0].decode()
def resumo(im):
    d = fav(im); r = sorted(fichas(d, 32, 36), key=lambda x: -struct.unpack('<H', x[86:88])[0]); return sorted(map(nome, fichas(d, 0, 32))), [nome(x) for x in r], d[36][1][0]
def roda(im, rot, n, *op, lista=False):
    e = {**os.environ, 'SDGRAVA': '1', 'SDLISTA': n + '.l', 'FLASH_SAIDA': n + '.f', 'DESPEJO': n + '.m'}; s = subprocess.run([sim, fl, im, n, rot, 'jogo', *op], capture_output=True, text=True, env=e).stdout
    g = set(map(int, open(n + '.l').read().split())); ok = 'perdidas=0' in s and 'cfg8=0' in s
    if g:
        w = onde(im, b'DADOS   DAT')[1][1:75]; ok = ok and g <= set(w)
    return s, ok, len(g)
def foto(n, q): d = open(f'{n}-{q}.ppm', 'rb').read(); os.remove(f'{n}-{q}.ppm'); return d
class Mao:
    def __init__(s): s.q, s.r = 160, ''
    def b(s, x, n=4, w=22): s.r += f'{s.q}:{x},{s.q + n}:0,'; s.q += n + w
    def foto(s): s.r += f'{s.q}:foto,'; s.q += 2; return s.q - 2
    def fim(s, d=0): s.q += d; return s.r + f'{s.q}:fim'
def vai(m, de, para):                                              # da linha global "de" para "para", na lista JOGOS
    p, l = divmod(de, 10); P, L = divmod(para, 10); 
    for _ in range(abs(P - p)): m.b('20' if P > p else '80', w=30)
    l = l if P == p else 0
    for _ in range(abs(L - l)): m.b('40' if L > l else '10', w=14)
def acaso(sem):                                                    # 3 partidas seguidas: marca, tira, troca o tema, abre jogos (inclusive pelo RUN e pela lista de recentes)
    r = random.Random(sem); n = f'a{sem}'; im = cartao(n, SPC=str(r.choice([16, 32, 64]))); F, R, T = set(), [], 0; ruim = []
    for v in range(4):
        m = Mao(); m.b('01', w=60); at = 0
        for _ in range(r.randint(3, 9)):
            k = r.random()
            if k < .75: a = r.randrange(len(N)); vai(m, at, a); at = a; m.b('01', 45, 60); F ^= {vis[a]}
            elif k < .9:
                m.b('04'); [m.b('40') for _ in range(4)]; t = r.randint(1, 2); [m.b('01') for _ in range(t)]; T = (T + t) % 3; m.b('02', w=60)
            else: m.b('02', 45, 200); m.b('02', w=60)              # so olha os favoritos e volta
        if not F or r.random() < .3: k = None
        k = r.choice(['abre', 'run', 'rec', 'fav', 'nada'])
        if k == 'abre': a = r.randrange(len(N)); vai(m, at, a); m.b('01', w=60); m.b('01'); R = [vis[a]] + [x for x in R if x != vis[a]]
        elif k == 'run' and R: m.b('08')
        elif k == 'rec' and R: m.b('08', 45, 150); a = r.randrange(min(len(R), 10)); [m.b('40') for _ in range(a)]; m.b('01', w=60); m.b('01'); R.insert(0, R.pop(a))
        elif k == 'fav' and F: m.b('02', 45, 250); o = sorted(F, key=str.upper); a = r.randrange(min(len(o), 10)); [m.b('40') for _ in range(a)]; m.b('01', w=60); m.b('01'); R = [o[a]] + [x for x in R if x != o[a]]
        R = R[:16]; s, ok, _ = roda(im, m.fim(400), n); g = resumo(im)
        if not ok or g != (sorted(F), R, T): ruim.append((v, k, s if not ok else '', g, (sorted(F), R, T))); break
    limpa(n); return n, not ruim or ruim
def limpa(n): [p.unlink() for p in pathlib.Path('.').glob(n + '*') if re.fullmatch(re.escape(n) + r'([.-].*)?', p.name)]
def corte(c):                                                      # energia cai na k-esima gravacao: so aquela mudanca se perde
    k, = c; n = f'c{k}'; im = cartao(n); m = Mao(); m.b('01', w=60)
    for i in range(6): m.b('01', 45, 60); m.b('40')
    s, ok, _ = roda(im, m.fim(), n, f'sdcorte={k}'); g = resumo(im)[0]; ok = ok and 'fim=5' in s and g in (vis[:k - 1], vis[:k])
    m = Mao(); m.b('01', w=60); vai(m, 0, 12); m.b('01', 45, 60); s, o2, _ = roda(im, m.fim(), n); h = resumo(im)[0]; limpa(n); return n, ok and o2 and h == g + [vis[12]] or (g, h, s)   # ligando de novo, da para marcar
def cartaoruim(op):                                                # cartao que recusa, mente ou so grava devagar
    n = 'r' + op; im = cartao(n); a = resumo(im); m = Mao(); m.b('01', w=60); m.b('01', 45, 120); q = m.foto(); m.b('02' if op != 'sdlento' else '10', w=60); m.b('01', w=60); m.b('01'); s, ok, _ = roda(im, m.fim(400), n, op); g = resumo(im); foto(n, q); ab = 'apagou' in s; limpa(n)
    return op, ok and ab and (g == a if op != 'sdlento' else g == ([vis[0]], [vis[0]], 0)) or (g, s)
def estrago(c):                                                    # arquivo ausente, cortado, sem marca, com partes ruins: nunca grava fora, o menu continua abrindo jogos
    t, d, esp = c; n = 'e' + t; im = cartao(n, dados=d); m = Mao(); m.b('01', w=60); m.b('01', 45, 90); m.b('02' if t != 'umacopia' else '10', w=60); m.b('01', w=60); m.b('01'); s, ok, g = roda(im, m.fim(400), n); ab = 'apagou' in s; limpa(n); return t, ok and ab and (g > 0) == esp or (g, s)
def mudou(modo):                                                   # o jogo favorito mudou de lugar no cartao, ou sumiu
    n = 'm' + modo; im = cartao(n); m = Mao(); m.b('01', w=60); vai(m, 0, 3); m.b('01', 45, 60); vai(m, 3, 5); m.b('01', 45, 60); roda(im, m.fim(), n); i = N.index(N[3]); pos, _ = onde(im, b'ITEM%04dPCE' % i); f = open(im, 'r+b')
    if modo == 'lugar': f.seek(pos + 26); f.write(struct.pack('<H', 1500))
    if modo in ('sumiu', 'pasta'): f.seek(pos); lin = bytearray(f.read(32)); f.seek(pos); f.write(b'\xe5')
    if modo == 'pasta':                                            # para a pasta PCE PD, com nome longo
        import runpy; nm = N[3]; u = [ord(c) for c in nm] + [0]; u += [0xffff] * (-len(u) % 13); k = len(u) // 13; soma = 0
        for ch in lin[:11]: soma = ((soma >> 1) | (soma & 1) << 7) + ch & 255
        e = b''
        for j in range(k, 0, -1): z = struct.pack('<13H', *u[(j - 1) * 13:j * 13]); e += bytes([j | (0x40 if j == k else 0)]) + z[:10] + b'\x0f\0' + bytes([soma]) + z[10:22] + b'\0\0' + z[22:]
        f.seek(2048 * 512); b = f.read(512); D = 2048 + 32 + 2 * struct.unpack('<I', b[36:40])[0]; f.seek(D * 512); rz = f.read(4096); i = rz.index(b'PCEPD~1    '); cl = rz[i + 26] | rz[i + 27] << 8; f.seek((D + (cl - 2) * b[13]) * 512 + 64); f.write(e + lin)
    f.close(); m = Mao(); m.b('02', 45, 200); m.b('01', w=60); m.b('01', w=500); q = m.foto(); m.b('02', w=300); q2 = m.foto(); s, ok, _ = roda(im, m.fim(100), n); foto(n, q); foto(n, q2); d = fav(im); F = {nome(x): x for x in fichas(d, 0, 32)}; R = [nome(x) for x in fichas(d, 32, 36)]; x = F[vis[3]]
    ab = 'apagou' in s; cl = struct.unpack('<I', x[56:60])[0]; pasta = nome(x[68:86] + b'\0'); limpa(n)
    if modo == 'lugar': c = ab and cl == 1500 and R == [vis[3]]
    if modo == 'sumiu': c = not ab and R == [] and len(F) == 2
    if modo == 'pasta': c = ab and pasta.strip() == 'PCE PD' and R == [vis[3]]
    return modo, ok and c or (ab, cl, pasta, R, s)
def cheio(_):                                                      # 128 favoritos: o 129o avisa; tira um e cabe
    it = [f'J {i:03}.pce' for i in range(130)]; d = bytearray(criar.vazio()); fx = [(b'J %03d' % i).ljust(56, b'\0') + struct.pack('<III', 1000 + i, 8192, 0) + b'JOGOS'.ljust(18) for i in range(128)]
    for k in range(32): d[512 * (1 + 2 * k):512 * (2 + 2 * k)] = criar.parte(k, 0, 1, b''.join(x.ljust(124, b'\0') for x in fx[k * 4:k * 4 + 4]))
    n = 'ch'; im = cartao(n, it, bytes(d)); m = Mao(); m.b('01', w=60); [m.b('20', w=30) for _ in range(12)]; vai(m, 0, 9); m.b('01', 45, 60); m.b('02', w=60); s, ok, g = roda(im, m.fim(), n); a = resumo(im)[0]
    m = Mao(); m.b('01', w=60); m.b('01', 45, 60); [m.b('20', w=30) for _ in range(12)]; vai(m, 0, 9); m.b('01', 45, 60); m.b('02', 45, 400); s2, o2, _ = roda(im, m.fim(), n); b = resumo(im)[0]; t = open(n + '.m', 'rb').read()[0x90]; limpa(n)
    return 'cheio', ok and g == 0 and len(a) == 128 and o2 and len(b) == 128 and 'J 129' in b and 'J 000' not in b and t == 128 or (g, len(a), len(b), t, s2)
def volta(_):                                                      # favoritos e recentes devolvem ao mesmo lugar da lista
    n = 'vo'; im = cartao(n); m = Mao(); m.b('01', w=60); m.b('01', 45, 60); vai(m, 0, 14); m.q += 90; a = m.foto(); m.b('02', 45, 200); m.b('02', w=150); b = m.foto(); m.b('08', 45, 120); m.b('01', w=150); c = m.foto(); m.b('04'); m.b('04', w=150); e = m.foto(); s, ok, _ = roda(im, m.fim(), n); f = [foto(n, q) for q in (a, b, c, e)]; limpa(n); return 'volta', ok and len(set(f)) == 1 or s
if __name__ == '__main__':
    V = criar.vazio(); z = bytearray(V); z[600] ^= 1; z[1100] ^= 1; y = bytearray(V); y[600] ^= 1; E = [('sem', None, False), ('curto', V[:30000], False), ('marca', b'X' + V[1:], False), ('ruido', V[:512] + random.Random(2).randbytes(65024), False), ('umacopia', bytes(y), True), ('duascopias', bytes(z), True), ('zeros', bytes(65536), False)]
    with cf.ThreadPoolExecutor(16) as ex:
        o = [ex.map(f, x) for f, x in ((acaso, range(int(os.environ.get('VEZES', 60)))), (corte, [(k,) for k in range(1, 7)]), (cartaoruim, ('sdnega', 'sdmudo', 'sdlento')), (estrago, E), (mudou, ('lugar', 'pasta', 'sumiu')), (cheio, (0,)), (volta, (0,)))]
        for g in o:
            x = list(g); print(len(x), 'OK' if all(k is True for _, k in x) else 'FALHA', x[0][0]); [print('  ', n, str(k)[:900]) for n, k in x if k is not True]
