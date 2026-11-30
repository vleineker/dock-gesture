// Lê os toques do trackpad pelo framework privado MultitouchSupport e
// reconhece os gestos de GestureKind.
import Foundation
import CoreGraphics

let debug = CommandLine.arguments.contains("--debug")

typealias MTCallback = @convention(c) (Int32, UnsafeMutablePointer<MTFinger>?, Int32, Double, Int32) -> Int32

let mtLib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW)
func mtSym<T>(_ name: String) -> T { unsafeBitCast(dlsym(mtLib, name)!, to: T.self) }
let MTDeviceCreateList: @convention(c) () -> Unmanaged<CFArray> = mtSym("MTDeviceCreateList")
let MTRegisterContactFrameCallback: @convention(c) (UnsafeMutableRawPointer, MTCallback) -> Void = mtSym("MTRegisterContactFrameCallback")
let MTDeviceStart: @convention(c) (UnsafeMutableRawPointer, Int32) -> Void = mtSym("MTDeviceStart")

// Estado do gesto em andamento (o callback roda numa thread do framework).
struct Gesture {
  var start = 0.0, maxFingers = 0, startY: Float = 0, startX: Float = 0
  var moved: Float = 0, fired = false, active = false, pressed = false
}
var g = Gesture()
// Último toque rápido com 1 dedo, para reconhecer o toque duplo.
var lastTap: (end: Double, x: Float, y: Float)? = nil
// Último toque com 3 dedos, e um contador que cancela o toque simples
// adiado quando o segundo toque chega.
var lastTap3: Double? = nil
var tap3Gen = 0
let touchLock = NSLock()
// Até onde (0..1 da largura) conta como "borda esquerda" no início do gesto.
let edgeLimit: Float = Float(ProcessInfo.processInfo.environment["EDGE_LIMIT"] ?? "") ?? 0.12

func centroid(_ f: UnsafeMutablePointer<MTFinger>, _ n: Int) -> (Float, Float) {
  var x: Float = 0, y: Float = 0
  for i in 0..<n { x += f[i].normalized.pos.x; y += f[i].normalized.pos.y }
  return (x / Float(n), y / Float(n))
}

let touchCallback: MTCallback = { _, fingers, count, ts, _ in
  let n = Int(count)
  touchLock.lock(); defer { touchLock.unlock() }
  if n == 0 {
    // Fim do gesto: decide se foi um toque (sem clique físico).
    if debug, g.active {
      print(String(format: "fim: %d dedo(s), %.2f s, movimento %.3f%@", g.maxFingers, ts - g.start, g.moved, g.pressed ? ", com clique" : ""))
    }
    let isTap1 = g.active && !g.pressed && g.maxFingers == 1 && ts - g.start < 0.2 && g.moved < 0.02
    if isTap1, let last = lastTap, ts - last.end < 0.35,
       abs(g.startX - last.x) + abs(g.startY - last.y) < 0.1 {
      lastTap = nil
      if debug { print("gesto: dtap1") }
      fire(.doubleTap1)
    } else {
      lastTap = isTap1 ? (ts, g.startX, g.startY) : nil
    }
    let isTapN = g.active && !g.fired && !g.pressed && ts - g.start < 0.3 && g.moved < 0.03
    if isTapN, g.maxFingers == 3 {
      if let last = lastTap3, ts - last < 0.35 {
        lastTap3 = nil; tap3Gen += 1
        if debug { print("gesto: dtap3") }
        fire(.doubleTap3)
      } else {
        lastTap3 = ts
        // Com o toque duplo em uso, o simples espera para ver se vem outro.
        if Settings.shared.action(for: .doubleTap3) == nil {
          if debug { print("gesto: tap3") }
          fire(.tap3)
        } else {
          tap3Gen += 1
          let gen = tap3Gen
          DispatchQueue.global().asyncAfter(deadline: .now() + 0.35) {
            touchLock.lock(); defer { touchLock.unlock() }
            guard tap3Gen == gen else { return }
            if debug { print("gesto: tap3") }
            fire(.tap3)
          }
        }
      }
    } else {
      lastTap3 = nil
      if isTapN, g.maxFingers == 4 {
        if debug { print("gesto: tap4") }
        fire(.tap4)
      }
    }
    g = Gesture()
    return 0
  }
  guard let f = fingers else { return 0 }
  let (x, y) = centroid(f, n)
  if !g.active { g = Gesture(start: ts, maxFingers: n, startY: y, startX: x, active: true) }
  if n > g.maxFingers { g.maxFingers = n; g.startX = x; g.startY = y }
  // Mede o movimento só com todos os dedos no trackpad: quando eles saem
  // um de cada vez, o centro dos toques pula e pareceria um deslize.
  if n == g.maxFingers { g.moved = max(g.moved, abs(x - g.startX) + abs(y - g.startY)) }
  // Clique físico durante o toque: não conta como toque, senão o clique
  // duplo comum dispararia a ação.
  if CGEventSource.buttonState(.hidSystemState, button: .left) { g.pressed = true }
  // 2 dedos que pousam numa borda e deslizam para o centro. A da esquerda
  // espelha o gesto da Central de Notificações na borda direita. No
  // trackpad, y = 0 é a borda de baixo, perto de quem usa.
  if !g.fired, n == 2, g.maxFingers == 2 {
    let dx = x - g.startX, dy = y - g.startY
    var kind: GestureKind?
    if g.startX < edgeLimit, dx > 0.12, abs(dy) < 0.12 { kind = .edge2 }
    else if g.startY < edgeLimit, dy > 0.12, abs(dx) < 0.12 { kind = .edgeBottom2 }
    else if g.startY > 1 - edgeLimit, dy < -0.12, abs(dx) < 0.12 { kind = .edgeTop2 }
    if let kind {
      g.fired = true
      if debug { print(String(format: "gesto: \(kind.rawValue), início x=%.2f y=%.2f", g.startX, g.startY)) }
      fire(kind)
    }
  }
  return 0
}

func startTrackpads() -> Int {
  let devices = MTDeviceCreateList().takeRetainedValue() as [AnyObject]
  for d in devices {
    let p = Unmanaged.passUnretained(d).toOpaque()
    MTRegisterContactFrameCallback(p, touchCallback)
    MTDeviceStart(p, 0)
  }
  return devices.count
}
