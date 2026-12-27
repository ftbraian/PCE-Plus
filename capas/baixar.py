"""Baixa as capas pedidas (uma por linha na entrada) para a pasta dada. Pode parar e recomecar."""
import sys, os, subprocess, urllib.parse, concurrent.futures as cf
U = 'https://raw.githubusercontent.com/libretro-thumbnails/NEC_-_PC_Engine_-_TurboGrafx_16/master/Named_Boxarts/'
def pega(n):
    return subprocess.run(['curl', '-sfL', '-m', '60', U + urllib.parse.quote(n)], capture_output=True, check=True).stdout
def um(n):
    d = os.path.join(sys.argv[1], n)
    if os.path.exists(d): return 0
    for t in range(3):
        try:
            b = pega(n)
            if b[:4] != b'\x89PNG':                       # atalho do acervo: o arquivo so diz o nome de outro
                b = pega(b.decode().strip())
            assert b[:4] == b'\x89PNG'; open(d + '.p', 'wb').write(b); os.rename(d + '.p', d); return 0
        except Exception as e: x = e
    print('falhou', n, x); return 1
n = [l.rstrip('\n') for l in sys.stdin if l.strip()]
with cf.ThreadPoolExecutor(8) as ex: print(len(n), 'capas,', sum(ex.map(um, n)), 'falhas')
