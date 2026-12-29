"""Entrada para jogos sem espaco livre no banco 0: o desvio curto ocupa o comeco da propria rotina de video do jogo. As instrucoes que estavam ali rodam na pilha,
na saida da nossa rotina, e o jogo segue depois delas. O pedaco de saida e feito para cada jogo a partir do arquivo dele e vai logo depois das regras de video, em $4A00; $4006 aponta para ele."""
import re, struct
_T = 'ix # - # z z z z - # - - a a a zr r iy iz # z zx zx z - ay - - a ax ax zr a ix - # z z z z - # - - a a a zr r iy iz - zx zx zx z - ay - - ax ax ax zr - ix - # r z z z - # - - a a a zr r iy iz # - zx zx z - ay - - - ax ax zr - ix - - z z z z - # - - a a a zr r iy iz b zx zx zx z - ay - - a ax ax zr r ix - x2 z z z z - # - - a a a zr r iy iz x3 zx zx zx z - ay - - a ax ax zr # ix # x2 z z z z - # - - a a a zr r iy iz x3 zx zx zx z - ay - - ax ax ax zr # ix - b z z z z - # - - a a a zr r iy iz b - zx zx z - ay - - - ax ax zr # ix - b z z z z - # - - a a a zr r iy iz b - zx zx z - ay - - - ax ax zr'.split()
_T[0] = '-'; assert len(_T) == 256
_N = {'-': 1, '#': 2, 'z': 2, 'zx': 2, 'ix': 2, 'iy': 2, 'iz': 2, 'r': 2, 'a': 3, 'ax': 3, 'ay': 3, 'zr': 3, 'b': 7, 'x2': 3, 'x3': 4}
NAO = {0x00, 0x20, 0x40, 0x44, 0x4c, 0x60, 0x6c, 0x7c, 0x80, 0x9a, 0xba, 0x54, 0xd4 + 0x100}                       # mudam o rumo ou dependem da pilha
def leva(d, vet):                                                     # instrucoes do comeco da rotina que cobrem os 11 bytes: (quantos bytes, codigo para a pilha, empilhados)
    o = i = vet & 0x1fff; c = b''; R = []; k = m = 0
    while i - o < 11:
        b = d[i]; n = _N[_T[b]]
        if b in NAO or i + n > 8192: return None
        if _T[b] in ('r', 'zr'): R.append((len(c) + n - 1, vet + i - o + n + (d[i + n - 1] ^ 128) - 128))
        k += (b in (0x48, 0xda, 0x5a, 0x08)) - (b in (0x68, 0xfa, 0x7a, 0x28)); m = max(m, k); c += d[i:i + n]; i += n
    n = i - o
    if any(vet <= t < vet + n for _, t in R): return None
    c = bytearray(c + b'\x4c' + struct.pack('<H', vet + n))
    for p, t in R: c[p] = len(c) - p - 1; c += b'\x4c' + struct.pack('<H', t)
    return n, bytes(c), m
def saida(d, vet):                                                    # monta, na pilha: plx, pla, tam #2, pla, instrucoes do jogo, salto; e salta para la
    n, c, k = leva(d, vet); t = b'\xfa\x68\x53\x04\x68' + c; g = max(0, k - 5); L = len(t); o = b'\xda\xa9\x21\x48\x48' + b'\x48' * g; a = 0x21
    for b in reversed(t): o += (b'' if b == a else bytes((0xa9, b))) + b'\x48'; a = b
    return o + b'\xba\x8a\x9d' + struct.pack('<H', 0x2101 + g + L) + bytes((0x18, 0x69, g + L, 0xaa, 0x9a, 0x60))
def alvos(d, vet, n):                                                 # quem parece saltar para o meio do trecho ocupado
    o = vet & 0x1fff; A = [i for i in range(len(d) - 2) if d[i] in (0x20, 0x4c) and vet < d[i + 1] | d[i + 2] << 8 < vet + n]
    return A + [i for i in range(max(0, o - 130), min(8190, o + n + 130)) if not o <= i < o + n and _T[d[i]] == 'r' and o < i + 2 + (d[i + 1] ^ 128) - 128 < o + n]
def poe(m, tam, d, vet):
    s = saida(d, vet); assert 0xa00 + tam + len(s) <= 0xc00, 'regras e saida nao cabem'; m[0xa00 + tam:0xa00 + tam + len(s)] = s; assert m[6] == 0x4c; m[7:9] = struct.pack('<H', 0x4a00 + tam); return m
