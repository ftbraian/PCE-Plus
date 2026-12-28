// "Abrir ao ligar" (o instalador). Aberto a todos desde 27/12/2026; com ABERTO = false, so aparece para quem entra com ?instalador no endereco.
(function () {
  var ABERTO = true, sim = ABERTO || /[?&]instalador\b/.test(location.search);
  try { if (sim) sessionStorage.setItem('instalador', '1'); else sim = sessionStorage.getItem('instalador') === '1'; } catch (e) { /* sem memoria: vale o endereco */ }
  window.comInstalador = sim;
  document.querySelectorAll('.so-instalador').forEach(function (e) { if (sim) e.hidden = false; else e.remove(); });
  if (sim) document.querySelectorAll('.sem-instalador').forEach(function (e) { e.remove(); });
  var alvo = sim && location.hash.length > 1 && document.getElementById(location.hash.slice(1)); if (alvo && alvo.closest('.so-instalador')) addEventListener('load', function () { alvo.scrollIntoView(); });   // a parte estava escondida quando o navegador procurou o endereco
})();
