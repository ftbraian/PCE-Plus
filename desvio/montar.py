"""Monta o programa que liga e desliga o desvio de partida (desvio.s) no menu original. So serve no cartucho da copia de seguranca.
Uso: montar.py <pceas> <font8x8_basic.h> <PCE-PLUS montado com CASA=2> <pasta com bloco0.bin e bloco1.bin> <saida.pce>"""
import sys, re, struct, subprocess, pathlib, hashlib, tempfile, shutil, zlib
pceas, fonte, prog, copia, saida = sys.argv[1:6]; aqui = pathlib.Path(__file__).parent
glifos = re.findall(r'\{((?:\s*0x[0-9A-Fa-f]{2},?){8})\s*\}', open(fonte).read()); rev = lambda b: int(f'{b:08b}'[::-1], 2)
f = bytes(rev(int(x, 16)) for g in glifos[32:128] for x in re.findall('0x[0-9A-Fa-f]{2}', g)); assert len(f) == 768
m = open(prog, 'rb').read(); assert len(m) == 49152 and m[0x1fff] != 0xff
def monta(d, n):
    r = subprocess.run([str(pathlib.Path(pceas).resolve()), '-raw', '-l', '3', '-S', n + '.s'], cwd=d, capture_output=True, text=True); print(r.stdout[-1800:], r.stderr)
    if r.returncode or 'rror' in r.stdout: sys.exit(1)
    return (d / (n + '.pce')).read_bytes()
B = [open(f'{copia}/bloco{k}.bin', 'rb').read() for k in (0, 1)]; assert all(len(q) == 1 << 19 for q in B)
with tempfile.TemporaryDirectory() as d:
    d = pathlib.Path(d); shutil.copy(aqui / 'desvio.s', d); shutil.copy(aqui / 'ligar.s', d); (d / 'fonte.bin').write_bytes(f)
    v = monta(d, 'desvio')[0xb7e:]; v = v[:v.index(b'PCE-PLUS') + 8]; assert v[:3] == b'\xcc\x7e\xab' and len(v) < 128
    assert B[1][0x18b7e:0x18b7e + len(v)] == b'\xff' * len(v) and B[1][0x16b78:0x16b7b] == b'\x4c\x7e\xab'
    (d / 'desvio.bin').write_bytes(v); (d / 'ligar.s').write_text(f'NCOD    = {len(v)}\n' + (d / 'ligar.s').read_text())
    b = bytearray(monta(d, 'ligar').ljust(32768, b'\xff'))
assert len(b) == 32768; open(saida + '.desvio', 'wb').write(v)
x = y = 0
for q in b[0x2200:0x3a00]: x = (x + q) & 255; y = (y + x) & 255
c = lambda q: struct.pack('<I', zlib.crc32(q)); assert b[0x1fc0:0x1fd2] == bytes(18)
b[0x1fc0:0x1fd2] = bytes((x, y)) + c(b[0x2000:]) + c(B[0]) + c(B[1]) + c(m.ljust(1 << 19, b'\xff'))
open(saida, 'wb').write(b); print(len(b), hashlib.sha256(b).hexdigest()[:8], '| desvio', len(v), 'bytes', v.hex())
