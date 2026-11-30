// Janela de ajustes no formato da aba "Mais gestos" dos Ajustes do Trackpad:
// uma linha por ação, com um menu à direita para escolher o gesto.
import AppKit
import SwiftUI
import ApplicationServices

struct SettingsView: View {
  @ObservedObject var settings = Settings.shared
  @ObservedObject var permission = Permission.shared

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
    }
    .formStyle(.grouped)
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
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }
}

// Ícone na barra de menus, com o caminho para os ajustes.
final class MenuBar: NSObject {
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

  override init() {
    super.init()
    item.button?.image = NSImage(systemSymbolName: "hand.tap", accessibilityDescription: "dock-gesture")
    let menu = NSMenu()
    let settings = NSMenuItem(title: "Ajustes de Gestos…", action: #selector(openSettings), keyEquivalent: ",")
    settings.target = self
    menu.addItem(settings)
    menu.addItem(.separator())
    menu.addItem(NSMenuItem(title: "Sair do dock-gesture", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    item.menu = menu
  }

  @objc func openSettings() { SettingsWindow.shared.show() }
}
