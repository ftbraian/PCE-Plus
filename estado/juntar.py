"""Junta aos aprovados as versoes fora do catalogo. Uso: juntar.py <aprovados.json das provas novas, separados por virgula> <aprovados.json> <pastas dos jogos, separadas por virgula> <novo aprovados.json>
Ficam de fora: programas de demonstracao (PD); System Card; Victory Run e Populous, como nos originais; Bikkuriman World, que deixa os registradores desligados
em parte das interrupcoes: a leitura dos botoes escreve num endereco do jogo (nao provado no cartucho)."""
import json, sys, pathlib, zlib, collections
F = [x for a in sys.argv[1].split(",") for x in json.load(open(a))]; O = [x for x in json.load(open(sys.argv[2])) if not x.get('fora')]; PS = sys.argv[3].split(','); W = collections.defaultdict(list)
for p in (q for r in PS for q in pathlib.Path(r).rglob('*.pce')):
    d = p.read_bytes(); W['%08X' % zlib.crc32(d[len(d) % 8192:])].append(p)
J = [dict(x, fora=1) for x in F if not all('PCE PD' in str(p) or '(PD)' in p.name for p in W[x['crc']]) and not any(n in x['nome'] for n in ('Victory Run', 'Populous', 'Bikkuriman World', 'CD-ROM System', 'CD-ROM2 System'))]
json.dump(O + J, open(sys.argv[4], 'w')); print(len(O), '+', len(J), '=', len(O + J))
