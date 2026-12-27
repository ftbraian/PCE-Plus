"""Desenha a previa do menu respeitando o console: 256x224, 8 niveis por cor, letras em blocos de 8x8.
Uso: previa.py <font8x8_basic.h> <pasta de saida>"""
import sys, re, zlib, struct, math
txt = open(sys.argv[1], encoding='latin1').read(); txt = txt[txt.index('font8x8_basic[128][8]'):]
F = [[int(v, 16) for v in re.findall(r'0x([0-9A-Fa-f]{2})', l)] for l in re.findall(r'\{([^{}]*)\}', txt)][:128]
ACC = {'á': ('a', 1), 'é': ('e', 1), 'í': ('i', 1), 'ó': ('o', 1), 'ú': ('u', 1), 'ã': ('a', 2), 'õ': ('o', 2), 'ç': ('c', 3), 'ê': ('e', 4), 'â': ('a', 4), 'ô': ('o', 4)}
F[1] = [0, 0, 0, 0, 0, 0x55, 0, 0]                                 # reticencias
W, H = 256, 224
def c(s): return tuple(round(int(x) * 255 / 7) for x in s)       # '750' = R7 G5 B0
class Tela:
    def __init__(s, bg): s.p = [[bg] * W for _ in range(H)]
    def px(s, x, y, k):
        if 0 <= x < W and 0 <= y < H: s.p[y][x] = k
    def ret(s, x, y, w, h, k, r=0):
        for j in range(h):
            d = max(0, r - min(j, h - 1 - j))
            for i in range(d, w - d): s.px(x + i, y + j, k)
    def t(s, x, y, m, k, alt=1, somb=None):
        if somb: s.t(x + 1, y + 1, m, somb, alt)
        for ch in m:
            b, a = ACC.get(ch, (ch, 0)); g = list(F[ord(b)])
            if a in (1, 2, 4): g[1] = {1: 0x18, 2: 0x6E, 4: 0x1C}[a]; g[0] = {1: 0x30, 2: 0x3B, 4: 0x08}[a]; g = g if b != 'i' else g
            if a == 2: g = [0x16, 0x0D, 0, 0x1E] + ([0x3C, 0x33, 0x6E] if b == 'a' else [0x33, 0x33, 0x1E]) + [0]
            if a == 3: g[7] = 0x18
            for j, l in enumerate(g):
                for i in range(8):
                    if l >> i & 1:
                        for q in range(alt): s.px(x + i, y + j * alt + q, k)
            x += 8
        return x
T = {  # fundo, risca, texto, fraco, barra, texto da barra, ponta, destaque, texto do destaque, painel, faixas, contorno do cartucho
 'PCE Plus': dict(bg='777', ri='666', tx='000', fr='333', ba='000', bt='777', po='611', de='611', dt='777', pn='666', fx='222', ln='000', pi='611', ct='222', so='555'),
 'Noite':    dict(bg='000', ri='111', tx='777', fr='444', ba='777', bt='000', po='611', de='611', dt='777', pn='111', fx='333', ln='777', pi='611', ct='555', so='222'),
 'Turbo':    dict(bg='111', ri='222', tx='777', fr='555', ba='730', bt='000', po='777', de='730', dt='000', pn='222', fx='730', ln='730', pi='000', ct='000', so='000')}
def grande(m):                                                    # letras 16x16 lisas (scale2x) e inclinadas
    o = set()
    for n, ch in enumerate(m):
        g = lambda x, y: 0 <= x < 8 and 0 <= y < 8 and F[ord(ch)][y] >> x & 1
        for y in range(8):
            for x in range(8):
                p, a, b, e, d = g(x, y), g(x, y - 1), g(x + 1, y), g(x - 1, y), g(x, y + 1)
                q = [p] * 4
                if e == a and e != d and a != b: q[0] = a
                if a == b and a != e and b != d: q[1] = b
                if d == e and d != b and e != a: q[2] = e
                if b == d and b != a and d != e: q[3] = d
                for z, v in enumerate(q):
                    if v: Y = y * 2 + z // 2; o.add((n * 15 + x * 2 + z % 2 + (14 - Y) // 4, Y))
    return o
def logo(s, x, y, k, fundo):
    for a, b in grande('PCE'): s.px(x + a, y + b, c(k['tx'])); s.px(x + a + 1, y + b, c(k['tx']))
    x += 51
    for j in range(20):
        for i in range(66): s.px(x + i + (17 - j) // 4, y - 3 + j, c(k['de']))
    for a, b in grande('PLUS'): s.px(x + 3 + a, y + b, c(k['dt'])); s.px(x + 4 + a, y + b, c(k['dt']))
def capa(s, x, y, n):
    for j in range(n):                                            # desenho nosso, so para marcar o lugar da capa
        for i in range(n):
            f = j / n; k = '125' if f < .2 else '326' if f < .32 else '625' if f < .44 else '743' if f < .55 else None
            if k and (i - n * .5) ** 2 + (j - n * .42) ** 2 < (n * .2) ** 2 and not (j > n * .4 and j % 4 == 0): k = '760'
            if not k:
                d = (f - .55) / .45; l = n * (.05 + .42 * d); u = abs(i - n / 2)
                k = '333' if u < l else ('777' if int(3 / (d + .12)) % 2 else '700') if u < l * 1.18 + 1 else '140' if int(4 / (d + .1)) % 2 else '030'
                if u < 1 + d * 2 and int(5 / (d + .1)) % 2: k = '777'
            s.px(x + i, y + j, c(k))
def pasta(s, x, y, k, z=1):
    for j, l in enumerate(('11110000', '11111111', '11111111', '11111111', '11111111', '11111111')):
        for i, b in enumerate(l):
            if b == '1': s.ret(x + i * z, y + j * z, z, z, k)
def cartucho(s, k, x, y, dentro):                                  # corpo 88x132; a capa (80x80) fica alinhada em blocos de 8
    s.ret(x + 3, y + 3, 88, 132, c(k['so']), 3); s.ret(x, y, 88, 132, c(k['ct']), 3); s.ret(x + 1, y + 1, 86, 130, c('777'), 3)
    s.ret(x + 3, y + 3, 82, 34, c('000'), 2)
    for i in range(19): s.ret(x + 6 + i * 4, y + 4, 3, 8, c('640')); s.ret(x + 6 + i * 4, y + 4, 3, 2, c('751'))
    if dentro == 'pasta': s.ret(x + 4, y + 40, 80, 80, c('666')); pasta(s, x + 20, y + 62, c(k['de']), 6)
    elif dentro: capa(s, x + 4, y + 40, 80)
    for j in range(4): s.ret(x + 44 - 4 - j * 3, y + 122 + j, 8 + j * 6, 1, c('555'))
    s.ret(x + 31, y + 126, 26, 1, c('555')); s.ret(x + 31, y + 128, 26, 1, c('666'))
def risca(s, k, x0, y0, x1, y1):                                 # riscas diagonais: um unico bloco 8x8 repetido
    for y in range(y0, y1):
        for x in range(x0, x1):
            if (x + y) % 4 == 0: s.px(x, y, c(k['ri']))
def fundo(k):                                                     # sem desenho atras das letras: o console so tem uma camada de fundo
    s = Tela(c(k['bg'])); risca(s, k, 152, 28, W, 170)
    for y in range(84, 170, 4): s.ret(152, y, W - 152, 2, c(k['fx']))
    return s
def topo(s, k, dir_):
    s.ret(0, 0, W, 28, c(k['bg']))
    for y in range(26):
        for x in range(138 + (26 - y) // 2, W):
            if (x + y) % 4 == 0: s.px(x, y, c(k['ri']))
        if y % 4 < 2: s.ret(164 + (26 - y) // 2, y, W, 1, c(k['fx']))
    logo(s, 8, 6, k, None)
    if dir_: s.ret(W - 14 - 8 * len(dir_), 7, 8 * len(dir_) + 8, 13, c(k['bg']), 2); s.t(W - 10 - 8 * len(dir_), 10, dir_, c(k['tx']))
    s.ret(0, 26, W, 2, c(k['ln']))
def rodape(s, k, itens):
    x = 8
    for b, m in itens:
        w = 8 * len(b) + 5; v = b in ('I', 'II')
        s.ret(x, 207, w, 11, c(k['de'] if v else k['tx']), 3 if v else 2); s.t(x + 3, 209, b, c(k['dt'] if v else k['bg'])); x = s.t(x + w + 3, 209, m, c(k['tx'])) + 7
def painel(s, k, nome, ficha):
    s.ret(0, 170, W, 34, c(k['pn'])); s.ret(0, 170, W, 1, c(k['fr']))
    for i in range(2): s.t(8, 173 + i * 10, nome[i * 30:i * 30 + 30].strip(), c(k['tx']))
    s.t(8, 194, ficha, c(k['fr']))
def lista(tema, itens, sel, titulo, pag, completo, ficha, dentro):
    k = T[tema]; s = fundo(k); topo(s, k, pag); s.t(8, 33, titulo, c(k['fr']))
    for i, m in enumerate(itens):
        y = 47 + i * 12; d = m.startswith('/'); m = m.lstrip('/'); on = i == sel
        if on: s.ret(4, y - 2, 146, 12, c(k['ba']), 2); s.ret(4, y - 2, 3, 12, c(k['po']))
        x = 9
        if d: pasta(s, 9, y + 1, c(k['pi'] if on else k['de'])); x = 20
        n = (152 - x) // 8; s.t(x, y, m if len(m) <= n else m[:n - 1] + chr(1), c(k['bt'] if on else k['tx']))
    cartucho(s, k, 156, 32, dentro); painel(s, k, completo, ficha); return s, k
J = ['Magical Chase (J)', 'Mahjong Gakuen (J)', 'Metal Stoker (J)', 'Mizubaku Daibouken (J)', 'Moto Roader (J)', 'Moto Roader II (J)', 'Mr. Heli no Daibouken (J)', 'Naxat Open (J)', 'Neutopia (J)', 'Neutopia II (J)']
def jogos(t, sel=4):
    s, k = lista(t, J, sel, 'PCE JAPAN(K-S)', '3/20', J[sel], '1989  Corrida  1-5 jogadores', 'capa')
    rodape(s, k, (('I', 'abre'), ('II', 'volta'), ('SEL', 'opções'))); return s
def pastas(t):
    s, k = lista(t, ['/PC-E Hack Rom', '/PCE JAPAN(A-K)', '/PCE JAPAN(K-S)', '/PCE JAPAN(S-Z)', '/PCE PD', '/PCE USA(A-Z)', '/Strip Fighter II', '240pSuite'], 2, 'Início', '1/1', 'PCE JAPAN(K-S)', 'Pasta', 'pasta')
    rodape(s, k, (('I', 'abre'), ('RUN', 'último jogo'))); return s
def abrindo(t):
    k = T[t]; s = fundo(k); topo(s, k, ''); cartucho(s, k, 156, 32, 'capa')
    s.t(8, 60, 'Preparando', c(k['tx'])); s.t(8, 72, 'o jogo...', c(k['tx'])); [s.ret(10 + a, 94 + b, 2, 1, c(k['tx'])) for a, b in grande('62%')]
    s.ret(8, 118, 128, 14, c(k['tx']), 2); s.ret(10, 120, 124, 10, c(k['bg']), 1); s.ret(11, 121, 76, 8, c(k['de']))
    painel(s, k, 'Moto Roader (J)', '1989  Corrida  1-5 jogadores'); s.t(40, 209, 'Não desligue o console', c(k['tx'])); return s
def salva(nome, linhas, z=2, g=16):
    n = max(map(len, linhas)); w = n * W * z + (n + 1) * g; o = []
    vazio = b'\0' + bytes((60, 60, 64)) * w
    for l in linhas:
        o += [vazio] * g
        for y in range(H):
            r = bytearray(b'\0')
            for i in range(n):
                r += bytes((60, 60, 64)) * g
                r += b''.join(bytes(q) * z for q in l[i].p[y]) if i < len(l) else bytes((60, 60, 64)) * (W * z)
            r += bytes((60, 60, 64)) * g; o += [bytes(r)] * z
    o += [vazio] * g; d = b''.join(o)
    ch = lambda t, b: struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b))
    open(f'{sys.argv[2]}/{nome}.png', 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, len(o), 8, 2, 0, 0, 0)) + ch(b'IDAT', zlib.compress(d, 9)) + ch(b'IEND', b''))
if __name__ == '__main__':
    for i, t in enumerate(T, 1): salva(f'tema-{i}', [[pastas(t), jogos(t), abrindo(t)]])
    salva('temas', [[jogos(t) for t in T]])
