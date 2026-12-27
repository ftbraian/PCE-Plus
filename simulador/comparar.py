"""Abre cada jogo pelo menu oficial e pelo nosso programa e compara a flash inteira.
Uso: comparar.py <sim> <flash.bin com menu e programa> <programa.pce> <pasta dos jogos> [parte/total]
SIM_REF=<sim>: usa outro simulador so para o menu oficial (ex.: provar a leitura segura com um cartao que falha em bloco)."""
import sys, subprocess, os, pathlib, tempfile, collections, hashlib, concurrent.futures as cf
sim, fl, prog, pasta = [os.path.abspath(x) for x in sys.argv[1:5]]
k, n = map(int, (sys.argv[5] if len(sys.argv) > 5 else '0/1').split('/'))
aqui = pathlib.Path(__file__).parent
def nav(q, *bs):
    r = ''
    for b in bs: r += f'{q}:{b},{q+4}:0,'; q += 20
    return r
ref = os.path.abspath(os.environ.get('SIM_REF', sim))
base = open(fl, 'rb').read()
jogos = sorted(p for p in pathlib.Path(pasta).rglob('*.pce'))[k::n]
def um(p):
    t = p.stat().st_size
    with tempfile.TemporaryDirectory() as d:
        os.symlink(p, d + '/j.pce')
        subprocess.run(['python3', str(aqui / 'cartao.py'), 'c.img', 'j.pce', 'j.pce'], cwd=d, check=True)
        def roda(prg, rot, *op):
            r = subprocess.run([prg, fl, 'c.img', 'x', rot, 'abriu', *op], cwd=d, capture_output=True, text=True, env={**os.environ, 'FLASH_SAIDA': 'f.bin'})
            return r.stdout, open(d + '/f.bin', 'rb').read()
        # o menu oficial poe JOGOS entre as pastas: teste.pce fica uma linha abaixo
        o, a = roda(ref, nav(400, *['40'] * 8) + '590:08,595:0,8001:fim')
        s, b = roda(sim, nav(90, '01', '01') + '160:01,164:0,8001:fim', 'jogo')
    B = 512 * 1024
    gr = t in (0x280000, 0x280200)                                  # Street Fighter II ocupa os blocos 3 a 7
    if b[:3 * B] != base[:3 * B] or (not gr and b[5 * B:] != base[5 * B:]): return p, 'PERIGO: fora da area', s
    if 'cfg8=0' not in s or 'cartao: gravacoes=0' not in s or 'perdidas=0' not in s: return p, 'PERIGO: comando proibido', s
    if (t > 1048576 + 512 and not gr) or t % 8192 not in (0, 512):
        return p, ('recusado sem gravar' if b == base else 'FALHA: gravou jogo recusado'), s
    if 'fim=2' not in s: return p, 'FALHA: nao abriu', s
    if 'fim=2' not in o: return p, 'menu oficial nao abriu', o
    return p, ('igual' if a == b else 'DIFERENTE'), s + o
c = collections.Counter()
with cf.ThreadPoolExecutor(6) as ex:
    for p, r, s in ex.map(um, jogos):
        c[r] += 1
        if r not in ('igual',): print(r, '|', p.name, p.stat().st_size, '' if 'recusado' in r else s.strip()[:330])
print(dict(c))
