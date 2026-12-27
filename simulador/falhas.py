"""Falhas forcadas ao abrir um jogo. Uso: falhas.py <sim> <flash.bin> <programa.pce> <jogo.pce de 512 KB ou mais> <pasta de saida>"""
import sys, os, subprocess, pathlib, struct
sim, fl, prog, jogo, sai = [os.path.abspath(x) for x in sys.argv[1:6]]; os.makedirs(sai, exist_ok=True); os.chdir(sai)
aqui = pathlib.Path(__file__).resolve().parent; B = 512 * 1024; FIM = 8 if os.path.getsize(jogo) > 1048576 + 512 else 5; base = open(fl, 'rb').read()
subprocess.run(['python3', str(aqui / 'cartao.py'), 'c.img', prog, jogo], check=True)
def nav(q, *bs):
    r = ''
    for b in bs: r += f'{q}:{b},{q+4}:0,'; q += 20
    return r
R = nav(90, '01', '01') + '160:01,164:0,6000:foto,6001:fim'
ok = True
def caso(nome, flash=fl, img='c.img', ops=(), grava=None, ref=base):
    global ok
    r = subprocess.run([sim, flash, img, nome, R, 'jogo', 'abriu', *ops], capture_output=True, text=True, env={**os.environ, 'FLASH_SAIDA': nome + '.bin'}).stdout
    d = open(nome + '.bin', 'rb').read()
    fora = d[:3 * B] == ref[:3 * B] and d[FIM * B:] == ref[FIM * B:]; nada = d == ref; abriu = 'fim=2' in r
    bom = fora and not abriu and 'cartao: gravacoes=0' in r and 'cfg8=0' in r and ('perdidas=0' in r or nome == 'acessonegado')   # sem acesso, os 3 registradores da partida nao respondem and (nada if grava is False else True)
    # depois da falha, o menu oficial ainda liga?
    m = subprocess.run([sim, nome + '.bin', 'c.img', nome + '-menu', '300:foto,301:fim'], capture_output=True, text=True, env={**os.environ, 'FLASH_SAIDA': '/dev/null'}).stdout
    menu = 'map=01 aberto=1' in m
    if flash == fl: bom = bom and menu
    ok &= bom
    print('OK   ' if bom else 'FALHA', nome.ljust(14), 'menu intacto' if fora else 'MENU ATINGIDO', '| nada gravado' if nada else '| area de jogos parcial', '| menu liga' if menu else '| menu nao liga')
for n in (0, 1, 5000, 131072, 300000): caso(f'energia{n}', ops=[f'corte={n}'])
caso('semcartao', ops=['semcartao'], grava=False); caso('acessonegado', ops=['trava'], grava=False)
for n in (0, 1, 3): caso(f'cartao{n}', ops=[f'sderro={n}'], grava=False)
for n in (9, 200): caso(f'cartao{n}', ops=[f'sderro={n}'])  # ja comecou a gravar
caso('memruim', ops=['ruim=190123'])
def outra(nome, f):
    x = bytearray(base); f(x); open(nome + '-in.bin', 'wb').write(x); caso(nome, flash=os.path.abspath(nome + '-in.bin'), grava=False, ref=bytes(x))
def m1(x): x[B:B + 131072] = b'\xff' * 131072
def m4(x): x[4 * B:4 * B + 131072] = x[B:B + 131072]
outra('menufora', m1); outra('menuno4', m4)
# arquivo cortado: apaga a ligacao do 3o cluster do jogo na FAT
f = open('c.img', 'rb'); f.seek((2048 + 32) * 512); fat = bytearray(f.read(8192)); v = struct.unpack('<2048I', fat)
i = next(i for i in range(3, 2000) if v[i] == i + 2); i = v[v[i]]
subprocess.run(['cp', '-c', 'c.img', 'q.img'], check=True)
for nome, val in (('arqcortado', 0x0fffffff), ('arqlivre', 0)):
    with open('q.img', 'r+b') as g: g.seek((2048 + 32) * 512 + i * 4); g.write(struct.pack('<I', val))
    caso(nome, img='q.img', grava=False)
print('TODOS OK' if ok else 'HOUVE FALHA')
