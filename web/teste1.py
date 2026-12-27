"""Caminho completo, primeira vez. Uso: teste1.py <pasta temporaria> [quantos jogos, 0 = todos]"""
import sys, time, pathlib; sys.dont_write_bytecode = True; from robo import *
W = pathlib.Path(sys.argv[1]); q = int(sys.argv[2]) if len(sys.argv) > 2 else 60
A = [p for r in ('original', 'colecao/FULSET 01', 'colecao/FULSET 02', 'colecao/FULLSET 03') for p in sorted((P / r).rglob('*')) if p.suffix.lower() == '.pce' and p.name[0] != '.']
if q: A = A[::len(A) // q]
R = Robo(W, P, 8790 + (q % 7)); R.abre('', R.USA); t = time.time()
L = [[str(p.relative_to(P)).replace('original/', '').replace('colecao/', ''), str(p.relative_to(P))] for p in A]; print('copiados', R.monta(L), 'em %.0f s' % (time.time() - t))
R.clica('[data-abrir]'); R.espera("location.hash==='#cartao-menu'"); print(R.js("document.querySelector('.aberto').innerText")); time.sleep(.3); R.foto('1-menu')
assert R.js("document.querySelector('#gravar-menu').disabled"); R.clica('input[name=versao]'); R.clica('#copia'); R.clica('#gravar-menu'); R.espera("location.hash==='#cartao-capas'"); R.foto('2-capas'); print(R.js("document.querySelector('#recado').textContent"))
R.clica('#buscar'); time.sleep(1.5); R.foto('3-busca'); t = time.time(); R.espera("!document.querySelector('[data-estado=fim]').hidden", 400); print('preparado em %.1f s' % (time.time() - t), R.js("document.querySelector('#capas-fim').textContent+' '+document.querySelector('#numeros').innerText")); time.sleep(.3); R.foto('4-fim')
t = time.time(); R.clica('#gravar-capas'); R.espera("location.hash==='#cartao-tema'", 100); print('gravado em %.1f s' % (time.time() - t)); R.js("document.querySelectorAll('input[name=tema]')[1].click()"); R.foto('5-tema'); R.clica('#gravar-tema'); R.espera("location.hash==='#cartao-pronto'"); time.sleep(.3); R.foto('6-pronto'); print(R.js("document.querySelector('#resumo').innerText"))
d = R.tira(); print({k: v for k, v in d.items() if k.startswith(('PCEPLUS', '!'))}, len(d)); print('erros:', R.erros); R.fim()
