// dock-gesture: mostra a Dock com um gesto no trackpad.
// Modos: "dtap1" (toque duplo com 1 dedo, sem clique, padrão), "edge2" (2 dedos
// da borda esquerda para o centro), "tap3" (toque com 3 dedos) e "swipe4up"
// (4 dedos para cima).
import Foundation
import CoreGraphics
import ApplicationServices
import AppKit

setbuf(stdout, nil)
var signalSources: [DispatchSourceSignal] = []
let mode = CommandLine.arguments.dropFirst().first { !$0.hasPrefix("--") } ?? "dtap1"
let debug = CommandLine.arguments.contains("--debug")

typealias MTCallback = @convention(c) (Int32, UnsafeMutablePointer<MTFinger>?, Int32, Double, Int32) -> Int32

guard let lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW) else {
  fatalError("MultitouchSupport não carregou")
}
func sym<T>(_ name: String) -> T { unsafeBitCast(dlsym(lib, name)!, to: T.self) }
let MTDeviceCreateList: @convention(c) () -> Unmanaged<CFArray> = sym("MTDeviceCreateList")
let MTRegisterContactFrameCallback: @convention(c) (UnsafeMutableRawPointer, MTCallback) -> Void = sym("MTRegisterContactFrameCallback")
let MTDeviceStart: @convention(c) (UnsafeMutableRawPointer, Int32) -> Void = sym("MTDeviceStart")

// Funções privadas da Dock: ligam e desligam o ocultamento automático na hora,
// sem reiniciar a Dock e sem dar foco a ela (Ctrl+F3 selecionava o Finder).
let hi = dlopen("/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices", RTLD_NOW)
let CoreDockGetAutoHideEnabled = unsafeBitCast(dlsym(hi, "CoreDockGetAutoHideEnabled")!, to: (@convention(c) () -> Bool).self)
let CoreDockSetAutoHideEnabled = unsafeBitCast(dlsym(hi, "CoreDockSetAutoHideEnabled")!, to: (@convention(c) (Bool) -> Void).self)

var revealing = false

// Retângulo da Dock (coordenadas globais, origem no topo), lido por Acessibilidade.
func dockFrame() -> CGRect? {
  guard let pid = NSWorkspace.shared.runningApplications
    .first(where: { $0.bundleIdentifier == "com.apple.dock" })?.processIdentifier else { return nil }
  let app = AXUIElementCreateApplication(pid)
  var kids: CFTypeRef?
  guard AXUIElementCopyAttributeValue(app, kAXChildrenAttribute as CFString, &kids) == .success,
        let list = (kids as? [AXUIElement])?.first else { return nil }
  var pos: CFTypeRef?, size: CFTypeRef?
  AXUIElementCopyAttributeValue(list, kAXPositionAttribute as CFString, &pos)
  AXUIElementCopyAttributeValue(list, kAXSizeAttribute as CFString, &size)
  var p = CGPoint.zero, s = CGSize.zero
  guard let pos, let size else { return nil }
  AXValueGetValue(pos as! AXValue, .cgPoint, &p)
  AXValueGetValue(size as! AXValue, .cgSize, &s)
  return CGRect(origin: p, size: s)
}

// Telas em coordenadas globais do CoreGraphics (origem no topo da tela principal).
func screenRects() -> [CGRect] {
  let primaryH = NSScreen.screens.first?.frame.height ?? 0
  return NSScreen.screens.map { f in
    CGRect(x: f.frame.minX, y: primaryH - f.frame.maxY, width: f.frame.width, height: f.frame.height)
  }
}

func screen(containing p: CGPoint, in rects: [CGRect]) -> CGRect? {
  rects.first { $0.contains(p) } ?? rects.first { p.x >= $0.minX && p.x < $0.maxX }
}

// Escondida, a Dock fica logo abaixo da borda da sua tela, o que pode cair
// dentro da tela de baixo. A borda de cima da Dock, um pouco acima, sempre
// fica na tela dona dela.
func dockScreen(_ dock: CGRect, _ rects: [CGRect]) -> CGRect? {
  screen(containing: CGPoint(x: dock.midX, y: dock.minY - 2), in: rects)
}

func moveMouse(_ p: CGPoint, deltaY: Int64 = 0) {
  let e = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)!
  e.setIntegerValueField(.mouseEventDeltaY, value: deltaY)
  e.post(tap: .cghidEventTap)
}

// A Dock só muda de tela quando o cursor encosta na borda inferior da outra
// tela. Se ela estiver em outra tela, o app faz esse toque e devolve o cursor.
func bringDockToCursorScreen(then done: @escaping () -> Void) {
  let cursor = CGEvent(source: nil)?.location ?? .zero
  let rects = screenRects()
  guard rects.count > 1, let target = screen(containing: cursor, in: rects),
        let dock = dockFrame(), dockScreen(dock, rects) != target
  else { return done() }
  // Só serve um ponto da borda de baixo que não encoste em outra tela;
  // senão o cursor escorrega para a tela vizinha e a Dock não muda.
  let free = stride(from: 0.5, to: 0.0, by: -0.05).flatMap { [$0, 1 - $0] }
    .map { CGPoint(x: target.minX + target.width * $0, y: target.maxY - 1) }
    .first { p in !rects.contains { $0.contains(CGPoint(x: p.x, y: target.maxY + 1)) } }
  guard let edge = free else { return done() }
  print("movendo a Dock de \(dock) para a tela \(target) pela borda \(edge)")
  var step = 0
  Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { t in
    moveMouse(edge, deltaY: 10)
    step += 1
    let arrived = dockFrame().map { dockScreen($0, rects) == target } ?? false
    if arrived || step > 25 {
      t.invalidate()
      moveMouse(cursor)
      done()
    }
  }
}

func pressCtrlF3() {
  let src = CGEventSource(stateID: .hidSystemState)
  for down in [true, false] {
    let e = CGEvent(keyboardEventSource: src, virtualKey: 99, keyDown: down)!
    e.flags = [.maskControl, .maskSecondaryFn]
    e.post(tap: .cghidEventTap)
  }
}

func showDock() {
  guard !revealing, CoreDockGetAutoHideEnabled() else { return }
  revealing = true
  bringDockToCursorScreen { revealDock() }
}

func revealDock() {
  CoreDockSetAutoHideEnabled(false)  // a Dock aparece, sem foco
  if debug { print("dock!") }
  // Em tela cheia o macOS ignora o ocultamento desligado. Se a Dock não
  // aparecer, usa Ctrl+F3 ("Mover o foco para a Dock"), que funciona ali.
  DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
    guard revealing, let dock = dockFrame(),
          let scr = dockScreen(dock, screenRects()), dock.minY >= scr.maxY - 10 else { return }
    print("Dock não apareceu (tela cheia?), usando Ctrl+F3")
    CoreDockSetAutoHideEnabled(true)
    revealing = false
    pressCtrlF3()
  }
  // Religa o ocultamento quando o cursor chega na Dock (ela fica visível
  // enquanto o cursor estiver em cima) ou depois de 4 s sem uso.
  let start = Date()
  Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { t in
    let cursor = CGEvent(source: nil)?.location ?? .zero
    let onDock = Date().timeIntervalSince(start) > 0.4
      && (dockFrame()?.insetBy(dx: -8, dy: -8).contains(cursor) ?? false)
    if !revealing { return t.invalidate() }
    if onDock || Date().timeIntervalSince(start) > 4 {
      CoreDockSetAutoHideEnabled(true)
      revealing = false
      t.invalidate()
    }
  }
}

// Garante que o ocultamento volte se o app for encerrado no meio.
for sig in [SIGTERM, SIGINT] {
  signal(sig, SIG_IGN)
  let s = DispatchSource.makeSignalSource(signal: sig, queue: .main)
  s.setEventHandler { if revealing { CoreDockSetAutoHideEnabled(true) }; exit(0) }
  s.resume()
  signalSources.append(s)
}

// Estado do gesto (o callback roda numa thread do framework).
struct Gesture {
  var start = 0.0, maxFingers = 0, startY: Float = 0, startX: Float = 0
  var moved: Float = 0, fired = false, active = false, pressed = false
}
var g = Gesture()
// Último toque rápido com 1 dedo, para reconhecer o toque duplo.
var lastTap: (end: Double, x: Float, y: Float)? = nil
let lock = NSLock()
// Até onde (0..1 da largura) conta como "borda esquerda" no início do gesto.
let edgeLimit: Float = Float(ProcessInfo.processInfo.environment["EDGE_LIMIT"] ?? "") ?? 0.12

func centroid(_ f: UnsafeMutablePointer<MTFinger>, _ n: Int) -> (Float, Float) {
  var x: Float = 0, y: Float = 0
  for i in 0..<n { x += f[i].normalized.pos.x; y += f[i].normalized.pos.y }
  return (x / Float(n), y / Float(n))
}

let callback: MTCallback = { _, fingers, count, ts, _ in
  let n = Int(count)
  lock.lock(); defer { lock.unlock() }
  if n == 0 {
    // Fim do gesto: decide se foi um toque (sem clique físico).
    let isTap1 = g.active && !g.pressed && g.maxFingers == 1 && ts - g.start < 0.2 && g.moved < 0.02
    if mode == "dtap1" {
      if isTap1, let last = lastTap, ts - last.end < 0.35,
         abs(g.startX - last.x) + abs(g.startY - last.y) < 0.1 {
        lastTap = nil
        if debug { print("dtap1") }
        DispatchQueue.main.async(execute: showDock)
      } else {
        lastTap = isTap1 ? (ts, g.startX, g.startY) : nil
      }
    }
    if mode == "tap3", g.active, !g.fired, g.maxFingers == 3, ts - g.start < 0.3, g.moved < 0.03 {
      DispatchQueue.main.async(execute: showDock)
    }
    g = Gesture()
    return 0
  }
  guard let f = fingers else { return 0 }
  let (x, y) = centroid(f, n)
  if !g.active { g = Gesture(start: ts, maxFingers: n, startY: y, startX: x, active: true) }
  if n > g.maxFingers { g.maxFingers = n; g.startX = x; g.startY = y }
  g.moved = max(g.moved, abs(x - g.startX) + abs(y - g.startY))
  // Clique físico durante o toque: não conta como toque, senão o clique
  // duplo comum abriria a Dock.
  if CGEventSource.buttonState(.hidSystemState, button: .left) { g.pressed = true }
  // 2 dedos que pousam na borda esquerda e deslizam para o centro,
  // espelhando o gesto da Central de Notificações na borda direita.
  if mode == "edge2", !g.fired, n == 2, g.maxFingers == 2, g.startX < edgeLimit,
     x - g.startX > 0.12, abs(y - g.startY) < 0.12 {
    g.fired = true
    if debug { print(String(format: "edge2: início x=%.2f", g.startX)) }
    DispatchQueue.main.async(execute: showDock)
  }
  if mode == "swipe4up", !g.fired, n == 4, y - g.startY > 0.15 {
    g.fired = true
    DispatchQueue.main.async(execute: showDock)
  }
  return 0
}

if !AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary) {
  print("Sem permissão de Acessibilidade: libere o dock-gesture em Ajustes > Privacidade e Segurança > Acessibilidade.")
}

let devices = MTDeviceCreateList().takeRetainedValue() as [AnyObject]
for d in devices {
  let p = Unmanaged.passUnretained(d).toOpaque()
  MTRegisterContactFrameCallback(p, callback)
  MTDeviceStart(p, 0)
}
print("dock-gesture ativo: modo \(mode), \(devices.count) dispositivo(s)")
RunLoop.main.run()
