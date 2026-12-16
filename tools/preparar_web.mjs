// Ejecutar con Node tras exportar Godot. La carpeta de destino es independiente.
import { readFileSync, writeFileSync, mkdirSync, copyFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { gzipSync } from 'node:zlib'

const [origen, destino] = process.argv.slice(2)
if (!destino || resolve(origen) === resolve(destino)) {
  throw Error('Uso: node tools/preparar_web.mjs <exportación> <destino distinto>')
}
mkdirSync(destino, {recursive: true})
const leer = nombre => readFileSync(join(origen, nombre))
const guardar = (nombre, datos) => writeFileSync(join(destino, nombre), datos)
function cambiar(texto, antes, despues) {
  if (!texto.includes(antes)) throw Error('Revisar plantilla de Godot en ' + antes)
  return texto.replace(antes, () => despues)
}

// Usar el motor comprimido en navegadores modernos. En web, el motor normal
// queda disponible si falta DecompressionStream. Con file:// también se lee
// el paquete de datos mediante un script para evitar el bloqueo de fetch.
function recursoLocal(archivo) {
  if (location.protocol !== 'file:' && (!archivo.endsWith('.wasm') || !window.DecompressionStream)) {
    return fetch(archivo)
  }
  const nombre = archivo.split('/').pop()
  if (!['index.wasm', 'index.pck'].includes(nombre)) return Promise.reject(Error(nombre))
  return new Promise((resolve, reject) => {
    const script = document.createElement('script')
    script.src = nombre + '.local.js'
    script.onerror = () => reject(Error('Missing ' + script.src))
    script.onload = () => {
      try {
        const base64 = window.rogRecursos[nombre]
        delete window.rogRecursos[nombre]
        const datos = Uint8Array.fromBase64 ? Uint8Array.fromBase64(base64)
          : Uint8Array.from(atob(base64), c => c.charCodeAt(0))
        const flujo = new Blob([datos]).stream().pipeThrough(new DecompressionStream('gzip'))
        const tipo = nombre.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream'
        resolve(new Response(flujo, {headers: {'Content-Type': tipo}}))
      } catch (e) {
        reject(e)
      } finally {
        script.remove()
      }
    }
    document.head.appendChild(script)
  })
}

function soloEscritorio() {
  const movil = navigator.userAgentData?.mobile || /Android|iPhone|iPad|iPod|IEMobile|Windows Phone/i.test(navigator.userAgent)
    || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)
  if (!movil) return true
  const aviso = document.getElementById('status-notice')
  document.getElementById('status').style.visibility = 'visible'
  aviso.style.display = 'block'
  aviso.textContent = navigator.language.startsWith('es')
    ? 'Abre RogChess en un ordenador con ratón y teclado.'
    : 'Open RogChess on a desktop browser with a mouse and keyboard.'
  return false
}

let js = leer('index.js').toString()
js = cambiar(js, 'return fetch(file).then', 'return recursoLocal(file).then')
for (const nombre of ['index.wasm', 'index.pck']) {
  const datos = leer(nombre)
  guardar(nombre, datos)
  const local = gzipSync(datos, {level: 6}).toString('base64')
  guardar(nombre + '.local.js', 'window.rogRecursos["' + nombre + '"]="' + local + '";')
}
for (const sufijo of ['.audio.worklet.js', '.audio.position.worklet.js']) {
  const nombre = 'index' + sufijo
  const modulo = leer(nombre)
  guardar(nombre, modulo)
  const url = '`' + '${loadPath}' + sufijo + '`'
  js = cambiar(js, 'return ' + url + ';', "return location.protocol === 'file:' ? 'data:text/javascript;base64," +
    modulo.toString('base64') + "' : " + url + ';')
}
js = cambiar(js, 'if("serviceWorker"in navigator){try{const cb=GodotRuntime.get_func(p_update_cb)',
  'if(location.protocol !== "file:" && "serviceWorker"in navigator){try{const cb=GodotRuntime.get_func(p_update_cb)')
guardar('index.js', 'window.rogRecursos = {};\n' + recursoLocal.toString() + '\n' + js)
let html = leer('index.html').toString()
html = cambiar(html, 'const GODOT_CONFIG =', soloEscritorio.toString() + '\nif (soloEscritorio()) {\nconst GODOT_CONFIG =')
html = cambiar(html, '}());', '}());\n}')
guardar('index.html', html)
for (const archivo of ['index.png','index.apple-touch-icon.png','index.icon.png']) {
  copyFileSync(join(origen, archivo),join(destino, archivo))
}
