/* jsc: compara o que o site monta com os arquivos ja provados no console */
var R = arguments[0], L = JSON.parse(readFile(arguments[1])); load(R + '/docs/site/capa.js'); load(R + '/docs/site/nucleo.js');
var bin = function (f) { return new Uint8Array(readFile(f, 'binary')); }, js = function (n) { return JSON.parse(readFile(R + '/docs/dados/' + n)); };
function igual(n, a, b) { var i = 0; if (a.length === b.length) while (i < a.length && a[i] === b[i]) i++; print((a.length === b.length && i === a.length ? 'IGUAL  ' : 'DIFERE ') + n + ' ' + a.length + ' ' + b.length + ' em ' + i); }
var t0 = Date.now(), J = L.jogos.map(function (x) { var m = Nucleo.mede(bin(x.arq)); m.nome = x.nome; m.g = x.g; return m; }); print(J.length + ' jogos lidos em ' + (Date.now() - t0) + ' ms');
var O = J.filter(function (j) { return j.g === 0; }), A = js('acervo.json'), F = js('fichas.json'), ac = new Nucleo.Acervo(A.capas, A.outro), af = new Nucleo.Acervo(A.fotos, A.outro);
igual('ESTADOS', Nucleo.estados(J, js('estados.json'), bin(R + '/saida/ESTADOS.DAT')).bytes, bin(R + '/saida/ESTADOS.DAT'));
igual('TRAPACAS', Nucleo.trapacas(O, js('trapacas.json')).bytes, bin(R + '/saida/TRAPACAS.DAT'));
igual('FICHAS', Nucleo.fichas(O, F, function (j) { return ac.acha(j.nome); }).bytes, bin(R + '/saida/FICHAS.DAT'));
[['capas', ac], ['fotos', af]].forEach(function (p) { var e = 0, n = 0; L.nomes[p[0]].forEach(function (x) { n++; if (p[1].acha(x[0]) !== x[1]) { e++; if (e < 6) print(x + ' -> ' + p[1].acha(x[0])); } }); print('nomes ' + p[0] + ': ' + n + ', diferentes ' + e); });
[['CAPAS', ac], ['FOTOS', af]].forEach(function (p) { var b = bin(R + '/saida/' + p[0] + '.DAT'), m = Nucleo.leCapas(b), v = []; O.forEach(function (j) { var c = m.get(Nucleo.codigo(j.nome)); if (c) v.push([j.nome, c]); }); var n = Nucleo.leCapas(Nucleo.juntaCapas(v)), e = 0; m.forEach(function (c, k) { if (!n.has(k) || String(n.get(k)) !== String(c)) e++; }); print(p[0] + ': ' + m.size + ' relidas, erradas ' + e + ', a mais ' + (n.size - m.size)); });
igual('DADOS', Nucleo.dadosVazio(), bin(R + '/saida/DADOS.DAT'));
var d = bin(L.dados), a = Nucleo.ajustes(d), k = Nucleo.mudaAjustes(d, 2, false), z = 0; for (var i = 0; i < 65536; i++) if (d[i] !== k[i] && !(i >= 73 * 512 && i < 75 * 512)) z++; print('ajustes ' + JSON.stringify(a) + ' -> ' + JSON.stringify(Nucleo.ajustes(k)) + ' -> ' + JSON.stringify(Nucleo.ajustes(Nucleo.mudaAjustes(k, 1, true))) + ', fora da parte 36: ' + z);
writeFile(L.sai, k);
