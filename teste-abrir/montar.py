"""Monta teste.pce. Uso: python3 montar.py <pceas> <font8x8_basic.h> <saida>"""
import sys, re, zlib, struct, subprocess, pathlib, hashlib, tempfile, shutil
pceas, fonte, saida = sys.argv[1:4]
aqui = pathlib.Path(__file__).parent
glifos = re.findall(r'\{((?:\s*0x[0-9A-Fa-f]{2},?){8})\s*\}', open(fonte).read())
rev = lambda b: int(f'{b:08b}'[::-1], 2)
f = bytes(rev(int(x, 16)) for g in glifos[32:128] for x in re.findall('0x[0-9A-Fa-f]{2}', g))
assert len(f) == 768
with tempfile.TemporaryDirectory() as d:
    d = pathlib.Path(d)
    shutil.copy(aqui / 'teste.s', d)
    (d / 'fonte.bin').write_bytes(f)
    r = subprocess.run([str(pathlib.Path(pceas).resolve()), '-raw', '-l', '3', '-S', 'teste.s'], cwd=d, capture_output=True, text=True)
    print(r.stdout[-3500:], r.stderr)
    if r.returncode: sys.exit(1)
    b = (d / 'teste.pce').read_bytes()
    lst=d/'teste.lst'
    if lst.exists(): shutil.copy(lst, saida + '.lst')
b = b.ljust(32768, b'\xff')
open(saida, 'wb').write(b)
print(len(b), hashlib.sha256(b).hexdigest())
