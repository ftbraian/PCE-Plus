"""Monta teste.pce. Uso: python3 montar.py <pceas> <font8x8_basic.h> <menu oficial v4 do v1> <saida>"""
import sys, re, zlib, struct, subprocess, pathlib, hashlib, tempfile, shutil
pceas, fonte, menu, saida = sys.argv[1:5]
aqui = pathlib.Path(__file__).parent
m = open(menu, 'rb').read()
assert hashlib.sha256(m).hexdigest().startswith('80f115f8e961cf84'), 'menu oficial diferente do esperado'
glifos = re.findall(r'\{((?:\s*0x[0-9A-Fa-f]{2},?){8})\s*\}', open(fonte).read())
rev = lambda b: int(f'{b:08b}'[::-1], 2)
f = bytes(rev(int(x, 16)) for g in glifos[32:128] for x in re.findall('0x[0-9A-Fa-f]{2}', g))
assert len(f) == 768
with tempfile.TemporaryDirectory() as d:
    d = pathlib.Path(d)
    shutil.copy(aqui / 'teste.s', d)
    (d / 'fonte.bin').write_bytes(f)
    (d / 'crcs.bin').write_bytes(b''.join(struct.pack('<I', zlib.crc32(m[i:i+8192])) for i in range(0, 131072, 8192)))
    r = subprocess.run([str(pathlib.Path(pceas).resolve()), '-raw', '-l', '3', '-S', 'teste.s'], cwd=d, capture_output=True, text=True)
    print(r.stdout[-3500:], r.stderr)
    if r.returncode: sys.exit(1)
    b = (d / 'teste.pce').read_bytes()
    lst=d/'teste.lst'
    if lst.exists(): shutil.copy(lst, saida + '.lst')
b = b.ljust(32768, b'\xff')
open(saida, 'wb').write(b)
print(len(b), hashlib.sha256(b).hexdigest())
