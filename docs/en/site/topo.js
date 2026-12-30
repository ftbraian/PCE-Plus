// Criado por web/ingles.py a partir de docs/site/topo.js. Nao mexer aqui.
// Menu do topo no celular: um botao abre e fecha os links. Sem este arquivo, os links ficam sempre a vista.
(function () {
  var topo = document.querySelector('.topo'), nav = topo.querySelector('nav'), b = document.createElement('button');
  nav.id = 'links-topo'; b.type = 'button'; b.className = 'abre-menu'; b.setAttribute('aria-controls', nav.id); b.innerHTML = '<svg width="26" height="22" viewBox="0 0 26 22" aria-hidden="true"><path class="tres" d="M1 3h24M1 11h24M1 19h24"/><path class="xis" d="M4 2l18 18M22 2L4 20"/></svg>';
  function poe(aberto) { topo.classList.toggle('menu-aberto', aberto); b.setAttribute('aria-expanded', aberto); b.setAttribute('aria-label', aberto ? 'Close the menu' : 'Open the menu'); }
  b.onclick = function () { poe(!topo.classList.contains('menu-aberto')); };
  topo.addEventListener('click', function (e) { if (e.target.closest('a')) poe(false); });
  document.addEventListener('click', function (e) { if (!topo.contains(e.target)) poe(false); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && topo.classList.contains('menu-aberto')) { poe(false); b.focus(); } });
  topo.appendChild(b); topo.classList.add('com-botao'); poe(false);
})();
