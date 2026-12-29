/* Trabalhador: baixa a imagem do acervo e converte para as cores do console, sem travar a pagina. */
importScripts('capa.js', 'nucleo.js');
// EDICAO: a do acervo em que a lista de nomes (dados/acervo.json) foi feita. Nao usar 'master': em 28/12/2026 o acervo mudou o nome de mais de 100 imagens
var EDICAO = '33cbdb64bd99347ea47a5390584214f18d772b1f', REPO = 'NEC_-_PC_Engine_-_TurboGrafx_16', FONTES = ['https://raw.githubusercontent.com/libretro-thumbnails/' + REPO + '/' + EDICAO + '/', 'https://cdn.jsdelivr.net/gh/libretro-thumbnails/' + REPO + '@' + EDICAO + '/'];
function pega(pasta, nome, f) {
  var c = new AbortController(), t = setTimeout(function () { c.abort(); }, 45000);
  return fetch(FONTES[f] + pasta + '/' + encodeURIComponent(nome), { signal: c.signal, referrerPolicy: 'no-referrer', credentials: 'omit' }).then(function (r) {
    if (!r.ok) { var e = new Error('acervo ' + r.status); e.falta = r.status === 404; throw e; } return r.arrayBuffer();
  }).then(function (b) { clearTimeout(t); return new Uint8Array(b); }, function (e) { clearTimeout(t); throw e; });
}
async function imagem(pasta, nome) {
  var erro;
  for (var v = 0; v < 4; v++) try {
    var b = await pega(pasta, nome, v % 2);
    if (b[0] !== 0x89) b = await pega(pasta, new TextDecoder().decode(b).trim().split('/').pop(), v % 2);   // atalho do acervo: o arquivo so diz o nome de outro
    if (b[0] !== 0x89 || b[1] !== 0x50) throw new Error('imagem estranha'); return new Blob([b], { type: 'image/png' });
  } catch (e) { erro = e; if (v < 3) await new Promise(function (r) { setTimeout(r, 400 * (v + 1)); }); }
  throw erro;
}
async function converteBlob(blob, foto) {
  var m = await createImageBitmap(blob, { colorSpaceConversion: 'none', premultiplyAlpha: 'none' }), w = m.width, h = m.height, z = Math.min(1, 1600 / Math.max(w, h)); w = Math.max(1, Math.round(w * z)); h = Math.max(1, Math.round(h * z));
  var c = new OffscreenCanvas(w, h), x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(m, 0, 0, w, h); m.close(); var p = x.getImageData(0, 0, w, h).data;
  return foto ? converte(Nucleo.larga(p, w, h), 256, h) : converte(p, w, h);
}
onmessage = async function (e) {
  var d = e.data; try { var s = await converteBlob(d.blob || await imagem(d.pasta, d.nome), d.pasta === 'Named_Snaps'); postMessage({ id: d.id, capa: s }, [s.buffer]); } catch (x) { postMessage({ id: d.id, erro: String(x && x.message || x), falta: !!(x && x.falta) }); }
};
