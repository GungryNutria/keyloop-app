// Captura las maquetas con WebKit (macOS), sin instalar nada. Uso: swift _capturar.swift [archivo.html ...]
// Cada html mide su propio tamaño: el del elemento <main id="lienzo">.
import AppKit
import WebKit

final class Captura: NSObject, WKNavigationDelegate {
  let web: WKWebView
  let ventana: NSWindow
  var pendientes: [URL]
  init(_ urls: [URL]) {
    pendientes = urls
    web = WKWebView(frame: NSRect(x: 0, y: 0, width: 2600, height: 1200))
    ventana = NSWindow(contentRect: web.frame, styleMask: .borderless, backing: .buffered, defer: false)
    ventana.contentView = web
    super.init()
    web.navigationDelegate = self
  }
  func siguiente() {
    guard let u = pendientes.first else { exit(0) }
    let raiz = u.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    web.loadFileURL(u, allowingReadAccessTo: raiz)
  }
  func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
    let js = "await document.fonts.ready; await new Promise(r => setTimeout(r, 150)); const b = document.getElementById('lienzo').getBoundingClientRect(); return [b.width, b.height]"
    w.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { r in
      guard case .success(let v) = r, let t = v as? [Double] else { print("falló", self.pendientes[0].lastPathComponent, r); exit(1) }
      let marco = NSRect(x: 0, y: 0, width: ceil(t[0]), height: ceil(t[1]))
      self.ventana.setContentSize(marco.size)
      w.frame = marco
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        let c = WKSnapshotConfiguration()
        c.rect = marco
        w.takeSnapshot(with: c) { img, e in
          guard let img, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
                let png = rep.representation(using: .png, properties: [:]) else { print("falló", e as Any); exit(1) }
          let u = self.pendientes.removeFirst()
          try! png.write(to: u.deletingPathExtension().appendingPathExtension("png"))
          print(u.lastPathComponent, rep.pixelsWide, rep.pixelsHigh)
          self.siguiente()
        }
      }
    }
  }
  func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { print(e); exit(1) }
  func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { print(e); exit(1) }
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let captura = Captura(CommandLine.arguments.dropFirst().map { URL(fileURLWithPath: $0) })
captura.siguiente()
app.run()
