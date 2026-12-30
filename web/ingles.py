"""Cria o site em ingles (docs/en) a partir do site em portugues. Uso: ingles.py [falta]   (falta: so mostra os textos sem traducao)
As traducoes ficam em web/ingles.txt: uma linha "= portugues" e, na seguinte, o ingles. Texto novo ou mudado no site, sem traducao, para tudo com erro.
Nos textos, <1>...</1> e uma marca com atributos (link, por exemplo), na ordem em que aparece. Nunca mexer em docs/en a mao."""
import re, sys, json, html, pathlib
P = pathlib.Path(__file__).resolve().parent.parent; D = P / 'docs'; E = D / 'en'
T = {}; usados = set(); falta = []
def carrega():
    k = None
    for l in open(P / 'web/ingles.txt', encoding='utf-8').read().split('\n'):
        if l.startswith('= '): k = l[2:]; assert k not in T, 'repetido: ' + k
        elif k is not None: T[k] = l; k = None
def tr(s):
    m = re.match(r'(\s*)(.*?)(\s*)$', s, re.S); a, t, z = m.groups()
    if s not in SOLTAS and not re.search(r'[A-Za-zÀ-ú]{2}', re.sub(r'<[^>]*>', '', t)) or t in IGUAIS: return s
    if t not in T:
        if t not in falta: falta.append(t)
        return s
    usados.add(t); return a + T[t] + z
IGUAIS = {'II', 'SELECT', 'RUN', 'microSD', 'TURBO-ED', 'TURBO-ED v2.5', 'OS Version', 'Firm. Version', 'Assembly Date', '31.07.2012', 'PCE Plus', 'Turbo', 'GitHub', 'PCE-PLUS', 'Save state', 'Menu', 'Site', 'v1.02'}
# ---- paginas
DENTRO = {'b', 'a', 'code', 'span', 'br', 'i'}; ATR = ('alt', 'title', 'aria-label', 'placeholder', 'data-alt', 'data-assunto', 'data-campo')
def atributos(t): return re.sub(r'(?<= )(%s)="([^"]+)"' % '|'.join(ATR), lambda m: '%s="%s"' % (m[1], tr(m[2])), t)
def bloco(pedacos):                                                     # um trecho de texto com marcas simples dentro
    s = ''.join(pedacos)
    if not re.sub(r'<[^>]*>', '', s).strip(): return ''.join(atributos(p) if p[:1] == '<' else p for p in pedacos)
    g, o, pilha = [], '', []
    ini, fim = [], []
    p = list(pedacos)
    while p and (p[0][:1] == '<' or not p[0].strip()):                   # marcas que envolvem tudo ficam de fora
        ini.append(p.pop(0))
    while p and (p[-1][:1] == '<' or not p[-1].strip()): fim.insert(0, p.pop())
    ab = 0                                                               # se a marca de fora fecha no meio, volta para dentro
    dep = []
    for x in p:
        if x[:2] == '</':
            if dep: dep.pop()
            else: ab += 1
        elif x[:1] == '<' and not x.startswith('<br'): dep.append(x)
    for _ in range(ab):
        while ini:
            y = ini.pop(); p.insert(0, y)
            if y[:1] == '<' and y[1] != '/': break
    for _ in dep:
        while fim:
            y = fim.pop(0); p.append(y)
            if y[:2] == '</': break
    for x in p:
        if x[:2] == '</': k = pilha.pop(); o += '</%s>' % k
        elif x[:1] == '<':
            n = re.match(r'<([a-z0-9]+)', x)[1]
            if ' ' in x: g.append(atributos(x)); k = str(len(g))
            else: k = n
            if n != 'br': pilha.append(k)
            o += '<%s>' % k
        else: o += x
    nomes = [re.match(r'<([a-z0-9]+)', x)[1] for x in g]; o = tr(o)
    for i, x in enumerate(g):
        if x and '<%d>' % (i + 1) in o: o = o.replace('<%d>' % (i + 1), x).replace('</%d>' % (i + 1), '</%s>' % nomes[i])
        else: raise SystemExit('falta a marca %d em: %s' % (i + 1, o))
    return ''.join(atributos(x) for x in ini) + o + ''.join(fim)
def pagina(h):
    cab, corpo = h.split('<body', 1); cab = re.sub(r'(<title>)(.*?)(</title>)', lambda m: m[1] + tr(m[2]) + m[3], cab); cab = re.sub(r'(name="description" content=")(.*?)"', lambda m: m[1] + tr(m[2]) + '"', cab)
    o, junto = [], []; svg = False
    for x in re.split(r'(<[^>]+>)', '<body' + corpo):
        if not x: continue
        n = re.match(r'</?([a-z0-9]+)', x); n = n and n[1]
        if x[:1] != '<' and not svg or n in DENTRO and not svg and 'class="cs' not in x: junto.append(x); continue
        if junto: o.append(bloco(junto)); junto = []
        if n == 'svg': svg = x[1] != '/'
        o.append(atributos(x) if x[:1] == '<' else x)
    return cab + ''.join(o) + (bloco(junto) if junto else '')
# ---- programas: traduz so o que esta entre aspas simples
def programa(js):
    def f(m):
        s = m[1]
        if not frase(s): return m[0]
        return "'" + tr(s).replace("'", '’') + "'"
    return '\n'.join(re.sub(r"'((?:[^'\\\n]|\\.)*)'", f, l) if not l.lstrip().startswith(('//', '/*')) else l for l in js.split('\n'))
def frase(s): return s in SOLTAS or not re.search(r'^!?[A-Z0-9 ]+\.(DAT|PCE)$|github\.io', s) and (bool(re.search(r'[À-úº“”]', s)) or bool(re.search(r'(^| )[A-Za-z]{2,}[ ,.:]+[a-zA-Z]', s)) and not re.search(r'[<=\[#{]|^[a-z-]+$|px|translate|use strict', s))
SOLTAS = {' e ', 'sim.', ' jogo', ' jogos', 'Parar', 'Parando...', 'Copiando...', 'Gravando...', 'Gravando ', 'Preparando...', 'Procurando...', 'Continuar', 'Concluir', 'Agora', 'Todas', 'Pausar', 'Tocar', 'ligados', 'desligados', 'sem capa', 'com capa', 'com ficha', ' de ', 'O arquivo ', 'Menu: ', 'erro', 'nos arquivos', 'incluir.', 'copiar.', 'passo 1', 'Pronto', 'Atualizar para a v', 'Atualizar o instalador', 'Instalador', ' preparado', 'do anterior', 'da v', ' para a v', 'Tema: ', 'Capas em ', 'Mostrar mais (', 'iPhone ou iPad', '. Novidade: '}
# ---- diferencas do ingles que nao sao so texto
def troca(t, *L):
    for a, b in L: assert t.count(a) == 1, (t.count(a), a); t = t.replace(a, b)
    return t
def caminhos(h, pasta):                                                # o que nao existe em docs/en vem do site em portugues, uma pasta acima
    def f(m):
        u = m[2]
        if re.match(r'[a-z]+:|#', u): return m[0]
        c = (pasta / u.split('#')[0].split('?')[0]).resolve()
        return m[0] if c.exists() or c.name == 'index.html' else '%s="../%s"' % (m[1], u)
    return re.sub(r'\b(href|src)="([^"]+)"', f, h)
U = 'https://ftbraian.github.io/PCE-Plus/'
def html_en(f):
    ajuda = f != 'index.html'; h = (D / f).read_text(encoding='utf-8'); h = re.sub(r'\n  <a class="lingua"[^\n]*', '', h)
    h = pagina(h); h = troca(h, ('<html lang="pt-BR">', '<html lang="en">')).replace('deed.pt-br', 'deed.en').replace('ajuda/index.html', 'help/index.html').replace("'", '’')
    h = re.sub(r'(\n  <a class="versao"[^\n]*)', lambda m: m[1] + '\n  <a class="lingua" href="%s" lang="pt-BR" hreflang="pt-BR" title="Versão em português" aria-label="Versão em português">PT</a>' % ('../../ajuda/index.html' if ajuda else '../index.html'), h)
    if not ajuda: h = troca(h, ('value="Noite"', 'value="Night"'), ('<b>Menu sounds on</b></span></label>', '<b>Menu sounds on</b></span></label><label class="marca"><input type="checkbox" id="ingles" checked><span><b>Menu in English</b></span></label>'))
    d = E / ('help' if ajuda else '.'); d.mkdir(parents=True, exist_ok=True)
    return d / 'index.html', h, d
def js_en(n):
    s = programa((D / 'site' / n).read_text(encoding='utf-8'))
    if n == 'app.js':
        sem = json.loads((D / 'dados/estados.json').read_text(encoding='utf-8'))['sem']; sem = {x: tr(x).replace("'", '’') for x in sorted(set(sem.values()))}
        s = troca(s, ("/g, '.')", "/g, ',')"), ("fetch('dados/' + n", "fetch((n === 'versoes' ? 'dados/' : '../dados/') + n"), ("'site/oficina.js'", "'../site/oficina.js'"), ("'versoes/PCEPLUS-v'", "'../versoes/PCEPLUS-v'"), ("'pt-BR'", "'en-US'"),
            ("'no, ' + E.sem[j.crc]", "'no, ' + SEM[E.sem[j.crc]]"), ("  var tab = {};", "  var tab = {}, SEM = " + json.dumps(sem, ensure_ascii=False) + ";\n  function vazio() { return Nucleo.mudaAjustes(Nucleo.dadosVazio(), 0, true, 2); }   // arquivo novo: menu em ingles"),
            ("String(e && e.message || '')", "String(e && e.message || '').replace('jogos demais', 'too many games')"),
            ("PASTA + 'DADOS.DAT', Nucleo.dadosVazio())", "PASTA + 'DADOS.DAT', vazio())"), ("W('DADOS.DAT', Nucleo.dadosVazio())", "W('DADOS.DAT', vazio())"), ("dadosDoCartao() || Nucleo.dadosVazio()", "dadosDoCartao() || vazio()"),
            ("Nucleo.ajustes(d) : { tema: 0, sons: true };", "Nucleo.ajustes(d) : { tema: 0, sons: true, idioma: 2 };"), ("$('#sons').checked = a.sons;", "$('#sons').checked = a.sons; $('#ingles').checked = a.idioma === 2;"),
            ("s = $('#sons').checked,", "s = $('#sons').checked, g = $('#ingles').checked,"), ("a.sons !== s ||", "a.sons !== s || (a.idioma === 2) !== g ||"), ("Nucleo.mudaAjustes(d, t, s)", "Nucleo.mudaAjustes(d, t, s, g ? 2 : 1)"), ("(s ? 'on' : 'off');", "(s ? 'on' : 'off') + ', menu in ' + (g ? 'English' : 'Portuguese');"))
    if n == 'tocador.js': s = troca(s, ("CIMA: 'cima', BAIXO: 'baixo', LADO: 'lado'", "CIMA: 'up', BAIXO: 'down', LADO: 'left/right'"), ("(seg ? 'segure ' : '')", "(seg ? 'hold ' : '')"))
    return '// Criado por web/ingles.py a partir de docs/site/%s. Nao mexer aqui.\n' % n + s
def faz():
    carrega(); S = {}
    v = json.loads((D / 'dados/versoes.json').read_text(encoding='utf-8'))
    for x in v['versoes']: x['novo'] = tr(x['novo']).replace("'", '’')
    v['instalador']['arquivo'] = '../' + v['instalador']['arquivo']; S[E / 'dados/versoes.json'] = json.dumps(v, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
    for n in ('app.js', 'reportar.js', 'ajuda.js', 'topo.js', 'tocador.js'): S[E / 'site' / n] = js_en(n)
    H = [html_en(f) for f in ('index.html', 'ajuda/index.html')]
    if falta: print('\n'.join('SEM TRADUCAO: ' + x for x in falta)); sys.exit(1)
    for p, t in S.items(): p.parent.mkdir(parents=True, exist_ok=True); p.write_text(t, encoding='utf-8')
    for p, h, d in H: p.write_text('', encoding='utf-8')
    for p, h, d in H: p.write_text(caminhos(h, d), encoding='utf-8')
    sobra = [k for k in T if k not in usados]; print('site em ingles criado;', len(usados), 'textos;', 'sem uso: %s' % sobra if sobra else 'nenhuma traducao sobrando')
if __name__ == '__main__': faz()
