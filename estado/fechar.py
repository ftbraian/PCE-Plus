"""Fecha a lista de save state: junta as provas, separa quem entra e escreve os arquivos do menu, do site e as listas para ler.
Uso: fechar.py <prova geral.json> <prova so com controle comum.json> <pastas dos jogos, separadas por virgula> <aprovados.json> <compatibilidade.json> <com.txt> <sem.txt>
compatibilidade.json (para o site): CRC32 do jogo (sem cabecalho) -> nome, tamanho, situacao "sim" / "sim, com ressalva" / "nao", e a explicacao. Nao leva pedaco de jogo."""
import json, sys, pathlib, zlib, collections
ger, com, pastas, sap, scp, tcom, tsem = sys.argv[1:8]
A = {x['crc']: x for x in json.load(open(ger))}; C = {x['crc']: x for x in json.load(open(com))}
RISCO = {'Populous': 'usa memória própria no mesmo lugar da nossa rotina', 'Victory Run': 'usa memória própria no mesmo lugar da nossa rotina', 'Bikkuriman World': 'desliga os controles do console em parte do tempo'}
OLHO = ('TV Sports Hockey (U)', 'Nekketsu Koukou Dodgeball Bu PC Soccer Hen', 'Space Harrier', 'Veigues')   # conferidos por foto: a cena que volta e a mesma; muda so o sorteio ou a troca de tela
PARTE = {'Davis Cup Tennis (U)': 'em algumas telas não guarda'}
VOLTA = {'Super Volley Ball': 'não volta certo', 'Break In': 'não volta certo', 'F-1 Pilot': 'não volta certo', 'Impossamole': 'em muitas telas não guarda', 'SideArms - Hyper Dyne (USA)': 'pode travar'}
MAL = {'sem espaco': 'sem espaço no jogo para a nossa rotina', 'nao roda': 'não abre no simulador, então não dá para provar', 'poucos avisos': 'o jogo não avisa a cada quadro como os outros'}
def bom(x):
    v = x.get('voltas') or []; return bool(v) and all(y[2] == [149, 1] for y in v) and all(max(y[4][:2]) <= .02 for y in v) and max(max(y[5]) for y in v) > 3
D = {}
for r in pastas.split(','):
    for p in sorted(pathlib.Path(r).rglob('*.pce')):
        if p.name[0] == '.': continue
        d = p.read_bytes(); d = d[len(d) % 8192:]; D.setdefault('%08X' % zlib.crc32(d), (p.name[:-4], len(d), p))
def achar(t, n): return next((v for k, v in t.items() if n.startswith(k)), None)
ap = []; T = {}
for h, (n, tam, p) in D.items():
    if h not in A and ('PCE PD' in str(p) or '(PD)' in p.name or 'System Card' in n or 'CD-ROM' in n or 'Sounds' in str(p)): continue
    x, c = A.get(h), C.get(h); s = ex = None
    if tam > 512 << 10: s, ex = 'nao', 'jogo com mais de 512 KB (ainda não avaliado)'
    elif not x: s, ex = 'nao', 'ainda não avaliado'
    elif achar(RISCO, n): s, ex = 'nao', achar(RISCO, n)
    elif 'voltas' not in x: s, ex = 'nao', achar(MAL, x['mal']) or x['mal']
    elif bom(x): s, u = 'sim', x
    elif c and bom(c):
        s, u = 'sim', c
        if any(y[2] != [149, 1] for y in x['voltas']) and not achar({'Power Drift': 1}, n): s, ex = 'sim, com ressalva', 'use o controle no modo comum, de 2 botões: o próprio jogo não aceita o modo de 6'
    elif achar(PARTE, n): s, ex, u = 'sim, com ressalva', achar(PARTE, n), c or x
    elif c and any(n.startswith(o) for o in OLHO) and all(y[2] == [149, 1] for y in c['voltas']): s, u = 'sim', dict(c, foto=1)
    else: s, ex = 'nao', achar(VOLTA, n) or 'não volta certo'
    T[h] = {'nome': n, 'tamanho': tam, 'situacao': s, **({'explicacao': ex} if ex else {})}
    if s != 'nao': ap.append({**{k: v for k, v in u.items() if k not in ('voltas', 'rapido', 's')}, 'nome': n, **({'ressalva': ex} if ex else {})})
json.dump(ap, open(sap, 'w'), ensure_ascii=False); json.dump(dict(sorted(T.items(), key=lambda k: k[1]['nome'].lower())), open(scp, 'w'), ensure_ascii=False, indent=0)
S = sorted((v for v in T.values() if v['situacao'] != 'nao'), key=lambda v: v['nome'].lower()); N = collections.defaultdict(list)
for v in T.values():
    if v['situacao'] == 'nao': N[v['explicacao']].append(v['nome'])
open(tcom, 'w').write(f'Jogos com save state: {len(S)}. Provados no simulador, um a um.\n\n' + ''.join(f"  {v['nome']}" + (f"   [{v['explicacao']}]" if 'explicacao' in v else '') + '\n' for v in S))
open(tsem, 'w').write(f'Jogos ainda sem save state: {sum(map(len, N.values()))} (com save state: {len(S)}). Não inclui programas caseiros, músicas nem System Card.\n' + ''.join(f'\n{k[0].upper() + k[1:]} ({len(L)})\n' + ''.join(f'  {n}\n' for n in sorted(L, key=str.lower)) for k, L in sorted(N.items(), key=lambda z: -len(z[1]))))
print(len(T), 'jogos; com', len(S), '; sem', {k: len(L) for k, L in N.items()})
