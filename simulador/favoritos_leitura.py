"""Le tema e favoritos do DADOS.DAT dentro de uma imagem de cartao feita por cartao.py."""
import struct, criar
def dados(im):
    f = open(im, 'rb'); f.seek(2048 * 512); b = f.read(512); spc = b[13]; F = 2048 + struct.unpack('<H', b[14:16])[0]; D = F + b[16] * struct.unpack('<I', b[36:40])[0]
    def cad(c):
        while 2 <= c < 0x0ffffff8: yield from range(D + (c - 2) * spc, D + (c - 1) * spc); f.seek(F * 512 + c * 4); c = struct.unpack('<I', f.read(4))[0] & 0x0fffffff
    def acha(c, n):
        for s in list(cad(c)):
            f.seek(s * 512); d = f.read(512)
            for i in range(0, 512, 32):
                if d[i:i + 11] == n and d[i + 11] != 15: return struct.unpack('<H', d[i + 26:i + 28])[0] | struct.unpack('<H', d[i + 20:i + 22])[0] << 16
    r = b''
    for s in list(cad(acha(acha(2, b'PCEPLUS    '), b'DADOS   DAT')))[:128]: f.seek(s * 512); r += f.read(512)
    return r
def tema_fav(im): d = criar.le(dados(im)); return d[36][1][0], sorted(x[:55].split(b'\0')[0].decode() for k in range(32) for i in range(4) for x in [d[k][1][i * 124:i * 124 + 124]] if x[0])
