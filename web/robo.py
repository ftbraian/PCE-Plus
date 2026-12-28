"""Robo para provar o site: servidor local, Chrome sem janela e um cartao simulado (pasta propria do navegador, com a mesma forma de gravar do cartao)."""
import sys, os, json, time, socket, struct, base64, threading, subprocess, pathlib, http.server, urllib.request, urllib.parse, functools, shutil
P = pathlib.Path(__file__).resolve().parent.parent; CH = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
class H(http.server.SimpleHTTPRequestHandler):
    cartao = None; saida = None; protocol_version = 'HTTP/1.1'
    def log_message(s, *a): pass
    def translate_path(s, p):
        p = urllib.parse.unquote(p.split('?')[0]); return str(H.cartao / p[8:]) if p.startswith('/cartao/') else str(P / 'docs' / p.lstrip('/'))
    def do_POST(s):
        n = urllib.parse.unquote(s.path[1:]); d = H.saida / n; d.parent.mkdir(parents=True, exist_ok=True); f = s.rfile.read(int(s.headers['Content-Length'])); d.write_bytes(f); s.send_response(200); s.send_header('Content-Length', '0'); s.end_headers()
class Srv(http.server.ThreadingHTTPServer): request_queue_size = 128; daemon_threads = True
class Robo:
    def __init__(s, W, cartao, porta, larg=1280, alt=900):
        s.W = pathlib.Path(W); s.W.mkdir(parents=True, exist_ok=True); H.cartao = pathlib.Path(cartao); H.saida = s.W / 'sai'; s.srv = Srv(('127.0.0.1', porta), H); threading.Thread(target=s.srv.serve_forever, daemon=True).start(); s.u = f'http://localhost:{porta}/'
        shutil.rmtree(s.W / 'perfil', ignore_errors=True); s.p = subprocess.Popen([CH, '--headless=new', '--disable-gpu', '--no-first-run', '--hide-scrollbars', f'--window-size={larg},{alt}', f'--user-data-dir={s.W}/perfil', '--remote-debugging-port=0', '--remote-allow-origins=*', 'about:blank'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        a = s.W / 'perfil/DevToolsActivePort'
        for _ in range(100):
            if a.exists() and a.read_text().strip(): break
            time.sleep(.1)
        dp = a.read_text().split()[0]; t = [x for x in json.load(urllib.request.urlopen(f'http://127.0.0.1:{dp}/json')) if x['type'] == 'page'][0]; u = urllib.parse.urlparse(t['webSocketDebuggerUrl'])
        s.k = socket.create_connection((u.hostname, u.port)); s.k.sendall(f'GET {u.path} HTTP/1.1\r\nHost: {u.netloc}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {base64.b64encode(os.urandom(16)).decode()}\r\nSec-WebSocket-Version: 13\r\n\r\n'.encode()); s.f = s.k.makefile('rb')
        while s.f.readline().strip(): pass
        s.n = 0; s.erros = []; [s.c(m) for m in ('Page.enable', 'Runtime.enable', 'Log.enable')]
    def c(s, m, **k):
        s.n += 1; b = json.dumps({'id': s.n, 'method': m, 'params': k}).encode(); q = os.urandom(4); n = len(b); h = bytes([0x81]) + (bytes([0x80 | n]) if n < 126 else bytes([0xfe]) + struct.pack('>H', n) if n < 65536 else bytes([0xff]) + struct.pack('>Q', n)); s.k.sendall(h + q + bytes(x ^ q[i & 3] for i, x in enumerate(b)))
        while 1:
            d = b''
            while 1:
                a = s.f.read(2); n = a[1] & 127; n = struct.unpack('>H', s.f.read(2))[0] if n == 126 else struct.unpack('>Q', s.f.read(8))[0] if n == 127 else n; d += s.f.read(n)
                if a[0] & 0x80: break
            r = json.loads(d)
            if r.get('method') == 'Runtime.exceptionThrown': s.erros.append(r['params']['exceptionDetails'].get('exception', {}).get('description', '?')[:300])
            if r.get('method') == 'Runtime.consoleAPICalled' and r['params']['type'] == 'error': s.erros.append('console: ' + ' '.join(str(x.get('description', x.get('value')))[:300] for x in r['params']['args']))
            if r.get('method') == 'Page.javascriptDialogOpening': s.k.sendall(b'')
            if r.get('id') == s.n: assert 'error' not in r, r; return r['result']
    def js(s, x):
        r = s.c('Runtime.evaluate', expression=x, awaitPromise=True, returnByValue=True, userGesture=True)
        if 'exceptionDetails' in r: raise Exception(r['exceptionDetails'].get('exception', {}).get('description', r))
        return r['result'].get('value')
    def espera(s, x, seg=60, que=''):
        t = time.time()
        while time.time() - t < seg:
            if s.js(f'!!({x})'): return time.time() - t
            time.sleep(.1)
        s.foto('parou'); raise Exception(f'nao aconteceu: {que or x} | recado: ' + str(s.js("document.querySelector('#recado').textContent+' / '+document.querySelector('#abrir-texto').textContent")) + str(s.erros))
    def foto(s, n): (s.W / f'{n}.png').write_bytes(base64.b64decode(s.c('Page.captureScreenshot', format='png')['data']))
    def abre(s, h='', antes=''): s.c('Page.addScriptToEvaluateOnNewDocument', source=antes) if antes else 0; s.c('Page.navigate', url=s.u + h); time.sleep(.5); s.espera("document.readyState==='complete' && window.Cartao")
    def clica(s, q): s.js(f"(()=>{{const e=document.querySelector({json.dumps(q)}); if(!e||e.disabled||!e.offsetParent) throw new Error('nao da para clicar: '+{json.dumps(q)}); e.click();}})()")
    def monta(s, arquivos, nome='PC ENGINE'):                              # copia arquivos (caminho -> origem relativa a pasta do cartao) para o cartao simulado
        return s.js("""(async()=>{const R=await navigator.storage.getDirectory(); try{await R.removeEntry(%s,{recursive:true})}catch(e){} const C=await R.getDirectoryHandle(%s,{create:true}); const L=%s; let i=0,n=0;
          await Promise.all(Array.from({length:8},async()=>{while(i<L.length){const [d,o]=L[i++],p=d.split('/');let D=C;for(const x of p.slice(0,-1))D=await D.getDirectoryHandle(x,{create:true});const h=await D.getFileHandle(p[p.length-1],{create:true}),w=await h.createWritable();const r=await fetch('/cartao/'+o.split('/').map(encodeURIComponent).join('/'));if(!r.ok)throw new Error(o);await w.write(await r.arrayBuffer());await w.close();n++}}));return n})()""" % (json.dumps(nome), json.dumps(nome), json.dumps(arquivos)))
    USA = "window.showDirectoryPicker=async()=>(await navigator.storage.getDirectory()).getDirectoryHandle('PC ENGINE');"
    def tira(s, pre=''):                                                   # manda para o disco o que esta no cartao simulado, fora os jogos; devolve {caminho: tamanho}
        return s.js("""(async()=>{const C=await (await navigator.storage.getDirectory()).getDirectoryHandle('PC ENGINE'),o={};async function a(d,p){for await(const h of d.values()){if(h.kind==='directory')await a(h,p+h.name+'/');else{const f=await h.getFile();o[p+h.name]=f.size;if(/^(PCEPLUS\\/|!MENU|!INSTALAR)/.test(p+h.name))await fetch('/'+encodeURIComponent(%s+p+h.name).replace(/%%2F/g,'/'),{method:'POST',body:f})}}}await a(C,'');return o})()""" % json.dumps(pre))
    def fim(s): s.p.terminate(); s.p.wait(); s.srv.shutdown()
