// dock-gesture: gestos no trackpad que disparam ações do macOS, a começar
// por mostrar a Dock escondida. Ajustes pelo ícone na barra de menus.
// Opções: --debug (imprime cada gesto e ação), --settings (abre os ajustes).
import AppKit
import ApplicationServices

setbuf(stdout, nil)

final class AppDelegate: NSObject, NSApplicationDelegate {
  var menuBar: MenuBar?
  var signalSources: [DispatchSourceSignal] = []

  func applicationDidFinishLaunching(_ note: Notification) {
    menuBar = MenuBar()
    if !AXIsProcessTrusted() {
      print("Sem permissão de Acessibilidade: libere o dock-gesture em Ajustes > Privacidade e Segurança > Acessibilidade.")
    }
    print("dock-gesture ativo: \(startTrackpads()) dispositivo(s)")
    if CommandLine.arguments.contains("--settings") || !AXIsProcessTrusted() {
      SettingsWindow.shared.show()
    }
    // Garante que o ocultamento da Dock volte se o app for encerrado no meio.
    for sig in [SIGTERM, SIGINT] {
      signal(sig, SIG_IGN)
      let s = DispatchSource.makeSignalSource(signal: sig, queue: .main)
      s.setEventHandler { NSApp.terminate(nil) }
      s.resume()
      signalSources.append(s)
    }
  }

  func applicationWillTerminate(_ note: Notification) {
    if revealing { CoreDockSetAutoHideEnabled(true) }
  }
}

// Se o agente já estiver rodando, `--settings` só pede a ele para abrir os
// ajustes, em vez de abrir uma segunda instância lendo o trackpad.
let openSettings = Notification.Name("com.vleineker.dock-gesture.settings")
// A trava fica presa enquanto a instância principal vive.
let lockFD = open(NSTemporaryDirectory() + "dock-gesture.lock", O_CREAT | O_RDWR, 0o600)
if flock(lockFD, LOCK_EX | LOCK_NB) != 0 {
  DistributedNotificationCenter.default().postNotificationName(openSettings, object: nil, deliverImmediately: true)
  print("dock-gesture já está rodando; pedi para abrir os ajustes.")
  exit(0)
}
DistributedNotificationCenter.default().addObserver(forName: openSettings, object: nil, queue: .main) { _ in
  SettingsWindow.shared.show()
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
