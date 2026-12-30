import Flutter
import QuickLook
import UIKit

/// El canal de `lib/comun/visor_pdf.dart`. Los PDF van a la carpeta temporal de la app,
/// cifrados mientras el teléfono está bloqueado.
final class TicketsPdf: NSObject, QLPreviewControllerDataSource {
  private let carpeta = FileManager.default.temporaryDirectory
    .appendingPathComponent("tickets", isDirectory: true)
  private var actual: URL?
  private weak var abierta: UIViewController?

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
            abierta?.dismiss(animated: false)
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
    let ventana = UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.windows.first { $0.isKeyWindow } }.first
    guard var arriba = ventana?.rootViewController else { throw CocoaError(.featureUnsupported) }
    while let otra = arriba.presentedViewController { arriba = otra }
    // En iPad la hoja de compartir necesita saber de dónde sale.
    vista.popoverPresentationController?.sourceView = arriba.view
    vista.popoverPresentationController?.sourceRect = CGRect(
      x: arriba.view.bounds.midX, y: arriba.view.bounds.midY, width: 0, height: 0)
    arriba.present(vista, animated: true)
    abierta = vista
  }

  func numberOfPreviewItems(in controller: QLPreviewController) -> Int { actual == nil ? 0 : 1 }

  func previewController(_ controller: QLPreviewController, previewItemAt index: Int)
    -> QLPreviewItem
  {
    actual! as NSURL
  }
}
