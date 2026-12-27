"""Prova do conserto: menu aberto pelo menu original, com o arquivo inteiro ou partido. Uso: conserto.py <sim> <tos.pce> <menu.pce> <CAPAS.DAT> <pasta original> <pasta de trabalho>"""
import sys, os, subprocess, pathlib, concurrent.futures as cf
sim, tos, menu, cap, orig, W = [os.path.abspath(x) for x in sys.argv[1:7]]; aqui = pathlib.Path(__file__).resolve().parent; os.makedirs(W, exist_ok=True); os.chdir(W)
subprocess.run(['python3', str(aqui.parent / 'ferramentas/flash.py'), tos, 'o.bin'], check=True); M = open(menu, 'rb').read(); A = 3 << 19
G = sorted(pathlib.Path(orig).rglob('*.pce')); reg = bytes([0xAD, 0, 0x10, 0x29, 0x40, 0xF0, 0x0C, 0xA9, 0x90, 0x53, 4, 0x4C, 0, 0x40, 0x20, 0x4E, 0x45, 0x43, 0x20])
us = [p for p in G if '(U)' in p.name and 'TaleSpin' not in p.name and p.stat().st_size <= 1048576 and reg in p.read_bytes()][:4] + [p for p in G if 'R-Type (J).pce' == p.name]
nav = lambda q, *b: ''.join(f'{q + 15 * i}:{x},{q + 4 + 15 * i}:0,' for i, x in enumerate(b))
def roda(fl, img, rot, sai, *op):
    r = subprocess.run([sim, fl, img, 'x-' + sai, rot, *op], capture_output=True, text=True, env={**os.environ, 'FLASH_SAIDA': sai + '.bin'}).stdout; b = open(sai + '.bin', 'rb').read(); os.remove(sai + '.bin'); return r, b
def um(c):
    m, q, p = c; n = f'{m}{q}-{us.index(p)}'; subprocess.run(['python3', str(aqui / 'cartao.py'), n + '.img', menu, str(p)], check=True, env={**os.environ, 'MENU': m, 'SPC': str(q), 'CAPAS': cap})
    # o menu e o primeiro arquivo, logo depois das 8 pastas do cartao falso
    ab = nav(400, *['40'] * (9 if os.environ.get('VIZINHO') else 8)) + '590:08,595:0,'; r, b = roda('o.bin', n + '.img', ab + '1100:fim', n); s = open(p, 'rb').read(); s = bytearray(s[512:] if len(s) % 8192 else s); i = s.find(reg)
    if i >= 0: s[i + 5] = 0x80
    r2, b2 = roda('o.bin', n + '.img', ab + nav(1110, '01') + '1160:01,1164:0,1220:01,1224:0,9000:fim', n)
    os.remove(n + '.img'); t = 0x40000 if len(s) == 0x60000 else len(s)
    return n, b[A:A + len(M)] == M and b[:A] == b2[:A], b2[A:A + t] == s[:t] and 'perdidas=0' in r2 and 'gravacoes=0' in r2
C = [(m, q, p) for m in ('inteiro', 'partido') for q in (64, 32, 16) for p in us]
with cf.ThreadPoolExecutor(10) as ex: R = list(ex.map(um, C))
print(len(R), 'casos | menu igual ao arquivo:', sum(x[1] for x in R), '| jogo aberto certo:', sum(x[2] for x in R)); print([x for x in R if not (x[1] and x[2])])
