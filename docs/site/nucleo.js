/* Nucleo do site: so contas, sem tela e sem cartao. Monta os arquivos do menu a partir dos jogos da pessoa.
   Precisa de capa.js antes (chave, crc32 do nome, monta). Roda tambem no jsc, para as provas (web/provar.py). */
var Nucleo = (function () {
  'use strict';
  var TC = []; (function () { for (var k = 0; k < 8; k++) TC.push(new Uint32Array(256)); for (var i = 0; i < 256; i++) { var c = i; for (var j = 0; j < 8; j++) c = c & 1 ? c >>> 1 ^ 0xedb88320 : c >>> 1; TC[0][i] = c; } for (i = 0; i < 256; i++) for (k = 1; k < 8; k++) TC[k][i] = TC[k - 1][i] >>> 8 ^ TC[0][TC[k - 1][i] & 255]; })();
  function crc(b, antes) {                                                         // antes: soma dos pedacos anteriores
    var c = ~(antes || 0), i = 0, n = b.length - 7, a = TC;
    for (; i < n; i += 8) { c ^= b[i] | b[i + 1] << 8 | b[i + 2] << 16 | b[i + 3] << 24; c = a[7][c & 255] ^ a[6][c >>> 8 & 255] ^ a[5][c >>> 16 & 255] ^ a[4][c >>> 24] ^ a[3][b[i + 4]] ^ a[2][b[i + 5]] ^ a[1][b[i + 6]] ^ a[0][b[i + 7]]; }
    for (; i < b.length; i++) c = c >>> 8 ^ a[0][(c ^ b[i]) & 255];
    return ~c >>> 0;
  }
  function hex8(n) { return (n >>> 0).toString(16).toUpperCase().padStart(8, '0'); }
  var LT = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/', DE = new Uint8Array(128); for (var q = 0; q < 64; q++) DE[LT.charCodeAt(q)] = q;
  function de64(t) {
    var n = t.length * 3 / 4 - (t.slice(-2) === '==' ? 2 : t.slice(-1) === '=' ? 1 : 0), o = new Uint8Array(n), k = 0;
    for (var i = 0; i < t.length; i += 4) { var v = DE[t.charCodeAt(i)] << 18 | DE[t.charCodeAt(i + 1)] << 12 | DE[t.charCodeAt(i + 2)] << 6 | DE[t.charCodeAt(i + 3)]; if (k < n) o[k++] = v >> 16; if (k < n) o[k++] = v >> 8 & 255; if (k < n) o[k++] = v & 255; }
    return o;
  }
  /* o que o site precisa saber de um jogo: CRC32 sem o cabecalho de copiadora, tamanho, somas dos 8 primeiros KB e o comeco da rotina de video */
  function mede(b) {
    b = b.subarray(b.length % 8192); var x = 0, y = 0, n = Math.min(8192, b.length);
    for (var i = 0; i < n; i++) { x = x + b[i] & 65535; y = y + x & 65535; }
    var v = n === 8192 ? (b[0x1ff8] | b[0x1ff9] << 8) & 0x1fff : 0;
    return { crc: hex8(crc(b)), tam: b.length, soma: hex8((y << 16 | x) >>> 0), video: Array.from(b.subarray(v, Math.min(v + 24, n))) };
  }
  function codigo(nome) { return crc32(chave(nome)); }                          // nome do arquivo como o menu guarda (capa.js)
  function texto(s, o, t) { for (var i = 0; i < t.length; i++) s[o + i] = t.charCodeAt(i); }
  function junta(l) { var n = 0, o = 0; l.forEach(function (x) { n += x.length; }); var s = new Uint8Array(n); l.forEach(function (x) { s.set(x, o); o += x.length; }); return s; }
  /* arquivo com lista: setor 0 com a marca, lista em ordem de codigo, depois os corpos. itens: [codigo, corpo, contagem] */
  function lista(marca, itens, extra, fim) {
    itens.sort(function (a, b) { return a[0] - b[0]; });
    var ni = Math.max(1, Math.ceil(itens.length / 64)), c = new Uint8Array(512 * (1 + ni)), d = new DataView(c.buffer), s = 1 + ni; c.fill(255, 512);
    if (ni > 255) throw new Error('jogos demais');
    texto(c, 0, marca); c[16] = ni; d.setUint16(18, itens.length, true); if (extra) extra(d);
    itens.forEach(function (x, i) { if (s > 65535) throw new Error('jogos demais'); var o = 512 + i * 8; d.setUint32(o, x[0], true); d.setUint16(o + 4, s, true); d.setUint16(o + 6, x[2], true); s += x[1].length / 512; });
    return junta([c].concat(itens.map(function (x) { return x[1]; }), fim || []));
  }
  function porCodigo(jogos) { var m = new Map(); jogos.forEach(function (j) { var k = codigo(j.nome); if (!m.has(k)) m.set(k, []); m.get(k).push(j); }); return m; }

  function quantos(jogos, itens) { var s = new Set(itens.map(function (x) { return x[0]; })); return jogos.filter(function (j) { return s.has(codigo(j.nome)); }).length; }

  /* Jogo sem espaco livre para o desvio: ele ocupa o comeco da rotina de video, e as instrucoes que estavam ali rodam na saida da nossa rotina.
     O pedaco de saida e feito aqui, com os bytes do arquivo da pessoa. Igual a estado/entrada.py, que explica e confere antes o que nao pode */
  var TI = '- ix # - # z z z z - # - - a a a zr r iy iz # z zx zx z - ay - - a ax ax zr a ix - # z z z z - # - - a a a zr r iy iz - zx zx zx z - ay - - ax ax ax zr - ix - # r z z z - # - - a a a zr r iy iz # - zx zx z - ay - - - ax ax zr - ix - - z z z z - # - - a a a zr r iy iz b zx zx zx z - ay - - a ax ax zr r ix - x2 z z z z - # - - a a a zr r iy iz x3 zx zx zx z - ay - - a ax ax zr # ix # x2 z z z z - # - - a a a zr r iy iz x3 zx zx zx z - ay - - ax ax ax zr # ix - b z z z z - # - - a a a zr r iy iz b - zx zx z - ay - - - ax ax zr # ix - b z z z z - # - - a a a zr r iy iz b - zx zx z - ay - - - ax ax zr'.split(' ').slice(1), NI = { '-': 1, '#': 2, z: 2, zx: 2, ix: 2, iy: 2, iz: 2, r: 2, a: 3, ax: 3, ay: 3, zr: 3, b: 7, x2: 3, x3: 4 };
  function entrada(r, tam, v, vet) {                                              // r: a rotina do jogo; tam: tamanho das regras; v: comeco da rotina de video; vet: endereco dela
    var i = 0, c = [], R = [], k = 0, m = 0, j, b, n, w = function (x) { return [x & 255, x >> 8 & 255]; };
    while (i < 11) {
      b = v[i]; n = NI[TI[b]]; if (TI[b] === 'r' || TI[b] === 'zr') R.push([i + n - 1, vet + i + n + (v[i + n - 1] ^ 128) - 128]);
      if (b === 0x48 || b === 0xda || b === 0x5a || b === 8) k++; if (b === 0x68 || b === 0xfa || b === 0x7a || b === 0x28) k--; m = Math.max(m, k);
      for (j = 0; j < n; j++) c.push(v[i + j]); i += n;
    }
    c.push.apply(c, [0x4c].concat(w(vet + i))); R.forEach(function (x) { c[x[0]] = c.length - x[0] - 1; c.push.apply(c, [0x4c].concat(w(x[1]))); });
    var t = [0xfa, 0x68, 0x53, 4, 0x68].concat(c), g = Math.max(0, m - 5), L = t.length, o = [0xda, 0xa9, 0x21, 0x48, 0x48], a = 0x21; for (j = 0; j < g; j++) o.push(0x48);
    for (j = L - 1; j >= 0; j--) { if (t[j] !== a) o.push(0xa9, t[j]); o.push(0x48); a = t[j]; }
    o = o.concat([0xba, 0x8a, 0x9d], w(0x2101 + g + L), [0x18, 0x69, g + L, 0xaa, 0x9a, 0x60]); if (0xa00 + tam + o.length > 0xc00) throw new Error('regras e saida nao cabem');
    r.set(o, 0xa00 + tam); r.set(w(0x4a00 + tam), 7);
  }

  /* ESTADOS.DAT que ja esta no cartao: 'codigo|somas' -> vaga (jogo com mais de 512 KB: $FFFF, e a vaga de verdade mais adiante) */
  function leVagas(b) {
    var m = new Map(), i, j; if (!b || b.length < 1024 || b.length % 512) return m; for (i = 0; i < 15; i++) if (b[i] !== 'PCE-PLUS ESTADO'.charCodeAt(i)) return m;
    var d = new DataView(b.buffer, b.byteOffset, b.length), t = b[15] === 51 ? 5632 : 0, n = d.getUint16(18, true); if (!t || 512 + n * 8 > b.length) return m;
    for (i = 0; i < n; i++) { var o = 512 + i * 8, k = d.getUint32(o, true), s = d.getUint16(o + 4, true) * 512; for (j = 0; j < b[o + 6]; j++, s += t) if (s + 32 <= b.length && d.getUint32(s, true) === k) m.set(k + '|' + hex8(d.getUint32(s + 12, true)), d.getUint16(s + (d.getUint16(s + 16, true) === 65535 ? 24 : 16), true)); }
    return m;
  }
  /* ESTADOS.DAT. T = dados/estados.json */
  function estados(jogos, T0, antigo) {
    var T = { jogos: Object.assign({}, T0.jogos) }, base = de64(T0.rotina), itens = [], EN = T0.entrada || {}; Object.keys(EN).forEach(function (c) { T.jogos[c] = EN[c][0]; });
    function receita(c) { var h = de64(T.jogos[c]); return String(h.subarray(2, 8)) + '|' + String(h.subarray(28, 60)) + '|' + (c in EN); }
    function vaga(c) { var h = de64(T.jogos[c]); var v = h[12] | h[13] << 8; return v === 65535 ? h[20] | h[21] << 8 : v; }
    function melhor(j, v, x) { var a = vaga(j.crc), b = vaga(v.crc); return b === x ? false : a === x || a < b; }
    var ja = leVagas(antigo);
    porCodigo(jogos).forEach(function (l, k) {
      var vistos = new Map(), conflito = {}, usa = [], corpo = [];
      l.forEach(function (j) {
        if (usa.some(function (u) { return u.crc === j.crc; })) return;
        var v = vistos.get(j.soma), a = j.crc in T.jogos;
        if (v) { if (a !== (v.crc in T.jogos) || a && receita(j.crc) !== receita(v.crc)) conflito[j.soma] = 1; else if (a && melhor(j, v, ja.get(k + '|' + j.soma))) { usa[usa.indexOf(v)] = j; vistos.set(j.soma, j); } return; }
        // comeco igual: uma ficha serve as duas, se a receita e a mesma; senao, nenhuma. Vale a vaga que o cartao ja usa; sem ela, a mais antiga: a ordem das pastas nao pode mudar o lugar de um ponto guardado
        vistos.set(j.soma, j); usa.push(j);
      });
      usa.forEach(function (j) {
        if (!(j.crc in T.jogos) || conflito[j.soma]) return;
        var r = new Uint8Array(5632), h = de64(T.jogos[j.crc]), i = 60, d; new DataView(r.buffer).setUint32(0, k, true); r.set(h.subarray(0, 60), 4); r.set(base, 512);
        while (i < h.length) { d = h[i] | h[i + 1] << 8; var n = h[i + 2] | h[i + 3] << 8; r.set(h.subarray(i + 4, i + 4 + n), 512 + d); i += 4 + n; }
        if (j.crc in EN) entrada(r.subarray(512), EN[j.crc][1], j.video, r[10] | r[11] << 8);
        corpo.push(r);
      });
      if (!corpo.length) return;
      var m = corpo.length; if (m < usa.length) { m++; corpo.push(new Uint8Array(512)); }
      itens.push([k, junta(corpo), m]);
    });
    return { bytes: lista('PCE-PLUS ESTADO3', itens), jogos: quantos(jogos, itens) };
  }
  /* TRAPACAS.DAT. T = dados/trapacas.json. Nome repetido com conteudo diferente fica de fora: o menu nao saberia qual e */
  function trapacas(jogos, T) {
    var itens = [], ing = [];
    porCodigo(jogos).forEach(function (l, k) {
      if (!(l[0].crc in T) || l.some(function (j) { return j.crc !== l[0].crc; })) return;
      var t = T[l[0].crc], p = de64(t[1]), e = de64(t[2]); [p, e].forEach(function (b) { var d = new DataView(b.buffer); for (var o = 0; o < b.length; o += 512) d.setUint32(o, k, true); });
      itens.push([k, p, t[0]]); ing.push([k, e]);
    });
    ing.sort(function (a, b) { return a[0] - b[0]; }); var n = 0; itens.forEach(function (x) { n += x[1].length / 512; });
    return { bytes: lista('PCE-PLUS CODIGO1', itens, function (d) { d.setUint16(20, n, true); }, ing.map(function (x) { return x[1]; })), jogos: quantos(jogos, itens) };
  }
  /* FICHAS.DAT. T = dados/fichas.json; capaDe(jogo) = nome no acervo, ou nada */
  function fichas(jogos, T, capaDe) {
    var m = new Map();
    jogos.forEach(function (j) {
      var i = T.crc[j.crc], k = codigo(j.nome); if (i === undefined) { var c = capaDe(j); if (c) i = T.nome[c.slice(0, -4)]; }
      if (i === undefined || m.has(k)) return;
      var s = new Uint8Array(512), p = T.fichas[i].split(' '); new DataView(s.buffer).setUint32(0, k, true); s.set(de64(p[0]), 16); s.set(de64(p[1]), 272); m.set(k, s);
    });
    return { bytes: lista('PCE-PLUS FICHAS1', Array.from(m).map(function (x) { return [x[0], x[1], 1]; })), jogos: quantos(jogos, Array.from(m)) };
  }

  /* ---- nome do arquivo -> nome no acervo (igual a capas/nomes.py) ---- */
  var PARA = { the: 1, a: 1, and: 1, no: 1, of: 1 }, ROM = { i: '1', ii: '2', iii: '3', iv: '4', v: '5' };
  function limpo(n) {
    n = n.replace(/\.(pce|png)$/i, '').normalize('NFKD').replace(/[^\x00-\x7f]/g, '').toLowerCase();
    n = n.replace(/[\(\[].*$/, ' ').replace(/\bv\d+\.\d+\b/g, ' ').replace(/^(.*?), (the|a)\b/, '$2 $1').replace(/&/g, ' and ').replace(/'/g, '');
    return n.replace(/[^a-z0-9]+/g, ' ').split(' ').filter(function (p) { return p && !PARA[p]; });
  }
  function rom(x) { return Object.prototype.hasOwnProperty.call(ROM, x) ? ROM[x] : x; }
  function junto(p) { return p.map(rom).join(''); }
  function num(p) { return p.map(rom).filter(function (x) { return /^\d+$/.test(x); }).sort().join(); }
  function regiao(n) { return /\((J|Japan)\b/.test(n) ? 'J' : /\((U|USA)\b/.test(n) ? 'U' : ''; }
  function iguais(a, b) {                                                        // letras em comum, na ordem: maior trecho igual e depois os dois lados
    var t = 0, f = [[0, a.length, 0, b.length]];
    while (f.length) {
      var z = f.pop(), M = 0, I = 0, J = 0, an = {};
      for (var i = z[0]; i < z[1]; i++) { var at = {}; for (var j = z[2]; j < z[3]; j++) if (a[i] === b[j]) { var k = at[j] = (an[j - 1] || 0) + 1; if (k > M) { M = k; I = i - k + 1; J = j - k + 1; } } an = at; }
      if (M) { t += M; f.push([z[0], I, z[2], J], [I + M, z[1], J + M, z[3]]); }
    }
    return t;
  }
  function Acervo(nomes, outro) {
    var s = this; s.nomes = nomes; s.tem = new Set(nomes); s.i = new Map(); s.memo = new Map(); s.outro = outro;
    nomes.forEach(function (n) { var p = limpo(n), k = junto(p); if (!s.i.has(k)) s.i.set(k, { p: p, l: [] }); s.i.get(k).l.push([n, regiao(n)]); });
  }
  Acervo.prototype.ordem = function (l, r) { return l.slice().sort(function (x, y) { return (x[1] !== r) - (y[1] !== r) || x[0].split('(').length - y[0].split('(').length || x[0].length - y[0].length; }); };
  Acervo.prototype.acha = function (jogo) { if (!this.memo.has(jogo)) this.memo.set(jogo, this.busca(jogo)); return this.memo.get(jogo); };
  Acervo.prototype.busca = function (jogo) {
    if (/\(PD\)|Sounds?\b|\bDemo\b/.test(jogo)) return null;
    var p = limpo(jogo), r = regiao(jogo), k = junto(p), s = this, i, m = null; if (!k) return null;
    if (s.i.has(k)) return s.ordem(s.i.get(k).l, r)[0][0];
    for (i = 0; i < s.outro.length; i++) if (s.outro[i][0].every(function (x, n) { return p[n] === x; }) && s.tem.has(s.outro[i][1] + '.png')) return s.outro[i][1] + '.png';
    s.i.forEach(function (g, q) {
      if (2 * Math.min(k.length, q.length) / (k.length + q.length) < .88) return;
      var v = 2 * iguais(k, q) / (k.length + q.length); if (v >= .88 && num(p) === num(g.p) && (!m || v > m[0] || v === m[0] && q > m[1])) m = [v, q];
    });
    return m ? s.ordem(s.i.get(m[1]).l, r)[0][0] : null;
  };
  /* pelo nome do arquivo; se nao der, pelo nome que o catalogo da a este conteudo */
  Acervo.prototype.doJogo = function (j, nomes) { return this.acha(j.nome) || (nomes && nomes[j.crc] ? this.acha(nomes[j.crc].replace(/[&*\/:`<>?\\|"]/g, '_')) : null); };

  /* CAPAS.DAT ou FOTOS.DAT que ja esta no cartao: codigo do nome -> capa */
  function leCapas(b) {
    var m = new Map(); if (!b || b.length < 1536 || b.length % 512) return m; var d = new DataView(b.buffer, b.byteOffset, b.length);
    for (var i = 0; i < 16; i++) if (b[i] !== 'PCE-PLUS CAPAS 1'.charCodeAt(i)) return m;
    var n = d.getUint16(16, true), ns = d.getUint16(18, true), nc = d.getUint16(20, true), o = 512 * (2 + ns); if (n > ns * 64 || o + nc * TAM > b.length) return m;
    for (i = 0; i < n; i++) { var c = d.getUint16(1024 + i * 8 + 4, true); if (c < nc) m.set(d.getUint32(1024 + i * 8, true), b.slice(o + c * TAM, o + (c + 1) * TAM)); }
    return m;
  }
  /* pares [nome do jogo, bytes da capa]; capa igual entra uma vez so */
  function juntaCapas(pares) {
    var ix = new Map(), l = [], js = [];
    pares.forEach(function (p) { var h = hex8(crc(p[1])), g = ix.get(h); if (g === undefined) { g = l.length; ix.set(h, g); l.push(p[1]); } js.push([p[0], g]); });
    return monta(js, l);
  }
  /* foto de tela para 256 pontos de largura: na TV, todas as larguras do console ocupam o mesmo espaco */
  function larga(px, w, h) {
    if (w === 256) return px; var W = 256, o = new Uint8ClampedArray(W * h * 4);
    for (var x = 0; x < W; x++) { var a = x * w / W, b = (x + 1) * w / W, i0 = Math.floor(a);
      for (var y = 0; y < h; y++) { var s = [0, 0, 0]; for (var i = i0; i < b && i < w; i++) { var p = Math.min(b, i + 1) - Math.max(a, i), k = (y * w + i) * 4; s[0] += px[k] * p; s[1] += px[k + 1] * p; s[2] += px[k + 2] * p; }
        var d = (y * W + x) * 4; for (i = 0; i < 3; i++) o[d + i] = Math.min(255, Math.round(s[i] / (b - a))); o[d + 3] = 255; } }
    return o;
  }

  /* ---- DADOS.DAT: favoritos, recentes e ajustes (dados/criar.py). O site so mexe na parte 36 ---- */
  function soma2(s) { var a = 0x5a, b = 0; for (var i = 6; i < 512; i++) { if (i === 8 || i === 9) continue; a = a + s[i] & 255; b = b + a & 255; } return a | b << 8; }
  function parte(n, c) { var s = new Uint8Array(512); texto(s, 0, 'PCED'); s[4] = n; s[5] = c; fecha(s); return s; }
  function fecha(s) { var v = soma2(s); s[8] = v & 255; s[9] = v >> 8; }
  function dadosVazio() { var b = new Uint8Array(65536); texto(b, 0, 'PCE-PLUS DADOS 1'); for (var n = 0; n < 37; n++) for (var c = 0; c < 2; c++) b.set(parte(n, c), 512 * (1 + 2 * n + c)); return b; }
  function dadosBom(b) { if (!b || b.length !== 65536) return false; for (var i = 0; i < 16; i++) if (b[i] !== 'PCE-PLUS DADOS 1'.charCodeAt(i)) return false; return true; }
  function copias(b) {
    return [0, 1].map(function (c) { var s = b.subarray(512 * (73 + c), 512 * (74 + c)), ok = String.fromCharCode(s[0], s[1], s[2], s[3]) === 'PCED' && s[4] === 36 && s[5] === c && soma2(s) === (s[8] | s[9] << 8); return ok ? { c: c, vez: s[6] | s[7] << 8, s: s } : null; });
  }
  function nova(b) { var c = copias(b), x = c[0], y = c[1]; return !x ? y : !y ? x : (y.vez - x.vez & 65535) < 32768 ? y : x; }
  function ajustes(b) { var n = nova(b); return n ? { tema: Math.min(2, n.s[16]), sons: n.s[30] !== 1, idioma: n.s[29] } : { tema: 0, sons: true, idioma: 0 }; }
  /* muda tema, sons e, se vier, o idioma (1 portugues, 2 ingles) na copia mais velha, como o menu faz: a outra fica como estava */
  function mudaAjustes(b, tema, sons, idioma) {
    var r = b.slice(), n = nova(r), c = n ? 1 - n.c : 0, s = parte(36, c); if (n) s.set(n.s.subarray(16), 16);
    s[16] = tema; s[30] = sons ? 0 : 1; if (idioma) s[29] = idioma; var v = (n ? n.vez : 0) + 1 & 65535; s[6] = v & 255; s[7] = v >> 8; fecha(s); r.set(s, 512 * (73 + c)); return r;
  }
  return { crc: crc, hex8: hex8, mede: mede, codigo: codigo, estados: estados, trapacas: trapacas, fichas: fichas, Acervo: Acervo, leCapas: leCapas, juntaCapas: juntaCapas, larga: larga, limpo: limpo, dadosVazio: dadosVazio, dadosBom: dadosBom, ajustes: ajustes, mudaAjustes: mudaAjustes };
})();
