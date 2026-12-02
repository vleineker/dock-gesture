// Janela de ajustes no formato da aba "Mais gestos" dos Ajustes do Trackpad:
// uma linha por ação, com um menu à direita para escolher o gesto.
import AppKit
import SwiftUI
import ApplicationServices

let siteURL = URL(string: "https://vleineker.com")!

// Destaque da marca: #1d69b5 no claro, #8ccfff no escuro.
let brandAccent = Color(nsColor: NSColor(name: nil) { appearance in
  appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    ? NSColor(srgbRed: 0x8c / 255.0, green: 0xcf / 255.0, blue: 1, alpha: 1)
    : NSColor(srgbRed: 0x1d / 255.0, green: 0x69 / 255.0, blue: 0xb5 / 255.0, alpha: 1)
})

struct SettingsView: View {
  @ObservedObject var settings = Settings.shared
  @ObservedObject var permission = Permission.shared
  @ObservedObject var updates = UpdateChecker.shared

  var body: some View {
    Form {
      Section {
        ForEach(Action.allCases) { action in
          Picker(action.title, selection: Binding(
            get: { settings.gestures[action] },
            set: { settings.set($0, for: action) })) {
            ForEach(GestureKind.allCases) { Text($0.title).tag(Optional($0)) }
            Divider()
            Text("Desligado").tag(GestureKind?.none)
          }
        }
      } footer: {
        Text("Cada gesto vale para uma ação só. Escolher um gesto já em uso desliga a outra ação.")
          .foregroundStyle(.secondary)
      }

      if !permission.trusted {
        Section {
          LabeledContent {
            Button("Abrir Ajustes…") {
              NSWorkspace.shared.open(URL(string:
                "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            }
          } label: {
            Label("Os gestos precisam da permissão de Acessibilidade", systemImage: "exclamationmark.triangle.fill")
              .foregroundStyle(.orange)
          }
        }
      }

      // Pé da janela: aviso de versão nova (só quando houver) e o crédito.
      Section {
        if let release = updates.available {
          Link("Nova versão \(release.version) disponível", destination: release.url)
        }
        LabeledContent {
          Text(appVersion).monospacedDigit().foregroundStyle(.secondary)
        } label: {
          Link("um app vleineker", destination: siteURL)
        }
      }
    }
    .formStyle(.grouped)
    .tint(brandAccent)
    .frame(width: 580)
    .fixedSize(horizontal: false, vertical: true)
  }
}

// Estado da permissão de Acessibilidade, conferido a cada 2 s. Fica fora da
// View porque `@State` não compila só com o Command Line Tools.
final class Permission: ObservableObject {
  static let shared = Permission()
  @Published private(set) var trusted = AXIsProcessTrusted()
  private var timer: Timer?

  private init() {
    timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
      let now = AXIsProcessTrusted()
      if self?.trusted != now { self?.trusted = now }
    }
  }
}

final class SettingsWindow {
  static let shared = SettingsWindow()
  private var window: NSWindow?

  func show() {
    if window == nil {
      let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
      w.title = "dock-gesture"
      w.styleMask = [.titled, .closable]
      w.isReleasedWhenClosed = false
      w.center()
      window = w
    }
    UpdateChecker.shared.checkIfDue()
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }
}

// Desenho de design/icon-v2/icon-menubar_v2.svg (grade de 64, em 18 pt), com as
// mesmas coordenadas: a barra da Dock e dois círculos sobrepostos, o de trás com
// um vão recortado em volta do da frente. Imagem template: o macOS pinta de uma cor só.
func menuBarIcon() -> NSImage {
  let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
    let t = NSAffineTransform(); t.scale(by: 18.0 / 64.0); t.concat()
    NSColor.black.set()
    NSBezierPath(roundedRect: NSRect(x: 8, y: 46, width: 48, height: 8), xRadius: 1.5, yRadius: 1.5).fill()
    NSBezierPath(ovalIn: NSRect(x: 18, y: 13, width: 18, height: 18)).fill()  // cx 27, cy 22, r 9
    // Máscara do SVG: apaga um círculo de r 11 em volta do da frente para abrir o vão.
    let context = NSGraphicsContext.current
    context?.compositingOperation = .clear
    NSBezierPath(ovalIn: NSRect(x: 26, y: 16, width: 22, height: 22)).fill()  // cx 37, cy 27, r 11
    context?.compositingOperation = .sourceOver
    NSBezierPath(ovalIn: NSRect(x: 29, y: 19, width: 16, height: 16)).fill()  // cx 37, cy 27, r 8
    return true
  }
  image.isTemplate = true
  image.accessibilityDescription = "dock-gesture"
  return image
}

// Ícone na barra de menus, com o caminho para os ajustes.
final class MenuBar: NSObject, NSMenuDelegate {
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private let updateItem = NSMenuItem(title: "", action: #selector(openRelease), keyEquivalent: "")

  override init() {
    super.init()
    item.button?.image = menuBarIcon()
    let menu = NSMenu()
    let settings = NSMenuItem(title: "Ajustes de Gestos…", action: #selector(openSettings), keyEquivalent: ",")
    settings.target = self
    menu.addItem(settings)
    menu.addItem(.separator())
    updateItem.target = self
    updateItem.isHidden = true
    menu.addItem(updateItem)
    let credit = NSMenuItem(title: "um app vleineker", action: #selector(openSite), keyEquivalent: "")
    credit.target = self
    menu.addItem(credit)
    menu.addItem(NSMenuItem(title: "Sair do dock-gesture", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    menu.delegate = self
    item.menu = menu
  }

  // O aviso de versão nova só aparece quando há release mais nova.
  func menuNeedsUpdate(_ menu: NSMenu) {
    UpdateChecker.shared.checkIfDue()
    let release = UpdateChecker.shared.available
    updateItem.isHidden = release == nil
    if let release { updateItem.title = "Nova versão \(release.version) disponível" }
  }

  @objc func openSettings() { SettingsWindow.shared.show() }
  @objc func openSite() { NSWorkspace.shared.open(siteURL) }
  @objc func openRelease() {
    if let url = UpdateChecker.shared.available?.url { NSWorkspace.shared.open(url) }
  }
}
