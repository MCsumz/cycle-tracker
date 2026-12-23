// Erzeugt die App-Icons: swift tool/make_icon.swift
import AppKit

let size = 1024
func c(_ hex: Int) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}
func render(_ path: String, background: Bool, scale: CGFloat) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    if background {
        let g = CGGradient(colorsSpace: space, colors: [c(0xFF7A9A), c(0xD92B5E)] as CFArray, locations: [0, 1])!
        ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 1024), end: CGPoint(x: 1024, y: 0), options: [])
    }
    ctx.translateBy(x: 512, y: 512); ctx.scaleBy(x: scale, y: scale); ctx.translateBy(x: -512, y: -512)
    // Kalenderblatt mit zwei Ringen
    ctx.setFillColor(c(0xFFFFFF))
    ctx.addPath(CGPath(roundedRect: CGRect(x: 182, y: 150, width: 660, height: 670), cornerWidth: 120, cornerHeight: 120, transform: nil))
    ctx.fillPath()
    for x in [352, 672] as [CGFloat] {
        ctx.setFillColor(c(0xFFFFFF))
        ctx.addPath(CGPath(roundedRect: CGRect(x: x - 34, y: 740, width: 68, height: 150), cornerWidth: 34, cornerHeight: 34, transform: nil)); ctx.fillPath()
        ctx.setFillColor(c(0xB81D4C))
        ctx.addPath(CGPath(roundedRect: CGRect(x: x - 16, y: 758, width: 32, height: 114), cornerWidth: 16, cornerHeight: 16, transform: nil)); ctx.fillPath()
    }
    // Zyklusring aus Tagespunkten: rot = fruchtbar, grün = nicht
    let center = CGPoint(x: 512, y: 455)
    for i in 0..<14 {
        let a = CGFloat.pi / 2 - CGFloat(i) / 14 * 2 * .pi
        let red = (4...9).contains(i)
        ctx.setFillColor(red ? c(0xE8436E) : c(0x35B27A))
        let p = CGPoint(x: center.x + cos(a) * 225, y: center.y + sin(a) * 225)
        ctx.fillEllipse(in: CGRect(x: p.x - 36, y: p.y - 36, width: 72, height: 72))
    }
    // Tropfen
    let d = CGMutablePath()
    d.move(to: CGPoint(x: 512, y: 590))
    d.addCurve(to: CGPoint(x: 422, y: 420), control1: CGPoint(x: 490, y: 540), control2: CGPoint(x: 422, y: 480))
    d.addArc(center: CGPoint(x: 512, y: 420), radius: 90, startAngle: .pi, endAngle: 0, clockwise: false)
    d.addCurve(to: CGPoint(x: 512, y: 590), control1: CGPoint(x: 602, y: 480), control2: CGPoint(x: 534, y: 540))
    ctx.setFillColor(c(0xD92B5E)); ctx.addPath(d); ctx.fillPath()
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}
render("assets/icon.png", background: true, scale: 1)
render("assets/icon_foreground.png", background: false, scale: 0.95)
