"""Monta o menu. Uso: python3 menu/montar.py <pceas> <font8x8_basic.h> <saida.pce>
CASA=2 monta o que mora na area livre da memoria interna (bloco 2); sem isso, o normal, aberto como jogo (bloco 3)."""
import os, sys, re, subprocess, pathlib, hashlib, tempfile, shutil
sys.dont_write_bytecode = True
import graficos
pceas, fonte, saida = sys.argv[1:4]; aqui = pathlib.Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as d:
    d = pathlib.Path(d); g = graficos.gera(fonte, d); cod = g['cod']
    s = (aqui / 'menu.s').read_text(encoding='utf-8')
    def txt(m):                                                    # TXT "texto": acentos viram os codigos das letras extras
        return m[1] + 'db      ' + ','.join(str(cod.get(c, ord(c))) for c in m[2]) + ',0'
    s = re.sub(r'(?m)^(\w*:?\s*)TXT\s+"([^"]*)"', txt, s)
    txtos = (aqui / 'textos.txt').read_text(encoding='utf-8')
    if os.environ.get('CASA') == '2': assert txtos.count('v1.02') == 2; txtos = txtos.replace('v1.02', os.environ.get('VERSAO', 'v1.0i'))   # 'i' de interno: teste, nao e versao publicada
    T = {}; txerr = 0                                              # textos.txt -> um banco por idioma, com cada texto no mesmo endereco
    for l in txtos.splitlines():
        if not l.strip() or l[0] == '#': continue
        q, *v = l.split('|'); assert len(v) == 2, l; q = q.strip(); fixo = q[0] == '='; seco = q[:2] == '=.'; q = q.lstrip('=.'); assert q not in T and (not fixo or len(v[0]) == len(v[1])) and max(map(len, v)) <= 30, l
        n = max(map(len, v)) + (not seco); T[q] = [bytes(cod.get(c, ord(c)) for c in t).ljust(n, b'\0') for t in v]; txerr += n if q[:3] == 'tx_' else 0
    for i, (arq, e) in enumerate((('textos.s', ''), ('textose.s', 'e'))):
        rot = lambda q: q + ':' if not i else ''                   # os rotulos valem para os dois
        o = ''.join(f"{rot(q)}\tdb\t{','.join(map(str, t[i]))}\n" for q, t in T.items()); R = (d / f'rodapes{e}.bin').read_bytes()
        for k, q in enumerate(('g_rodl', 'g_rodb', 'g_rodo', 'g_rods', 'g_rodt', 'g_rodf')): (d / f'{q}{e}.bin').write_bytes(R[k * 128:][:128]); o += f'{rot(q)}\t.incbin "{q}{e}.bin"\n'
        o += f'{rot("g_rodd")}\t.incbin "rodd{e}.bin"\n'; (d / arq).write_text(o)
    cab = f"CASA = {int(os.environ.get('CASA', 3))}\nL_RET = {cod['…']}\nL_PASTA = {cod[chr(2)]}\nL_ESQ = {cod['‹']}\nL_DIR = {cod['›']}\nL_FAV = {cod[chr(3)]}\nG_BL1 = {g['nb1'] * 32}\nG_BL2 = {(g['nblocos'] - g['nb1']) * 32}\nG_ROD = {g['nrod'] * 32}\nV_ROD = {(0x100 - g['nrod']) * 16}\nTXERR = {txerr}\n"
    assert max(ord(c) for c in s) < 128 or not re.search(r'(?m)^[^;\n]*[^\x00-\x7f]', s)
    (d / 'menu.s').write_text(cab + s, encoding='utf-8')
    assert g['base'] == 64 and g['nb1'] < g['nblocos'] <= g['nb1'] + 32 and g['nletras'] <= 112
    r = subprocess.run([str(pathlib.Path(pceas).resolve()), '-raw', '-l', '3', '-S', 'menu.s'], cwd=d, capture_output=True, text=True)
    print(r.stdout[-2500:], r.stderr)
    if r.returncode or 'rror' in r.stdout: sys.exit(1)
    b = (d / 'menu.pce').read_bytes()
    print('blocos', g['nblocos'], 'rodapes', g['rod'], 'textos', sum(len(t[0]) for t in T.values()), 'livres por banco', [8192 - len(b[k * 8192:][:8192].rstrip(b'\xff')) for k in range(6)])
    if (d / 'menu.lst').exists(): shutil.copy(d / 'menu.lst', saida + '.lst')
b = bytearray(b.ljust(49152, b'\xff')); assert len(b) == 49152, len(b)
i = b.index(b'SOMAS:') + 6; assert b.count(b'SOMAS:') == 1 and i < 8192
for k in range(1, 6):                                                # as duas somas que o programa confere ao ligar
    x = y = 0
    for v in b[k * 8192:(k + 1) * 8192]: x = (x + v) & 255; y = (y + x) & 255
    b[i + k - 1] = x; b[i + k + 4] = y
open(saida, 'wb').write(b); print(len(b), hashlib.sha256(b).hexdigest())
