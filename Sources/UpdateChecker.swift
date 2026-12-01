// Aviso de versão nova: consulta a última release no GitHub no máximo uma
// vez a cada 24 h. Calado em qualquer erro; só expõe algo se houver versão
// mais nova. Mesmo comportamento do UpdateChecker do water-tracker.
import Foundation

// Versão do app, lida de Resources/Info.plist.
let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"

final class UpdateChecker: ObservableObject {
  static let shared = UpdateChecker()

  struct Release { let version: String; let url: URL }
  @Published private(set) var available: Release?

  private let defaults = UserDefaults.standard
  private let endpoint = URL(string: "https://api.github.com/repos/vleineker/dock-gesture/releases/latest")!

  private init() {}

  func checkIfDue() {
    guard available == nil else { return }
    if let last = defaults.object(forKey: "lastUpdateCheck") as? Date,
       Date().timeIntervalSince(last) < 24 * 60 * 60 { return }
    defaults.set(Date(), forKey: "lastUpdateCheck")
    URLSession.shared.dataTask(with: endpoint) { data, response, _ in
      guard (response as? HTTPURLResponse)?.statusCode == 200, let data,
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let tag = json["tag_name"] as? String,
            let url = (json["html_url"] as? String).flatMap(URL.init(string:)) else { return }
      let latest = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
      guard Self.isNewer(latest, than: appVersion) else { return }
      DispatchQueue.main.async {
        self.available = Release(version: latest, url: url)
        // Sem trava de 24 h enquanto houver versão nova: reaparece ao reabrir.
        self.defaults.removeObject(forKey: "lastUpdateCheck")
      }
    }.resume()
  }

  // Compara "1.10.2" e "1.9" número a número (parte que falta vale 0).
  static func isNewer(_ a: String, than b: String) -> Bool {
    let pa = a.split(separator: ".").map { Int($0) ?? 0 }
    let pb = b.split(separator: ".").map { Int($0) ?? 0 }
    for i in 0..<max(pa.count, pb.count) {
      let x = i < pa.count ? pa[i] : 0, y = i < pb.count ? pb[i] : 0
      if x != y { return x > y }
    }
    return false
  }
}
