// Criado por web/ingles.py a partir de docs/site/tocador.js. Nao mexer aqui.
// Tocador dos quadros do menu. Le window.DEMO (img/demo/demo.js); sem ele, a imagem de reserva que esta na pagina continua la.
// So um tocador anda por vez: o que estiver mais perto do meio da tela. A tira pode ter 256 ou 512 pontos de largura.
(function () {
  var A = 240, parado = matchMedia('(prefers-reduced-motion: reduce)').matches, todos = [];
  var PAUSA = '<svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true"><path d="M3 2h4v12H3zM9 2h4v12H9z"/></svg>';
  var TOCA = '<svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true"><path d="M3 1.5 14 8 3 14.5z"/></svg>';
  // controle: desenho proprio, so para mostrar qual botao foi apertado
  var CONTROLE = '<svg class="controle" viewBox="0 0 220 92" aria-hidden="true">' +
    '<rect class="ct-sombra" x="4" y="6" width="214" height="84" rx="13"/><rect class="ct-corpo" x="2" y="2" width="214" height="84" rx="13"/>' +
    '<path class="ct-risca" d="M84 14h50M84 20h50M84 26h50"/>' +
    '<path class="ct-cruz" d="M34 18h18v16h16v18H52v16H34V52H18V34h16z"/>' +
    '<path class="tc" data-b="CIMA" d="M34 18h18v16H34z"/><path class="tc" data-b="BAIXO" d="M34 52h18v16H34z"/><path class="tc" data-b="LADO" d="M52 34h16v18H52z"/>' +
    '<rect class="tc" data-b="SELECT" x="82" y="46" width="25" height="13" rx="6.5"/><rect class="tc" data-b="RUN" x="112" y="46" width="25" height="13" rx="6.5"/>' +
    '<text x="93" y="73">SEL</text><text x="124.5" y="73">RUN</text>' +
    '<circle class="tc" data-b="II" cx="161" cy="50" r="16"/><circle class="tc" data-b="I" cx="196" cy="37" r="16"/>' +
    '<path class="ct-num" d="M158 44v12M164 44v12M196 31v12"/></svg>';

  function cria(caixa) {
    var o = { caixa: caixa, vista: 0, meio: 1e9, quer: !parado, i: 0, img: null, dados: null, relogio: 0, anda: false };
    o.tela = caixa.querySelector('.tela'); o.reserva = o.tela.querySelector('img');
    var pe = document.createElement('div'); pe.className = 'pe'; pe.hidden = true;
    pe.innerHTML = CONTROLE + '<p class="legenda"><span class="tecla">&nbsp;</span><span class="txt"></span></p><button type="button" class="toca"></button>';
    caixa.appendChild(pe); o.pe = pe; o.botao = pe.querySelector('.toca');
    o.canvas = document.createElement('canvas'); o.canvas.height = A; o.canvas.setAttribute('role', 'img');
    o.botao.onclick = function () { o.quer = !o.quer; rotulo(o); if (o.quer) escolhe(o); else decide(); };
    rotulo(o); todos.push(o); carrega(o, caixa.dataset.clipe); return o;
  }
  function rotulo(o) { o.botao.innerHTML = (o.quer ? PAUSA : TOCA) + '<span>' + (o.quer ? 'Pause' : 'Play') + '</span>'; o.botao.setAttribute('aria-label', (o.quer ? 'Pause' : 'Play') + ' the animation'); }

  function carrega(o, nome, reserva) {
    para(o); o.nome = nome; o.i = 0; o.dados = null; o.pe.hidden = true;
    if (reserva) { o.reserva.src = reserva.src; o.reserva.alt = reserva.alt; }
    if (o.canvas.parentNode) o.canvas.remove(); o.reserva.hidden = false;
    var d = window.DEMO && window.DEMO[nome]; if (!d || !d.quadros || !d.quadros.length) return;
    var im = new Image();
    im.onload = function () {
      if (o.nome !== nome) return;
      var n = Math.min(d.quadros.length, Math.floor(im.naturalHeight / A)); if (!n) return;
      o.img = im; o.dados = d; o.n = n; o.canvas.width = im.naturalWidth; o.canvas.setAttribute('aria-label', o.reserva.alt);
      o.tela.appendChild(o.canvas); o.reserva.hidden = true; o.pe.hidden = false; mostra(o); decide();
    };
    im.src = 'img/demo/' + nome + '.png';
  }
  function mostra(o) {
    var q = o.dados.quadros[o.i], c = o.canvas.getContext('2d'), L = o.canvas.width, b = q.b || '', seg = /^segure /.test(b), ts = b.replace(/^segure /, '').split('+').filter(Boolean);
    c.imageSmoothingEnabled = false; c.drawImage(o.img, 0, o.i * A, L, A, 0, 0, L, A);
    // quadros curtos (o jogo andando): so o controle acende. A legenda e a tecla ficam paradas, para nao piscar
    var curto = q.t < 400, e = o.pe.querySelector('.txt'), t = o.pe.querySelector('.tecla'), nomes = { CIMA: 'up', BAIXO: 'down', LADO: 'left/right' }, tcs = o.pe.querySelectorAll('.tc');
    var tecla = curto ? '' : (seg ? 'hold ' : '') + ts.map(function (x) { return nomes[x] || x; }).join(' + ');
    if (e.textContent !== (q.txt || '')) e.textContent = q.txt || '';
    if (tecla && t.textContent !== tecla) t.textContent = tecla;
    t.style.visibility = tecla ? 'visible' : 'hidden';
    clearTimeout(o.solta);
    tcs.forEach(function (x) { x.classList.toggle('on', ts.indexOf(x.dataset.b) >= 0); });
    if (!seg && !curto && o.anda) o.solta = setTimeout(function () { tcs.forEach(function (x) { x.classList.remove('on'); }); }, Math.min(650, q.t * .7));
  }
  function passo(o) { o.relogio = setTimeout(function () { o.i = (o.i + 1) % o.n; mostra(o); passo(o); }, o.dados.quadros[o.i].t || 1000); }
  function toca(o) { if (o.anda || !o.dados) return; o.anda = true; mostra(o); passo(o); }
  function para(o) { o.anda = false; clearTimeout(o.relogio); }
  function escolhe(e) { todos.forEach(function (o) { if (o !== e) para(o); }); if (e) toca(e); }
  function decide() {
    var m = innerHeight / 2, melhor = null;
    todos.forEach(function (o) {
      if (!o.quer || !o.dados || o.vista < .45 || document.hidden) return;
      var r = o.tela.getBoundingClientRect(); o.meio = Math.abs((r.top + r.bottom) / 2 - m);
      if (!melhor || o.meio < melhor.meio) melhor = o;
    });
    escolhe(melhor);
  }
  var olho = new IntersectionObserver(function (es) {
    es.forEach(function (e) { todos.forEach(function (o) { if (o.tela === e.target) o.vista = e.intersectionRatio; }); }); decide();
  }, { threshold: [0, .25, .45, .6, .8, 1] });
  document.querySelectorAll('.tocador[data-clipe]').forEach(function (c) { olho.observe(cria(c).tela); });
  document.addEventListener('visibilitychange', decide);
  window.Tocador = { troca: function (caixa, nome, reserva) { todos.forEach(function (o) { if (o.caixa === caixa) carrega(o, nome, reserva); }); } };
})();
