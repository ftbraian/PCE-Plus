// "Como instalar, passo a passo": um passo por vez, com a tela e as mensagens dele.
(function () {
  var abas = Array.prototype.slice.call(document.querySelectorAll('.guia [role=tab]')), volta = document.querySelector('#ip-volta'), segue = document.querySelector('#ip-segue'), em = 0;
  function passo(n, foco) {
    em = n; abas.forEach(function (b, i) { var s = i === n; b.setAttribute('aria-selected', s); b.tabIndex = s ? 0 : -1; document.getElementById(b.getAttribute('aria-controls')).hidden = !s; });
    volta.disabled = n === 0; segue.disabled = n === abas.length - 1; if (foco) abas[n].focus();
    var p = document.querySelector('.guia .painel'), r = p.getBoundingClientRect(); if (r.top < 0 || r.top > innerHeight * .6) p.scrollIntoView({ block: 'start' });
  }
  abas.forEach(function (b, i) {
    b.onclick = function () { passo(i); };
    b.onkeydown = function (e) { var d = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[e.key]; if (d) { e.preventDefault(); passo((i + d + abas.length) % abas.length, true); } };
  });
  volta.onclick = function () { if (em) passo(em - 1); }; segue.onclick = function () { if (em < abas.length - 1) passo(em + 1); };
})();
// link para algo dentro de um bloco recolhido: abre o bloco
(function () {
  function abre() { var e = location.hash.length > 1 && document.getElementById(location.hash.slice(1)), d = e && e.closest('details'); if (d && !document.body.classList.contains('no-cartao')) { d.open = true; d.scrollIntoView(); } }
  addEventListener('hashchange', abre); document.addEventListener('click', function (e) { if (e.target.closest && e.target.closest('a[href^="#"]')) setTimeout(abre, 0); }); abre();
})();
