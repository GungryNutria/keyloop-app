import Flutter
import QuickLook
import UIKit

/// El canal de `lib/comun/visor_pdf.dart`. Los PDF van a la carpeta temporal de la app,
/// cifrados mientras el teléfono está bloqueado.
final class TicketsPdf: NSObject, QLPreviewControllerDataSource {
  private let carpeta = FileManager.default.temporaryDirectory
    .appendingPathComponent("tickets", isDirectory: true)
  private var actual: URL?
  /// Sube con cada vista que se pide y al borrar: solo se abre la última.
  private var pedido = 0

  func conectar(_ mensajero: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "keyloop/pdf", binaryMessenger: mensajero)
      .setMethodCallHandler { [self] llamada, respuesta in
        do {
          switch llamada.method {
          case "ver":
            actual = try guardar(llamada)
            let vista = QLPreviewController()
            vista.dataSource = self
            try presentar(vista)
            respuesta(true)
          case "compartir":
            let hoja = UIActivityViewController(
              activityItems: [try guardar(llamada)], applicationActivities: nil)
            try presentar(hoja)
            respuesta(nil)
          case "borrar":
            // Un ticket abierto no se queda a la vista de quien entre después.
            pedido += 1
            cerrar {}
            if FileManager.default.fileExists(atPath: carpeta.path) {
              try FileManager.default.removeItem(at: carpeta)
            }
            respuesta(nil)
          default:
            respuesta(FlutterMethodNotImplemented)
          }
        } catch {
          respuesta(FlutterError(code: "PDF", message: "\(type(of: error))", details: nil))
        }
      }
  }

  private func guardar(_ llamada: FlutterMethodCall) throws -> URL {
    guard let datos = llamada.arguments as? [String: Any],
      let pdf = datos["pdf"] as? FlutterStandardTypedData,
      let nombre = datos["nombre"] as? String
    else { throw CocoaError(.fileWriteUnknown) }
    try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
    let archivo = carpeta.appendingPathComponent((nombre as NSString).lastPathComponent)
    try pdf.data.write(to: archivo, options: [.atomic, .completeFileProtection])
    return archivo
  }

  private func presentar(_ vista: UIViewController) throws {
    guard let raiz else { throw CocoaError(.featureUnsupported) }
    // En iPad la hoja de compartir necesita saber de dónde sale.
    vista.popoverPresentationController?.sourceView = raiz.view
    vista.popoverPresentationController?.sourceRect = CGRect(
      x: raiz.view.bounds.midX, y: raiz.view.bounds.midY, width: 0, height: 0)
    pedido += 1
    let este = pedido
    cerrar { [self] in
      if este == pedido { raiz.present(vista, animated: true) }
    }
  }

  private var raiz: UIViewController? {
    UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.windows.first { $0.isKeyWindow } }.first?
      .rootViewController
  }

  /// Cierra lo que esté abierto con todo lo que tenga encima (la hoja de compartir del
  /// visor, por ejemplo): por eso se pide a la raíz y no a la vista. Una que todavía
  /// entra o sale no se puede cerrar: se espera a que termine.
  private func cerrar(_ luego: @escaping () -> Void) {
    guard let raiz, let abierta = raiz.presentedViewController else { return luego() }
    if abierta.isBeingPresented || abierta.isBeingDismissed,
      let transicion = abierta.transitionCoordinator
    {
      transicion.animate(alongsideTransition: nil) { _ in
        DispatchQueue.main.async { self.cerrar(luego) }
      }
      return
    }
    raiz.dismiss(animated: false, completion: luego)
  }

  func numberOfPreviewItems(in controller: QLPreviewController) -> Int { actual == nil ? 0 : 1 }

  func previewController(_ controller: QLPreviewController, previewItemAt index: Int)
    -> QLPreviewItem
  {
    actual! as NSURL
  }
}
