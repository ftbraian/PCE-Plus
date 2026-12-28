"""Monta o !INSTALAR (instala.s): instala, atualiza e liga ou desliga ao ligar o PCE-PLUS do bloco 2.
Uso: montar.py <pceas> <font8x8_basic.h> <PCE-PLUS CASA=2> <versao, 5 letras> <pasta com bloco0.bin e bloco1.bin> <desvio.bin> <saida.pce>"""
import sys, re, struct, subprocess, pathlib, hashlib, tempfile, shutil, zlib
pceas, fonte, prog, versao, copia, desvio, saida = sys.argv[1:8]; assert len(versao) == 5; aqui = pathlib.Path(__file__).parent
glifos = re.findall(r'\{((?:\s*0x[0-9A-Fa-f]{2},?){8})\s*\}', open(fonte).read()); rev = lambda b: int(f'{b:08b}'[::-1], 2)
f = bytes(rev(int(x, 16)) for g in glifos[32:128] for x in re.findall('0x[0-9A-Fa-f]{2}', g)); assert len(f) == 768
m = open(prog, 'rb').read(); assert len(m) == 49152 and m[0x1fff] != 0xff
with tempfile.TemporaryDirectory() as d:
    d = pathlib.Path(d); v = open(desvio, 'rb').read(); (d / 'desvio.bin').write_bytes(v); (d / 'versao.bin').write_bytes(versao.encode() + b'\0'); assert v[:3] == b'\xcc\x7e\xab' and m.count(versao.encode()) == 2; (d / 'instala.s').write_text(f'NCOD    = {len(v)}\n' + (aqui / 'instala.s').read_text()); (d / 'fonte.bin').write_bytes(f)
    r = subprocess.run([str(pathlib.Path(pceas).resolve()), '-raw', '-l', '3', '-S', 'instala.s'], cwd=d, capture_output=True, text=True); print(r.stdout[-2500:], r.stderr)
    if r.returncode or 'rror' in r.stdout: sys.exit(1)
    b = bytearray((d / 'instala.pce').read_bytes().ljust(16384, b'\xff'))
assert len(b) == 16384
x = y = 0
for v in b[0x2200:0x3a00]: x = (x + v) & 255; y = (y + x) & 255
b += m; c = lambda q: struct.pack('<I', zlib.crc32(q)); B = [open(f'{copia}/bloco{k}.bin', 'rb').read() for k in (0, 1)]; assert all(len(q) == 1 << 19 for q in B)
assert b[0x1fd0:0x1fde] == bytes(14); b[0x1fd0:0x1fde] = bytes((x, y)) + c(b[0x2000:]) + c(B[0]) + c(B[1][:131072])
open(saida, 'wb').write(b); print(len(b), hashlib.sha256(b).hexdigest()[:8], '| livres na RAM', len(b[0x2200:0x3a00]) - len(b[0x2200:0x3a00].rstrip(b'\xff')))
