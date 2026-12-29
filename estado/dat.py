"""Monta o ESTADOS.DAT e o SALVOS.DAT vazio. Uso: dat.py <aprovados.json> <pceas> <pastas dos jogos, com virgula> <vagas.json> <ESTADOS.DAT> [SALVOS.DAT ou - [SALVOS2.DAT]]
Setor 0: "PCE-PLUS ESTADO3", setores da lista (1), 0, jogos (2). Lista como a do TRAPACAS.DAT: codigo do nome (4), setor (2), quantas versoes com esse nome (fichas seguidas; se a ultima e vazia, ha versao sem save state), 0; em ordem.
Jogo, 11 setores: ficha (codigo do nome 4, versao 2, lugar do desvio 2, 0, 0, interrupcao 2, somas 2+2, vaga 2, espaco livre 2, codigo do dono da vaga 4; em 32 as pecas do desvio: 18 bytes a primeira, 7 a segunda, tamanho da primeira, e o trecho da segunda para o menu: origem ($3312), lugar, tamanho) e a rotina pronta (10 setores: $4000 a $4BFF e $4E00 a $55FF).
vagas.json guarda a vaga de cada jogo, pelo codigo do nome do dono: so cresce, nunca muda, para um ponto guardado nunca cair em outro jogo.
O mesmo jogo (mesmo conteudo) com outro nome usa a vaga do dono; donos.json, ao lado, guarda o dono de cada conteudo e tambem so cresce.
SALVOS.DAT: 384 vagas de 384 setores, cada uma com a marca. SALVOS2.DAT: igual, com as vagas 384 em diante (o menu conta pelo tamanho; aumentar so no fim, sem mexer no que existe). NUNCA substituir um que ja exista no cartao."""
import sys, json, zlib, struct, pathlib
sys.dont_write_bytecode = True; aqui = pathlib.Path(__file__).resolve().parent; sys.path[:0] = [str(aqui), str(aqui.parent / 'trapacas')]
VAGAS = 768; V2 = 384
def salvos(p, n=VAGAS - V2):
    with open(p, 'xb') as f:
        for i in range(n): f.write(b'PCE-PLUS SALVO 1'.ljust(384 * 512, b'\0'))
def pecas(x, d):
    import importlib.util as u; sp = u.spec_from_file_location('eavaliar', aqui / 'avaliar.py'); AV = u.module_from_spec(sp); sp.loader.exec_module(AV); b = AV.banco(d); P = [(p, bytes.fromhex(h)) for p, h in x['pecas']] if 'pecas' in x else [(x['espaco'][0], AV.desvio(b) + b'\x4c' + struct.pack('<H', x['vetor']))]; assert P[0][0] == x['espaco'][0] and P[0][1][5] in (b, 0x4c) or len(P) == 2
    p, c = P[1] if len(P) > 1 else (0, b''); assert p % 512 + len(c) <= 512; r = P[0][1].ljust(18, b'\xff') + c.ljust(7, b'\0') + struct.pack('<BHHH', len(P[0][1]), 0x3312, p, len(c)); assert len(r) == 32; return r
def monta(ap, arquivos, mot, vagas, donos):
    import gerar as T; import importlib.util as u; sp = u.spec_from_file_location('egerar', aqui / 'gerar.py'); E = u.module_from_spec(sp); sp.loader.exec_module(E)
    A = {x['crc']: x for x in ap}; J = {}
    for n, d in arquivos:
        d = d[len(d) % 8192:]; c = '%08X' % zlib.crc32(d); J.setdefault(T.nome(n), {}).setdefault(c, (d, n))
    for v in J.values():                                                                              # comeco igual e mesma receita: uma ficha (e uma vaga) serve as duas; vale a primeira pasta
        U = {}
        for c in list(v):
            z = T.somas(v[c][0][:8192]); g = lambda c: c in A and [A[c].get(q) for q in ('espaco', 'vetor', 'pecas', 'calma', 'entrada')]
            if z in U: assert g(c) == g(U[z]) or len(v) == 1, ('versoes iguais no comeco e receita diferente', v[c][1]); del v[c]
            else: U[z] = c
    L = sorted(k for k, v in J.items() if any(c in A for c in v)); ni = max(1, -(-len(L) // 64)); idx = b''; corpo = b''; N = []
    for k in sorted(L, key=lambda k: '%08X' % k not in vagas):                                          # quem ja tem vaga e o dono
        for c in J[k]:
            if c in A and c not in donos: donos[c] = '%08X' % k if '%08X' % k not in donos.values() else c     # mesmo nome, outra versao: outra vaga, com o CRC32 dela por codigo
    for k in L:
        s = 1 + ni + len(corpo) // 512; m0 = 0
        for c, (d, n) in J[k].items():
            if c not in A: continue
            x = A[c]; dn = donos[c]; v = vagas.setdefault(dn, len(vagas)); assert v < VAGAS; m0 += 1; N.append(n)
            f = struct.pack('<IHHBBH', k, zlib.crc32(json.dumps(x['regras']).encode()) & 65535, x['espaco'][0], 0, 0, x['vetor']) + T.somas(d[:8192])
            m = bytearray(mot); x.get('calma') and E.calma(m); m[0x30:0x40] = struct.pack('<I', int(dn, 16)) + f[4:]; r = E.codigo(x['regras']); assert len(r) <= 512; m[0xa00:0xa00 + len(r)] = r; E.tela(m, x['regras'])
            if x.get('entrada'): import entrada as EN; EN.poe(m, len(r), d, x['vetor'])   # jogo sem espaco livre: ver entrada.py
            gr = len(d) > 512 << 10                                              # jogo grande: o menu ate a v1.01 poria a rotina em cima dele; com a vaga $FFFF, ele diz que nao tem save state. A de verdade vai em 24
            corpo += (f + struct.pack('<HHIH', 0xffff if gr else v, 18 if 'pecas' in x else x['espaco'][1], int(dn, 16), v if gr else 0)).ljust(32, b'\0') + pecas(x, d) + bytes(448) + m[:0xc00] + m[0xe00:]
        if m0 < len(J[k]): m0 += 1; corpo += bytes(512)                                                    # ha versao com este nome sem save state: a ultima ficha e vazia
        idx += struct.pack('<IHBB', k, s, m0, 0)
    return b'PCE-PLUS ESTADO3' + (bytes([ni, 0]) + struct.pack('<H', len(L))).ljust(496, b'\0') + idx.ljust(ni * 512, b'\xff') + corpo, N
if __name__ == '__main__':
    import importlib.util as u; sp = u.spec_from_file_location('egerar', aqui / 'gerar.py'); E = u.module_from_spec(sp); sp.loader.exec_module(E)
    vp = pathlib.Path(sys.argv[4]); V = json.load(open(vp)) if vp.exists() else {}; dp = vp.with_name('donos.json'); D = json.load(open(dp)) if dp.exists() else {}
    A = [(p.name[:-4], p.read_bytes()) for r in sys.argv[3].split(',') for p in sorted(pathlib.Path(r).rglob('*')) if p.suffix.lower() == '.pce' and p.name[0] != '.']
    d, L = monta(json.load(open(sys.argv[1])), A, bytes(E.motor(sys.argv[2])), V, D); open(sys.argv[5], 'wb').write(d); json.dump(V, open(vp, 'w'), indent=0); json.dump(D, open(dp, 'w'), indent=0); print(len(L), 'jogos', len(d), 'bytes')
    if len(sys.argv) > 6 and sys.argv[6] != '-': salvos(sys.argv[6])
    if len(sys.argv) > 7: salvos(sys.argv[7], V2)
