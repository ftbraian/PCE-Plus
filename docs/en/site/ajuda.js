// Criado por web/ingles.py a partir de docs/site/ajuda.js. Nao mexer aqui.
// Ajuda: busca, filtro por assunto e link direto. Sem este arquivo, a pagina mostra todas as perguntas.
(function () {
  function $(i) { return document.getElementById(i); }
  function simples(t) { return t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase(); }
  function lista(s, e) { return Array.prototype.slice.call((e || document).querySelectorAll(s)); }
  var secoes = lista('.assunto'), perguntas = lista('.assunto details'), textos = new Map(), assunto = '', botoes = [];
  perguntas.forEach(function (d) { textos.set(d, simples(d.textContent)); });
  [['All', '', perguntas.length]].concat(secoes.map(function (s) { return [s.dataset.assunto, s.dataset.assunto, lista('details', s).length]; })).forEach(function (x) {
    var b = document.createElement('button'), c = document.createElement('span'); b.type = 'button'; b.textContent = x[0] + ' '; c.textContent = x[2]; b.appendChild(c);
    b.dataset.valor = x[1]; b.onclick = function () { assunto = x[1]; mostra(); }; botoes.push(b); $('assuntos').appendChild(b);
  });
  function mostra() {
    var ps = simples($('procurar').value).split(/\s+/).filter(Boolean), n = 0;
    secoes.forEach(function (s) {
      var k = 0;
      lista('details', s).forEach(function (d) { var ok = (!assunto || s.dataset.assunto === assunto) && ps.every(function (p) { return textos.get(d).indexOf(p) >= 0; }); d.hidden = !ok; if (ok) k++; });
      s.hidden = !k; n += k;
    });
    botoes.forEach(function (b) { b.setAttribute('aria-pressed', b.dataset.valor === assunto); });
    $('achadas').textContent = !ps.length ? '' : n ? n + (n === 1 ? ' question found' : ' questions found') : 'No questions with those words. Try a single word or another topic.';
  }
  function link() {
    var d = perguntas.filter(function (x) { return x.id === location.hash.slice(1); })[0]; if (!d) return;
    if (d.hidden) { assunto = ''; $('procurar').value = ''; mostra(); }
    d.open = true; d.scrollIntoView({ behavior: 'instant', block: 'start' });
  }
  perguntas.forEach(function (d) { d.querySelector('summary').addEventListener('click', function () { if (!d.open) history.replaceState(null, '', '#' + d.id); }); });
  $('assuntos').hidden = $('procurar').hidden = false; $('procurar').oninput = mostra; addEventListener('hashchange', link);
  mostra(); link(); if (document.fonts) document.fonts.ready.then(link);
})();
