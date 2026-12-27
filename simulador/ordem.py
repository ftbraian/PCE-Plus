"""Confere a ordem da lista (pastas em cima, alfabetica). Uso: ordem.py <sim> <flash.bin> <programa.pce> <pasta com jogos, para nomes reais>"""
import sys, os, subprocess, tempfile, random, pathlib, struct, concurrent.futures as cf
sim, fl, prog, pasta = [os.path.abspath(x) for x in sys.argv[1:5]]
aqui = pathlib.Path(__file__).resolve().parent
reais = [p.name for p in pathlib.Path(pasta).rglob('*.pce')]
vis = lambda n: ''.join(c if ord(c) < 127 else '?' for c in n)[:55]
nome = lambda l: vis(l[2:][:-4] if l[0] != 'D' and l.lower().endswith('.pce') else l[2:])       # o menu esconde o .pce dos arquivos
chave = lambda l: (l[0] != 'D', ''.join(chr(ord(c) & 0xDF) if 'a' <= c <= 'z' else c for c in nome(l)))
def um(a):
    n, tipo, sem = a; r = random.Random(sem)
    x = [('D ' if r.random() < .25 else 'A ') + (m[:-4] if False else m) for m in r.choices(reais, k=n)]
    if tipo == 'ordenado': x.sort(key=chave)
    if tipo == 'inverso': x.sort(key=chave, reverse=True)
    if tipo == 'sopastas': x = ['D' + l[1:] for l in x]
    if tipo == 'soarquivos': x = ['A' + l[1:] for l in x]
    with tempfile.TemporaryDirectory() as d:
        open(d + '/i', 'w', encoding='utf-8').write('\n'.join(x))
        subprocess.run(['python3', str(aqui / 'cartao.py'), 'c.img', prog], cwd=d, check=True, env={**os.environ, 'ITENS': 'i'})
        q0 = 100
        def roda(fim, fotos=''):
            subprocess.run([sim, fl, 'c.img', 'x', f'{q0}:01,{q0+4}:0,{fotos}{fim}:fim', 'jogo'], cwd=d, stdout=subprocess.DEVNULL, env={**os.environ, 'DESPEJO': 'm', 'FLASH_SAIDA': '/dev/null'})
            return open(d + '/m', 'rb').read()
        m = roda(900)
    ram, v = m[:8192], m[8192:]
    tot = struct.unpack('<H', ram[0x90:0x92])[0]; o = struct.unpack(f'<{tot}H', ram[0x1600:0x1600 + tot * 2])
    got = []
    for k in o:
        f = v[0x8000 + k * 64:][:64]; got.append((f[55] != 0, f[:55].split(b'\0')[0].decode('ascii'), f[56] | f[57] << 8))
    e = sorted(enumerate(x[:512]), key=lambda t: chave(t[1])); esp = [(l[0] == 'D', nome(l), 1000 + i) for i, l in e]
    return a, 'OK' if got == esp else f'FALHA {tot} itens; 1a diferenca {next(((g, h) for g, h in zip(got, esp) if g != h), None)}'
# a pasta JOGOS e a 1a da lista ordenada? "JOGOS" vem antes de "PC-E..." e "PCE...": sim
J = [(n, t, n * 7 + i) for i, t in enumerate(('misturado', 'ordenado', 'inverso', 'sopastas', 'soarquivos')) for n in (1, 2, 3, 20, 21, 197, 512, 700)]
with cf.ThreadPoolExecutor(8) as ex: R = list(ex.map(um, J))
for a, r in R:
    if r != 'OK': print(a, r)
print(sum(r == 'OK' for _, r in R), 'de', len(R), 'listas certas')
