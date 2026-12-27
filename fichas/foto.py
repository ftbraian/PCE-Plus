"""Foto de tela em PNG -> BMP de 24 bits com 256 pontos de largura (na TV, todas as larguras do console ocupam o mesmo espaco)."""
import struct, zlib
def le(f):
    d = open(f, 'rb').read(); assert d[:8] == b'\x89PNG\r\n\x1a\n', f; i = 8; z = b''; pal = None
    while i < len(d):
        n, t = struct.unpack('>I4s', d[i:i + 8]); c = d[i + 8:i + 8 + n]; i += n + 12
        if t == b'IHDR': w, h, bits, tipo, _, _, ent = struct.unpack('>IIBBBBB', c); assert not ent and bits <= 8, f
        elif t == b'PLTE': pal = c
        elif t == b'IDAT': z += c
    can = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[tipo]; q = max(1, can * bits // 8); n = (w * can * bits + 7) // 8; z = zlib.decompress(z); a = bytes(n); L = []
    for y in range(h):
        k = z[y * (n + 1)]; r = bytearray(z[y * (n + 1) + 1:(y + 1) * (n + 1)])
        for x in range(n):
            e = r[x - q] if x >= q else 0; b = a[x]; c = a[x - q] if x >= q else 0
            if k == 1: p = e
            elif k == 2: p = b
            elif k == 3: p = (e + b) >> 1
            elif k == 4: v = e + b - c; pa, pb, pc = abs(v - e), abs(v - b), abs(v - c); p = e if pa <= pb and pa <= pc else b if pb <= pc else c
            else: break
            r[x] = (r[x] + p) & 255
        a = bytes(r)
        if tipo in (0, 3):
            v = [a[x * bits // 8] >> (8 - bits - x * bits % 8) & ((1 << bits) - 1) for x in range(w)]
            L.append([tuple(pal[3 * x:3 * x + 3]) for x in v] if tipo == 3 else [(x * 255 // ((1 << bits) - 1),) * 3 for x in v])
        else: L.append([(a[x * can],) * 3 if can == 2 else tuple(a[x * can:x * can + 3]) for x in range(w)])
    return w, h, L
def largura(l, w, W):
    if w == W: return l
    o = []
    for x in range(W):
        a, b = x * w / W, (x + 1) * w / W; s = [0, 0, 0]; i = int(a)
        while i < b and i < w:
            p = min(b, i + 1) - max(a, i)
            for c in range(3): s[c] += l[i][c] * p
            i += 1
        o.append(tuple(min(255, round(v / (b - a))) for v in s))
    return o
def bmp(f, s, W=256):
    w, h, L = le(f); d = b''.join(b''.join(bytes(p[::-1]) for p in largura(l, w, W)) for l in reversed(L))
    open(s, 'wb').write(b'BM' + struct.pack('<IHHI', 54 + len(d), 0, 0, 54) + struct.pack('<IiiHHIIiiII', 40, W, h, 1, 24, 0, len(d), 0, 0, 0, 0) + d)
if __name__ == '__main__':
    import sys
    for l in open(sys.argv[1]).read().splitlines(): bmp(*l.split('\t'))
