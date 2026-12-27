"""Gera os graficos do menu a partir do desenho aprovado (previa/previa.py).
Cada ponto recebe um PAPEL (fundo, texto, destaque...); os tres temas so trocam as cores dos papeis.
Uso como modulo: gera(fonte.h, pasta de saida)"""
import sys, struct, pathlib
def gera(fonte, sai):
    raiz = pathlib.Path(__file__).resolve().parent.parent
    velho, sys.argv = sys.argv, ['previa', fonte, str(sai)]; sys.path.insert(0, str(raiz / 'previa')); sys.dont_write_bytecode = True
    import previa as P
    sys.argv = velho; sai = pathlib.Path(sai)
    P.H = 240; P.c = lambda s: s                                  # guarda o papel em vez da cor
    papeis = list(next(iter(P.T.values()))); k = {p: '@' + p for p in papeis}
    # ---- letras: 96 ASCII + extras (codigo 128 em diante)
    EXTRA = 'áéíóúãõçê'
    def glifo(ch):
        s = P.Tela(None); s.t(0, 0, ch, 1); return bytes(sum((s.p[y][x] or 0) << (7 - x) for x in range(8)) for y in range(8))
    letras = b''.join(glifo(chr(i)) for i in range(32, 128)) + b''.join(map(glifo, EXTRA)) + glifo('\1') + bytes.fromhex('00e0fcfcfcfcfc00') + bytes.fromhex('000c1c3c1c0c0000') + bytes.fromhex('0030383c38300000') + bytes.fromhex('0010107c38386c00') + glifo('â') + glifo('ô')
    cod = {c: 128 + i for i, c in enumerate(EXTRA)}; cod.update({'…': 137, '\2': 138, '‹': 139, '›': 140, '\3': 141, 'â': 142, 'ô': 143})   # \2 = pasta, \3 = favorito
    (sai / 'letras.bin').write_bytes(letras)
    # ---- cena fixa 256x240
    s = P.Tela('@bg')
    for y in range(32):
        for x in range(134 + (34 - y) // 2, 256):
            if (x + y) % 4 == 0: s.px(x, y, '@ri')
        if y % 4 < 2: s.ret(160 + (34 - y) // 2, y, 256, 1, '@fx')
    P.logo(s, 8, 12, k, None); s.ret(188, 13, 62, 14, '@bg', 2)
    s.ret(0, 32, 256, 2, '@ln'); P.risca(s, k, 152, 34, 256, 176)
    for y in range(92, 176, 4): s.ret(152, y, 104, 2, '@fx')
    P.cartucho(s, k, 156, 40, None)
    s.ret(0, 176, 256, 1, '@fr'); s.ret(0, 177, 256, 39, '@pn')
    ROD = dict(rodl=((8, 'I', 'abre', 'open'), (64, 'SEL', 'menu', 'menu'), (152, 'II', 'volta', 'back')), rodb=((8, 'I', 'letra', 'type'), (72, 'II', 'apaga', 'erase'), (144, 'RUN', 'lista', 'list')), rodo=((8, 'I', 'escolhe', 'select'), (152, 'II', 'volta', 'back')), rods=((8, 'I', 'próxima', 'next'), (152, 'II', 'volta', 'back')), rodt=((8, 'I', 'marca', 'mark'), (80, 'II', 'volta', 'back'), (160, 'RUN', 'joga', 'play')), rodf=((8, 'I', 'escolhe', 'select'), (88, 'II', 'volta', 'back'), (160, 'RUN', 'joga', 'play')))   # lista, busca, menu, Sobre, trapacas, ficha
    def rodape(r, l):
        t = P.Tela('@bg')
        for x, b, *m in r:
            w = 8 * len(b) + 5; v = b[0] == 'I'
            t.ret(x, 217, w, 11, '@de' if v else '@tx', 3 if v else 2); t.t(x + 3, 219, b, '@dt' if v else '@bg'); t.t(x + w + 3, 219, m[l], '@tx')
        return t
    # miolo do cartucho: pasta e jogo sem capa
    pasta = P.Tela('777'); pasta.ret(0, 0, 80, 80, '666'); P.pasta(pasta, 16, 22, '@de', 6)
    jogo = P.Tela('777'); j = jogo
    j.ret(8, 22, 64, 34, '555', 4); j.ret(9, 23, 62, 32, '666', 4); j.ret(13, 29, 54, 20, '333', 2)       # controle, desenho nosso
    j.ret(17, 37, 14, 4, '000'); j.ret(22, 32, 4, 14, '000')
    j.ret(35, 42, 6, 3, '555', 1); j.ret(43, 42, 6, 3, '555', 1)
    for x in (51, 59): j.ret(x, 35, 7, 7, '@de', 2)
    # barra de andamento: ponta esquerda, 0..8 pontos cheios, ponta direita (8x16 cada)
    barra = P.Tela('@bg'); b = barra
    def seg(x, ch, esq=0, dire=0):
        b.ret(x + (6 if esq else 0), 1, 8 - (6 if esq else 0) - (6 if dire else 0), 2, '@tx'); b.ret(x + (6 if esq else 0), 13, 8 - (6 if esq else 0) - (6 if dire else 0), 2, '@tx')
        if esq: b.ret(x + 5, 2, 2, 12, '@tx')
        if dire: b.ret(x + 1, 2, 2, 12, '@tx')
        if ch: b.ret(x, 4, ch, 8, '@de')
    seg(0, 0, 1)
    for n in range(9): seg(8 + n * 8, n)
    seg(80, 0, 0, 1)
    # ---- blocos: duas paletas fixas
    S = [['@ri', '@tx', '@de', '@dt', '@fx', '@ln', '@pn', '@fr'], ['777', '000', '640', '751', '555', '666', '333', '@ri', '@fx', '@ct', '@so', '@de', '@ln']]
    blocos = {}; dados = []
    BASE = 0x40                                                    # primeiro bloco livre depois do mapa ($400)
    NROD = 56; NB1 = 0x100 - BASE - NROD                           # os NROD blocos antes do $100 sao dos rodapes, trocados com o idioma
    def bloco(t, x, y):
        q = [[t.p[y + a][x + i] for i in range(8)] for a in range(8)]; u = {v for l in q for v in l} - {'@bg'}
        n = next((i for i, r in enumerate(S) if u <= set(r)), None); assert n is not None, (x, y, u)
        r = {'@bg': 0, **{v: i + 1 for i, v in enumerate(S[n])}}; d = bytearray(32)
        for a in range(8):
            for i in range(8):
                v = r[q[a][i]]
                for pl in range(4): d[(a * 2 + pl % 2) + (16 if pl > 1 else 0)] |= (v >> pl & 1) << (7 - i)
        d = bytes(d)
        if d not in blocos: i = len(dados); blocos[d] = BASE + i if i < NB1 else 0x3A0 + i - NB1; dados.append(d)   # os que sobram vao para o bloco $3A0
        return blocos[d] | n << 12
    vazio = P.Tela('@bg'); assert bloco(vazio, 0, 0) == BASE       # bloco vazio e o primeiro
    mapa = [bloco(s, x * 8, y * 8) for y in range(30) for x in range(32)] + [BASE] * 64
    miolo = [bloco(t, x * 8, y * 8) for t in (jogo, pasta) for y in range(10) for x in range(10)]
    bar = [bloco(barra, x * 8, y * 8) for y in range(2) for x in range(11)]
    fixos, dfix = dict(blocos), list(dados); vz = blocos[dados[0]]; w = lambda l: struct.pack(f'<{len(l)}H', *l); usados = []
    for l, nome in enumerate(('', 'e')):                           # mesmos lugares na VRAM para os dois idiomas
        blocos.clear(); blocos[dfix[0]] = BASE; dados[:] = [dfix[0]]; o = b''
        for k_, r in ROD.items():
            t = rodape(r, l); o += w([(b & 0xf000) | (BASE if b & 0xfff == BASE else (b & 0xfff) - 1 - BASE + 0x100 - NROD) for b in (bloco(t, x * 8, y * 8) for y in (27, 28) for x in range(32))])
        assert len(dados) - 1 <= NROD, len(dados); usados.append(len(dados) - 1); (sai / f'rodapes{nome}.bin').write_bytes(o); (sai / f'rodd{nome}.bin').write_bytes(b''.join(dados[1:]).ljust(NROD * 32, b'\0'))
    blocos.clear(); blocos.update(fixos); dados[:] = dfix
    (sai / 'mapa.bin').write_bytes(w(mapa)); (sai / 'miolo.bin').write_bytes(w(miolo)); (sai / 'barra.bin').write_bytes(w(bar)); (sai / 'blocos.bin').write_bytes(b''.join(dados))
    # ---- tabela embaralhada para resumir nomes de jogos (sempre a mesma)
    t, x = list(range(256)), 1
    for i in range(255, 0, -1): x = (x * 1103515245 + 12345) & 0x7fffffff; j = (x >> 16) % (i + 1); t[i], t[j] = t[j], t[i]
    (sai / 'perm.bin').write_bytes(bytes(t))
    # ---- barra de selecao: tres figuras 32x16 na camada movel (1 = barra, 2 = ponta)
    def fig(f):
        o = b''
        for cel in (0, 16):
            for pl in range(4): o += b''.join(struct.pack('<H', sum((f(cel + x, y) >> pl & 1) << (15 - x) for x in range(16))) for y in range(16))
        return o
    def reta(w, esq):
        def f(x, y):
            if y > 11 or x >= w: return 0
            m = max(0, 2 - min(y, 11 - y))
            if not esq and x >= w - m: return 0
            return 2 if esq and x < 3 else 1
        return f
    (sai / 'movel.bin').write_bytes(fig(reta(32, 1)) + fig(lambda x, y: int(y < 12)) + fig(reta(18, 0)) + fig(lambda x, y: int(x < 12 and y < 12 and min(x, 11 - x) + min(y, 11 - y) > 1))[:128])   # a ultima e a tecla da busca
    # ---- cores: 7 paletas de fundo + 1 movel por tema, 16 palavras cada
    def cor(t, p):
        v = P.T[t][p[1:]] if p[0] == '@' else p; r, g, b = map(int, v); return g << 6 | r << 3 | b
    pals = [['@bg'] + S[0], ['@bg'] + S[1], ['@bg', '@tx', '@de'], ['@bg', '@bt', '@pi'], ['@bg', '@fr'], ['@bg', '@pn', '@tx'], ['@bg', '@pn', '@fr'], ['@bg', '@ba', '@po']]
    (sai / 'cores.bin').write_bytes(b''.join(w([cor(t, p) for p in (l + ['@bg'] * 16)[:16]]) for t in P.T for l in pals))
    return dict(cod=cod, nblocos=len(dados), nb1=NB1, nrod=NROD, rod=usados, base=BASE, nletras=len(letras) // 8)
if __name__ == '__main__': print(gera(sys.argv[1], sys.argv[2]))
