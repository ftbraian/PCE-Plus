"""Converte as capas e monta o arquivo do cartao (macOS: usa sips e jsc).
Uso: gerar.py <ligacoes.json> <pasta das capas> <CAPAS.DAT> <pasta de trabalho> [fotos]"""
import sys, os, json, subprocess, concurrent.futures as cf
lig, orig, sai, tmp = [os.path.abspath(x) for x in sys.argv[1:5]]; FOTOS = 'fotos' in sys.argv[5:]; aqui = os.path.dirname(os.path.abspath(__file__)); os.makedirs(tmp, exist_ok=True)
JSC = '/System/Library/Frameworks/JavaScriptCore.framework/Versions/Current/Helpers/jsc'
J = [(j, v[0]) for j, v in json.load(open(lig)).items() if v[0]]; N = sorted({c for _, c in J}); cod = os.path.getmtime(aqui + '/capa.js')
def js(modo, dado, n):
    f = f'{tmp}/lista-{n}.json'; json.dump(dado, open(f, 'w'))
    r = subprocess.run([JSC, aqui + '/lote.js', '--', aqui, modo, f], capture_output=True, text=True)
    if r.returncode or 'rror' in r.stdout + r.stderr: sys.exit(r.stdout + r.stderr)
    return r.stdout.strip()
def lote(k):
    p = []; F = []
    for i in range(k, len(N), 12):
        o, s, b = f'{orig}/{N[i]}', f'{tmp}/{N[i]}.capa', f'{tmp}/{i}.bmp'
        if os.path.exists(s) and os.path.getmtime(s) > max(os.path.getmtime(o), cod): continue
        p.append((b, s)); F.append((o, b))
    if FOTOS:                                                      # fotos de tela: PNG de paleta, que o sips nao grava em BMP
        open(f'{tmp}/f-{k}.txt', 'w').write('\n'.join('\t'.join(x) for x in F)); subprocess.run([sys.executable, aqui + '/../fichas/foto.py', f'{tmp}/f-{k}.txt'], check=True)
    else:
        for o, b in F: subprocess.run(['sips', '-s', 'format', 'bmp', o, '--out', b], check=True, capture_output=True)
    if p: js('conv', p, k)
    for b, _ in p: os.remove(b)
with cf.ThreadPoolExecutor(12) as ex: list(ex.map(lote, range(12)))
n = {c: i for i, c in enumerate(N)}
print(js('monta', {'jogos': [(j, n[c]) for j, c in J], 'capas': [f'{tmp}/{c}.capa' for c in N], 'saida': sai}, 'm'))
