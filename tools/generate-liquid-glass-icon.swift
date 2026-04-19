import AppKit

let arguments = CommandLine.arguments
guard arguments.count > 1 else {
  fputs("Uso: swift generate-liquid-glass-icon.swift /caminho/saida.png\n", stderr)
  exit(1)
}

let outputPath = arguments[1]
let size = CGSize(width: 1024, height: 1024)
let image = NSImage(size: size)

image.lockFocus()
guard let ctx = NSGraphicsContext.current?.cgContext else {
  fputs("Nao foi possivel iniciar o contexto grafico.\n", stderr)
  exit(1)
}

let rect = CGRect(origin: .zero, size: size)
ctx.setFillColor(NSColor(calibratedRed: 0.05, green: 0.08, blue: 0.13, alpha: 1).cgColor)
ctx.fill(rect)

func drawGradient(in rect: CGRect, colors: [NSColor], alpha: CGFloat = 1) {
  let cgColors = colors.map { $0.withAlphaComponent(alpha).cgColor } as CFArray
  let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cgColors, locations: [0, 1])!
  ctx.saveGState()
  ctx.addPath(CGPath(ellipseIn: rect, transform: nil))
  ctx.clip()
  ctx.drawRadialGradient(
    gradient,
    startCenter: CGPoint(x: rect.midX - rect.width * 0.18, y: rect.midY + rect.height * 0.12),
    startRadius: 18,
    endCenter: CGPoint(x: rect.midX, y: rect.midY),
    endRadius: rect.width * 0.6,
    options: [.drawsAfterEndLocation]
  )
  ctx.restoreGState()
}

drawGradient(
  in: CGRect(x: 140, y: 150, width: 744, height: 744),
  colors: [
    NSColor(calibratedRed: 0.71, green: 0.89, blue: 1.0, alpha: 0.95),
    NSColor(calibratedRed: 0.40, green: 0.64, blue: 1.0, alpha: 0.20)
  ]
)

drawGradient(
  in: CGRect(x: 250, y: 280, width: 520, height: 520),
  colors: [
    NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.95, alpha: 0.54),
    NSColor(calibratedRed: 0.62, green: 0.94, blue: 0.96, alpha: 0.10)
  ]
)

ctx.saveGState()
let glassPath = NSBezierPath(roundedRect: NSRect(x: 220, y: 220, width: 584, height: 584), xRadius: 164, yRadius: 164).cgPath
ctx.addPath(glassPath)
ctx.setFillColor(NSColor.white.withAlphaComponent(0.14).cgColor)
ctx.fillPath()
ctx.addPath(glassPath)
ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.24).cgColor)
ctx.setLineWidth(8)
ctx.strokePath()
ctx.restoreGState()

let inner = NSBezierPath(roundedRect: NSRect(x: 310, y: 310, width: 404, height: 404), xRadius: 110, yRadius: 110).cgPath
ctx.saveGState()
ctx.addPath(inner)
ctx.setFillColor(NSColor.black.withAlphaComponent(0.14).cgColor)
ctx.fillPath()
ctx.restoreGState()

let topStroke = NSBezierPath()
topStroke.move(to: NSPoint(x: 320, y: 640))
topStroke.curve(to: NSPoint(x: 690, y: 680), controlPoint1: NSPoint(x: 420, y: 710), controlPoint2: NSPoint(x: 610, y: 710))
ctx.saveGState()
ctx.addPath(topStroke.cgPath)
ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.46).cgColor)
ctx.setLineWidth(20)
ctx.setLineCap(.round)
ctx.strokePath()
ctx.restoreGState()

let bars: [CGRect] = [
  CGRect(x: 345, y: 470, width: 80, height: 150),
  CGRect(x: 472, y: 410, width: 80, height: 210),
  CGRect(x: 599, y: 350, width: 80, height: 270)
]

for (index, bar) in bars.enumerated() {
  let path = NSBezierPath(roundedRect: bar, xRadius: 30, yRadius: 30).cgPath
  ctx.saveGState()
  ctx.addPath(path)
  let barGradient = CGGradient(
    colorsSpace: CGColorSpaceCreateDeviceRGB(),
    colors: [
      NSColor.white.withAlphaComponent(0.72).cgColor,
      NSColor(calibratedRed: 0.56, green: 0.84, blue: 1.0, alpha: 0.46).cgColor
    ] as CFArray,
    locations: [0, 1]
  )!
  ctx.clip()
  ctx.drawLinearGradient(
    barGradient,
    start: CGPoint(x: bar.minX, y: bar.maxY),
    end: CGPoint(x: bar.maxX, y: bar.minY),
    options: []
  )
  ctx.restoreGState()

  ctx.saveGState()
  ctx.addPath(path)
  ctx.setStrokeColor(NSColor.white.withAlphaComponent(index == 1 ? 0.42 : 0.24).cgColor)
  ctx.setLineWidth(4)
  ctx.strokePath()
  ctx.restoreGState()
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = size
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
image.draw(in: NSRect(origin: .zero, size: size))
NSGraphicsContext.restoreGraphicsState()

guard let data = rep.representation(using: .png, properties: [:]) else {
  fputs("Nao foi possivel gerar PNG.\n", stderr)
  exit(1)
}

try data.write(to: URL(fileURLWithPath: outputPath))

private extension NSBezierPath {
  var cgPath: CGPath {
    let path = CGMutablePath()
    var points = [NSPoint](repeating: .zero, count: 3)
    for i in 0..<elementCount {
      switch element(at: i, associatedPoints: &points) {
      case .moveTo:
        path.move(to: points[0])
      case .lineTo:
        path.addLine(to: points[0])
      case .curveTo:
        path.addCurve(to: points[2], control1: points[0], control2: points[1])
      case .closePath:
        path.closeSubpath()
      @unknown default:
        break
      }
    }
    return path
  }
}
