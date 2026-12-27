"""Cria um cartao FAT32 falso. Uso: cartao.py saida.img teste.pce [jogos...]
Os jogos vao para a pasta JOGOS, com os clusters espalhados (arquivo fragmentado)."""
import sys, struct, os
saida, teste = sys.argv[1:3]; jogos = sys.argv[3:]
P0, SPC, RES, NF, TOT = 2048, int(os.environ.get('SPC', 64)), 32, 2, 15585344   # SPC = setores por grupo
CL = (TOT - RES) // SPC; FSZ = (CL * 4 + 511) // 512 + 8
DADOS = P0 + RES + NF * FSZ
f = open(saida, 'wb'); f.truncate((P0 + TOT) * 512)
def w(l, d): f.seek(l * 512); f.write(d)
m = bytearray(512); m[446:462] = struct.pack('<B3sB3sII', 0, b'\1\1\0', 0x0c, b'\xfe\xff\xff', P0, TOT); m[510:] = b'\x55\xaa'; w(0, m)
b = bytearray(512); b[0:11] = b'\xeb\x58\x90MSDOS5.0'
struct.pack_into('<HBHBHHBHHHII', b, 11, 512, SPC, RES, NF, 0, 0, 0xf8, 0, 63, 255, P0, TOT)
struct.pack_into('<IHHIHH', b, 36, FSZ, 0, 0, 2, 1, 6); b[66] = 0x29; b[71:82] = b'PC_ENGINE  '; b[82:90] = b'FAT32   '; b[510:] = b'\x55\xaa'; w(P0, b)
fat = [0x0ffffff8, 0x0fffffff]
def aloca(d):
    n = max(1, -(-len(d) // (SPC * 512))); c = len(fat)
    fat.extend([c + i + 1 for i in range(n - 1)] + [0x0fffffff]); w(DADOS + (c - 2) * SPC, d); return c
def espalha(d):
    cs = []
    for i in range(0, max(1, len(d)), SPC * 512):
        fat.append(0); c = len(fat); fat.append(0x0fffffff); w(DADOS + (c - 2) * SPC, d[i:i + SPC * 512]); cs.append(c)
    for a, b in zip(cs, cs[1:]): fat[a] = b
    return cs[0]
def ent(nome, curto, attr, clu, tam):
    r = b''
    if nome:
        s = sum(0 for _ in ()) 
        for ch in curto: s = ((s >> 1) | (s & 1) << 7) + ch & 255
        u = [ord(c) for c in nome] + [0]; u += [0xffff] * (-len(u) % 13); k = len(u) // 13
        for i in range(k, 0, -1):
            q = struct.pack('<13H', *u[(i - 1) * 13:i * 13])
            r += bytes([i | (0x40 if i == k else 0)]) + q[:10] + b'\x0f\0' + bytes([s]) + q[10:22] + b'\0\0' + q[22:]
    return r + curto + bytes([attr]) + bytes(8) + struct.pack('<HIHI', clu >> 16, 0, clu & 65535, tam)[:0] + struct.pack('<HHHHI', clu >> 16, 0, 0, clu & 65535, tam)
raiz = aloca(bytes(512)); r = ent('', b'PC_ENGINE  ', 8, 0, 0)
t = open(teste, 'rb').read()
for n, c in [('PC-E Hack Rom', b'PC-EHA~1   '), ('PCE USA(A-Z)', b'PCEUSA~1   '), ('PCE JAPAN(K-S)', b'PCEJAP~1   '), ('PCE PD', b'PCEPD~1    '), ('Strip Fighter II', b'STRIPF~1   '), ('System Volume Information', b'SYSTEM~1   ')]:
    d = aloca(bytes(1024)); w(DADOS + (d - 2) * SPC, ent('', b'.          ', 18, d, 0) + ent('', b'..         ', 18, 0, 0)); r += ent(n, c, 16, d, 0)
if jogos or os.environ.get("ITENS"):
    d = b''
    for i, l in enumerate(open(os.environ["ITENS"], encoding="utf-8").read().splitlines() if os.environ.get("ITENS") else []):  # so nomes: "D nome" ou "A nome"
        d += ent(l[2:], (b'ITEM%04d' % i) + (b'   ' if l[0] == 'D' else b'PCE'), 16 if l[0] == 'D' else 32, 1000 + i, 8192)
    for i, j in enumerate(jogos):
        x = open(j, 'rb').read(); d += ent(os.path.basename(j), b'JOGO%04dPCE' % i, 32, espalha(x), len(x))
    pai = len(fat); k = ent('', b'.          ', 18, pai + 1, 0) + ent('', b'..         ', 18, 0, 0) + d
    c = espalha(k + bytes(SPC * 512 - len(k) % (SPC * 512))); r += ent('JOGOS', b'JOGOS      ', 16, c, 0)
# CAPAS=arquivo de capas, DADOS=arquivo de dados TRAPACAS, FOTOS, FICHAS, ESTADO, SALVO e SALVO2=os outros arquivos: pasta PCEPLUS; MENU=partido ou inteiro: programa na raiz como !MENU PCEPLUS.PCE (senao, teste.pce). APELIDO=nome curto dele
M = os.environ.get('MENU'); K = os.environ.get('CAPAS'); Y = os.environ.get('DADOS'); TR = os.environ.get('TRAPACAS')
FO = os.environ.get('FOTOS'); FI = os.environ.get('FICHAS')
ES = os.environ.get('ESTADO'); SV = os.environ.get('SALVO'); S2 = os.environ.get('SALVO2')
if K or Y or TR or FO or FI or ES or SV:
    z = b''; d = aloca(bytes(1024))
    for a, n in ((K, b'CAPAS   DAT'), (Y, b'DADOS   DAT'), (TR, b'TRAPACASDAT'), (FO, b'FOTOS   DAT'), (FI, b'FICHAS  DAT'), (ES, b'ESTADOS DAT'), (SV, b'SALVOS  DAT'), (S2, b'SALVOS2 DAT')):
        if a: x = open(a, 'rb').read(); z += ent('', n, 32, (espalha if a not in (SV, S2) or os.environ.get('SALVO_PARTIDO') else aloca)(x), len(x))
    w(DADOS + (d - 2) * SPC, ent('', b'.          ', 18, d, 0) + ent('', b'..         ', 18, 0, 0) + z); r += ent('', b'PCEPLUS    ', 16, d, 0)
VZ = os.environ.get('VIZINHO')                                     # VIZINHO=menu de verdade ao lado do programa, que entao se chama !TESTE ESTADO.PCE
if VZ: x = open(VZ, 'rb').read(); r += ent('!MENU PCEPLUS.PCE', b'!MENUP~1PCE', 32, aloca(x), len(x))
if M: r += ent('!TESTE ESTADO.PCE' if VZ else '!MENU PCEPLUS.PCE', os.environ.get('APELIDO', '!TESTE~1' if VZ else '!MENUP~1').encode() + b'PCE', 32, (espalha if M == 'partido' else aloca)(t), len(t))
if not M: r += ent('teste.pce', b'TESTE   PCE', 32, aloca(t), len(t))
for i, n in enumerate(filter(None, os.environ.get('RAIZ', '').split('|'))):                    # RAIZ=nome1|nome2: copias do programa com esses nomes
    r += ent(n, b'RAIZ%03d PCE' % i, 32, aloca(t), len(t))
w(DADOS, r)
for k in range(NF): w(P0 + RES + k * FSZ, struct.pack(f'<{len(fat)}I', *fat))
f.close()
