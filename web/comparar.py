"""Compara dois ESTADOS.DAT jogo a jogo, sem ligar para a ordem. Uso: comparar.py a.dat b.dat"""
import sys, struct
def le(f):
    d = open(f, 'rb').read(); n = struct.unpack('<H', d[18:20])[0]; R = {}
    for i in range(n):
        k, s, m = struct.unpack('<IHH', d[512 + i * 8:][:8]); m &= 255; o = s * 512; R[k] = frozenset(d[o + 5632 * j:][:5632] if d[o + 5632 * j:][:4] != bytes(4) else b'vazia' for j in range(m))
    return R
a, b = le(sys.argv[1]), le(sys.argv[2]); print(len(a), len(b), 'nomes | so num deles:', len(set(a) ^ set(b)), '| diferentes:', [(hex(k), sorted(struct.unpack('<H', x[16:18])[0] for x in a[k] if len(x) > 9), sorted(struct.unpack('<H', x[16:18])[0] for x in b[k] if len(x) > 9)) for k in a if k in b and a[k] != b[k]])
