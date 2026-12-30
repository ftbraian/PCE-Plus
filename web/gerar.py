"""Monta as tabelas do site em docs/dados e docs/versoes. Uso: python3 web/gerar.py <pceas>
Nada de jogo sai daqui: so CRC32, somas, enderecos, nomes e a nossa rotina. Os jogos das pastas locais servem apenas para calcular as somas."""
import sys, json, zlib, base64, struct, pathlib, re, importlib.util, unicodedata
sys.dont_write_bytecode = True; P = pathlib.Path(__file__).resolve().parent.parent; sys.path[:0] = [str(P / 'trapacas')]
def mod(n, f): s = importlib.util.spec_from_file_location(n, P / f); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); return m
T = mod('gerar', 'trapacas/gerar.py'); sys.modules['gerar'] = T
E = mod('egerar', 'estado/gerar.py'); D = mod('edat', 'estado/dat.py'); F = mod('fgerar', 'fichas/gerar.py')
b64 = lambda b: base64.b64encode(b).decode(); O = P / 'docs/dados'; PASTAS = ['original', 'colecao/FULSET 01', 'colecao/FULSET 02', 'colecao/FULLSET 03']
def grava(n, x): (O / n).write_text(json.dumps(x, ensure_ascii=False, separators=(',', ':'), sort_keys=True), encoding='utf-8'); print(n, (O / n).stat().st_size)
A = [(p.name[:-4], p.read_bytes()) for r in PASTAS for p in sorted((P / r).rglob('*')) if p.suffix.lower() == '.pce' and p.name[0] != '.']
porcrc = {}
for n, d in A: d = d[len(d) % 8192:]; porcrc.setdefault('%08X' % zlib.crc32(d), (n, d))
# save state: a rotina e, para cada jogo, a ficha e o que muda na rotina
ap = json.load(open(P / 'estado/aprovados.json')); V = json.load(open(P / 'estado/vagas.json')); DN = json.load(open(P / 'estado/donos.json')); nv, nd = len(V), len(DN); EN = {}
mot = bytes(E.motor(sys.argv[1])); base = mot[:0xc00] + mot[0xe00:]; J = {}
for x in ap:
    c = x['crc']; en = x.get('entrada'); x = {k: v for k, v in x.items() if k != 'entrada'}; r, _ = D.monta([x], [porcrc[c]], mot, V, DN); r = r[1024:]; assert len(r) == 5632, c; h, m = r[4:64], r[512:]; o = b''; i = 0
    while i < len(m):
        if m[i] == base[i]: i += 1; continue
        j = i
        while j < len(m) and any(m[k] != base[k] for k in range(j, min(j + 5, len(m)))): j += 1
        o += struct.pack('<HH', i, j - i) + m[i:j]; i = j
    if en: EN[c] = [b64(h + o), len(E.codigo(x['regras']))]              # o pedaco que leva instrucoes do jogo nao sai daqui: o site o faz com o arquivo da pessoa
    else: J[c] = b64(h + o)
assert (nv, nd) == (len(V), len(DN)), 'vaga nova: rode antes o estado/dat.py'
K = json.load(open(P / 'estado/compatibilidade.json'))
grava('estados.json', {'rotina': b64(base), 'jogos': J, 'entrada': EN, 'sem': {c: k.get('explicacao', '') for c, k in K.items() if k['situacao'] != 'sim'}})
# trapacas: fichas prontas, sem o codigo do nome
R = {}
for g in json.load(open(P / 'trapacas/acervo.json')).values():
    if g['crc'] not in porcrc: print('sem somas:', g['crc']); continue
    d = porcrc[g['crc']][1]; a, n = T.jogo(0, g, d); b, _ = T.jogo(0, g, d, 1); R[g['crc']] = [n, b64(a), b64(b)]
grava('trapacas.json', R)
# fichas: pela versao exata e pelo nome no acervo
C, N = F.le(str(P / 'fichas/dados')); L = []; ix = {}
def pos(y):
    if not F.ficha(y): return None
    f = b64(F.ficha(y)) + ' ' + b64(F.ficha(y, 1))
    if f not in ix: ix[f] = len(L); L.append(f)
    return ix[f]
f2 = lambda M: {k: v for k, v in ((k, pos(y)) for k, y in M.items()) if v is not None}
nomes = {}
for f in ('releaseyear', 'genre', 'maxusers', 'developer', 'publisher'):
    for b in re.split(r'\ngame \(', open(P / f'fichas/dados/m-{f}.dat', encoding='utf-8').read())[1:]:
        c = re.search(r'crc ([0-9A-Fa-f]{8})', b); n = re.search(r'comment "([^"]+)"', b)
        if c and n: nomes[c[1].upper()] = n[1]
grava('fichas.json', {'fichas': L, 'crc': f2(C), 'nome': f2(N), 'nomes': nomes})
t = [x['path'] for x in json.load(open(P / 'capas/acervo.json'))['tree']]; g = lambda p: [x[len(p):] for x in t if x.startswith(p)]
grava('acervo.json', {'capas': g('Named_Boxarts/'), 'fotos': g('Named_Snaps/'), 'outro': [[k, v] for k, v in mod('nomes', 'capas/nomes.py').__dict__['OUTRO']]})
# versoes do menu que usam estes arquivos; a primeira e a atual
VS = [('1.02', 'Save state e menu dentro do jogo em mais 46 jogos, como Raiden, Neutopia II e Salamander.'), ('1.01', 'A ficha avisa quando o jogo não tem save state nem menu dentro do jogo.'), ('1.00', 'Primeira versão pública, com tudo o que as anteriores trouxeram.'), ('0.23', 'Cor nova: um vermelho mais fiel nos temas PCE Plus e Noite.'), ('0.22', 'Tela “Como usar”, com seis páginas de ajuda.'), ('0.21', 'Sons no menu e correção do jogo Tower of Druaga.'), ('0.20', 'Escolha entre português e inglês.')]; S = []
for v, t in VS: b = (P / f'saida/PCEPLUS-v{v}.pce').read_bytes(); (P / f'docs/versoes/PCEPLUS-v{v}.pce').write_bytes(b); S.append({'v': v, 'novo': t, 'crc': '%08X' % zlib.crc32(b), 'tamanho': len(b)})
ant = {'%08X' % zlib.crc32(p.read_bytes()): p.stem.split('-v')[1] for p in (P / 'saida').glob('PCEPLUS-v*.pce')}
ins = (P / 'saida/INSTALAR-5.pce').read_bytes(); assert b'v1.02' in ins; (P / 'docs/versoes/INSTALAR-v1.02.pce').write_bytes(ins)   # leva o menu para dentro do cartucho
grava('versoes.json', {'versoes': S, 'antigas': ant, 'instalador': {'v': '1.02', 'arquivo': 'versoes/INSTALAR-v1.02.pce', 'crc': '%08X' % zlib.crc32(ins)}})
for f in ('index.html', 'ajuda/index.html'):                          # a versao no topo das paginas
    p = P / 'docs' / f; h, n = re.subn(r'(<a class="versao"[^>]*>)v[0-9.]+<', r'\g<1>v' + VS[0][0] + '<', p.read_text(encoding='utf-8')); assert n == 1; p.write_text(h, encoding='utf-8')
mod('ingles', 'web/ingles.py').faz()                                      # o site em ingles sai do em portugues; novidade nova precisa de traducao em web/ingles.txt
