// Gestos reconhecidos, ações disponíveis e qual gesto dispara qual ação.
import AppKit

enum GestureKind: String, CaseIterable, Identifiable {
  case doubleTap1 = "dtap1", edge2, edgeBottom2, edgeTop2, tap3, doubleTap3 = "dtap3", tap4
  var id: String { rawValue }

  var title: String {
    switch self {
    case .doubleTap1: "Tocar duas vezes com um dedo"
    case .edge2: "Deslizar da borda esquerda com dois dedos"
    case .edgeBottom2: "Deslizar da borda de baixo com dois dedos"
    case .edgeTop2: "Deslizar da borda de cima com dois dedos"
    case .tap3: "Tocar com três dedos"
    case .doubleTap3: "Tocar duas vezes com três dedos"
    case .tap4: "Tocar com quatro dedos"
    }
  }
}

enum Action: String, CaseIterable, Identifiable {
  case dock, missionControl, desktop, appWindows, apps
  var id: String { rawValue }

  var title: String {
    switch self {
    case .dock: "Mostrar a Dock"
    case .missionControl: "Mission Control"
    case .desktop: "Mostrar a Mesa"
    case .appWindows: "Janelas do App"
    case .apps: "Apps"
    }
  }

  var defaultGesture: GestureKind? { self == .dock ? .doubleTap1 : nil }

  func perform() {
    if debug { print("ação: \(rawValue)") }
    switch self {
    case .dock: showDock()
    case .missionControl: dockNotification("com.apple.expose.awake")
    case .desktop: dockNotification("com.apple.showdesktop.awake")
    case .appWindows: dockNotification("com.apple.expose.front.awake")
    case .apps:
      // Apps.app só existe a partir do macOS 26; antes disso quem abre a mesma tela é o Launchpad.
      let apps = "/System/Applications/Apps.app"
      let launchpad = "/System/Applications/Launchpad.app"
      let path = FileManager.default.fileExists(atPath: apps) ? apps
        : FileManager.default.fileExists(atPath: launchpad) ? launchpad : nil
      guard let path else {
        print("ação Apps: nem Apps.app nem Launchpad.app encontrados")
        return
      }
      NSWorkspace.shared.openApplication(
        at: URL(fileURLWithPath: path),
        configuration: NSWorkspace.OpenConfiguration())
    }
  }
}

// Função privada da Dock que dispara Mission Control, Mesa e Janelas do App.
let CoreDockSendNotification = unsafeBitCast(
  dlsym(hi, "CoreDockSendNotification")!,
  to: (@convention(c) (CFString, UnsafeMutableRawPointer?) -> Void).self)

func dockNotification(_ name: String) { CoreDockSendNotification(name as CFString, nil) }

// Ajustes salvos em ~/Library/Preferences/com.vleineker.dock-gesture.plist.
// O callback do trackpad roda noutra thread, então lê uma cópia sob trava.
final class Settings: ObservableObject {
  static let shared = Settings()
  private let defaults = UserDefaults.standard
  private let lock = NSLock()
  private var byGesture: [GestureKind: Action] = [:]

  @Published private(set) var gestures: [Action: GestureKind] = [:]

  private init() {
    for a in Action.allCases {
      let saved = defaults.string(forKey: "gesture.\(a.rawValue)")
      let g = saved == nil ? a.defaultGesture : GestureKind(rawValue: saved!)
      if let g { gestures[a] = g }
    }
    rebuild()
  }

  // Um gesto vale para uma ação só: escolher um gesto em uso desliga a outra.
  func set(_ g: GestureKind?, for a: Action) {
    if let g, let other = gestures.first(where: { $0.value == g && $0.key != a })?.key {
      gestures[other] = nil
      defaults.set("off", forKey: "gesture.\(other.rawValue)")
    }
    gestures[a] = g
    defaults.set(g?.rawValue ?? "off", forKey: "gesture.\(a.rawValue)")
    rebuild()
  }

  func action(for g: GestureKind) -> Action? {
    lock.lock(); defer { lock.unlock() }
    return byGesture[g]
  }

  private func rebuild() {
    lock.lock(); defer { lock.unlock() }
    byGesture = Dictionary(uniqueKeysWithValues: gestures.map { ($0.value, $0.key) })
  }
}

// Chamado pelo reconhecedor: roda a ação ligada ao gesto, se houver.
func fire(_ g: GestureKind) {
  guard let a = Settings.shared.action(for: g) else { return }
  DispatchQueue.main.async { a.perform() }
}
