"""Cria o DADOS.DAT vazio (favoritos, recentes e tema). Uso: criar.py saida.dat     Nunca substituir um que ja exista no cartao.
128 setores: 0 = marca; 1 + 2*n + c = parte n (0 a 31 favoritos, 32 a 35 recentes, 36 ajustes), copia c (0 ou 1); o resto e reserva.
Parte: "PCED", n, c, vez (2), somas (2), 6 livres, 4 fichas de 124 bytes."""
import sys, struct
def soma(s):
    a, b = 0x5a, 0
    for v in s[6:8] + s[10:512]: a = (a + v) & 255; b = (b + a) & 255
    return bytes((a, b))
def parte(n, c, vez=0, fichas=b''):
    s = bytearray(b'PCED' + bytes((n, c)) + struct.pack('<H', vez) + bytes(8) + fichas.ljust(496, b'\0')); s[8:10] = soma(s); return bytes(s)
def vazio(): return (b'PCE-PLUS DADOS 1'.ljust(512, b'\0') + b''.join(parte(n, c) for n in range(37) for c in (0, 1))).ljust(65536, b'\0')
def le(d):                                                         # {n: (vez, fichas)} da copia mais nova de cada parte
    r = {}
    for n in range(37):
        for c in (0, 1):
            s = d[512 * (1 + 2 * n + c):][:512]
            if s[:6] == b'PCED' + bytes((n, c)) and s[8:10] == soma(s):
                v = struct.unpack('<H', s[6:8])[0]
                if n not in r or ((v - r[n][0]) & 65535) < 32768: r[n] = v, s[16:]
    return r
if __name__ == '__main__': open(sys.argv[1], 'xb').write(vazio())
