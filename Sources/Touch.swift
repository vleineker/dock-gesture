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
    let isTap1 = g.active && !g.pressed && g.maxFingers == 1 && ts - g.start < 0.2 && g.moved < 0.02
    if isTap1, let last = lastTap, ts - last.end < 0.35,
       abs(g.startX - last.x) + abs(g.startY - last.y) < 0.1 {
      lastTap = nil
      if debug { print("gesto: dtap1") }
      fire(.doubleTap1)
    } else {
      lastTap = isTap1 ? (ts, g.startX, g.startY) : nil
    }
    if g.active, !g.fired, !g.pressed, g.maxFingers == 3, ts - g.start < 0.3, g.moved < 0.03 {
      if debug { print("gesto: tap3") }
      fire(.tap3)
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
  // duplo comum dispararia a ação.
  if CGEventSource.buttonState(.hidSystemState, button: .left) { g.pressed = true }
  // 2 dedos que pousam na borda esquerda e deslizam para o centro,
  // espelhando o gesto da Central de Notificações na borda direita.
  if !g.fired, n == 2, g.maxFingers == 2, g.startX < edgeLimit,
     x - g.startX > 0.12, abs(y - g.startY) < 0.12 {
    g.fired = true
    if debug { print(String(format: "gesto: edge2, início x=%.2f", g.startX)) }
    fire(.edge2)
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
