import SwiftUI

/// 世界の座標（x 0〜60、y は上が大きい）を画面に写す
struct WorldMap {
    let size: CGSize
    let yBottom: Double
    let yTop: Double
    let s: CGFloat
    let ox: CGFloat

    /// 見せる幅（世界の 60 のうち、木の股を中心に 44）
    static let viewWidth: Double = 44

    init(size: CGSize, topY: Double, centerX: Double = 30) {
        self.size = size
        let top = max(46, topY)
        let sx = size.width / CGFloat(WorldMap.viewWidth)
        let sy = size.height / CGFloat(top - 2)
        let scale = min(sx, sy)
        s = scale
        ox = size.width / 2 - CGFloat(centerX) * scale
        // 縦に余る画面（ふつうの iPhone）では、余りの 4 割を下（幹）に回して、巣を画面の真ん中寄りにする
        let extra = Double(size.height / scale) - (top - 2)
        yBottom = 2 - max(0, extra) * 0.4
        yTop = top
    }

    func pt(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: ox + CGFloat(x) * s, y: size.height - CGFloat(y - yBottom) * s)
    }

    /// 画面の x から世界の x
    func worldX(_ px: CGFloat) -> Double { Double((px - ox) / s) }
}

/// 材料 1 つの形（世界の座標の Path）。置かれたもの・運んでいるもの・影で使う
enum PieceArt {
    /// 形を保つ材料の中心線
    static func centerline(kind: Kind, x: Double, y: Double, angle: Int) -> [(Double, Double)] {
        let t = Double(angle) * .pi / 180
        let half = kind.length / 2 * cos(t)
        return stride(from: -1.0, through: 1.0, by: 0.125).map { u in
            let px = x + u * half
            var dy = (px - x) * tan(t)
            if kind == .curve { dy += 2.0 * u * u }
            return (px, y + dy + kind.thick / 2)
        }
    }

    static func color(_ k: Kind) -> Color {
        switch k {
        case .twig: Theme.twig
        case .curve: Theme.twigCurve
        case .leaf: Theme.leaf
        case .moss: Theme.moss
        case .feather: Theme.feather
        case .down: Theme.down
        case .bark: Theme.barkDeep
        case .silk: Theme.silk
        }
    }

    /// 置かれた材料を描く
    static func draw(_ p: Piece, in ctx: inout GraphicsContext, map m: WorldMap, alpha: Double = 1) {
        if p.kind.rigid {
            let pts = centerline(kind: p.kind, x: p.x, y: p.y, angle: p.angle)
            drawRigid(p.kind, pts, in: &ctx, map: m, alpha: alpha)
        } else {
            let cols = p.cols.sorted()
            guard !cols.isEmpty else { return }
            var bottom: [(Double, Double)] = []
            var top: [(Double, Double)] = []
            for c in cols {
                bottom.append((Double(c) + 0.5, p.bottom[c] ?? p.y))
                top.append((Double(c) + 0.5, p.top[c] ?? p.y))
            }
            drawDrape(p.kind, bottom: bottom, top: top, in: &ctx, map: m, alpha: alpha, seed: Int(p.x * 10))
        }
    }

    /// 運んでいる・影の材料（まだ置いていない）
    static func drawLoose(_ kind: Kind, x: Double, y: Double, angle: Int, in ctx: inout GraphicsContext, map m: WorldMap, alpha: Double = 1) {
        if kind.rigid {
            drawRigid(kind, centerline(kind: kind, x: x, y: y, angle: angle), in: &ctx, map: m, alpha: alpha)
        } else {
            let half = kind.length / 2
            var b: [(Double, Double)] = []
            var t: [(Double, Double)] = []
            for i in 0...8 {
                let px = x - half + Double(i) / 8 * kind.length
                let u = (px - x) / half
                let sag = kind == .leaf ? 0.6 * (1 - u * u) : 0
                b.append((px, y - sag))
                t.append((px, y - sag + kind.thick * (kind == .leaf ? (1 - u * u) * 1.6 + 0.2 : 1)))
            }
            drawDrape(kind, bottom: b, top: t, in: &ctx, map: m, alpha: alpha, seed: Int(x * 10))
        }
    }

    static func drawRigid(_ kind: Kind, _ pts: [(Double, Double)], in ctx: inout GraphicsContext, map m: WorldMap, alpha: Double) {
        var path = Path()
        for (i, q) in pts.enumerated() {
            let p = m.pt(q.0, q.1)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        let w = CGFloat(kind.thick) * m.s
        // 影
        ctx.stroke(path.offsetBy(dx: 0, dy: w * 0.35), with: .color(Theme.barkDeep.opacity(0.25 * alpha)), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
        ctx.stroke(path, with: .color(color(kind).opacity(alpha)), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
        // 木目の明るい線
        ctx.stroke(path.offsetBy(dx: 0, dy: -w * 0.22), with: .color(Theme.barkSoft.opacity(0.55 * alpha)), style: StrokeStyle(lineWidth: max(1, w * 0.18), lineCap: .round))
        if kind == .bark {
            for i in stride(from: 2, to: pts.count - 2, by: 3) {
                let p = m.pt(pts[i].0, pts[i].1)
                var tick = Path()
                tick.move(to: CGPoint(x: p.x - w * 0.3, y: p.y - w * 0.3))
                tick.addLine(to: CGPoint(x: p.x + w * 0.2, y: p.y + w * 0.3))
                ctx.stroke(tick, with: .color(Theme.bark.opacity(alpha)), lineWidth: max(1, w * 0.15))
            }
        } else {
            // 小さな節と、端の芽
            let mid = pts[pts.count / 3]
            let p = m.pt(mid.0, mid.1)
            var bud = Path()
            bud.move(to: p)
            bud.addLine(to: CGPoint(x: p.x + w * 0.9, y: p.y - w * 1.3))
            ctx.stroke(bud, with: .color(color(kind).opacity(alpha)), style: StrokeStyle(lineWidth: max(1, w * 0.45), lineCap: .round))
        }
    }

    static func drawDrape(_ kind: Kind, bottom: [(Double, Double)], top: [(Double, Double)], in ctx: inout GraphicsContext, map m: WorldMap, alpha: Double, seed: Int) {
        guard let first = bottom.first, let last = bottom.last else { return }
        var shape = Path()
        let half = 0.5
        shape.move(to: m.pt(first.0 - half, first.1))
        for q in bottom { shape.addLine(to: m.pt(q.0, q.1)) }
        shape.addLine(to: m.pt(last.0 + half, last.1))
        for q in top.reversed() { shape.addLine(to: m.pt(q.0, q.1)) }
        shape.closeSubpath()
        switch kind {
        case .leaf:
            ctx.fill(shape, with: .color(Theme.leaf.opacity(alpha)))
            var rib = Path()
            for (i, (b, t)) in zip(bottom, top).enumerated() {
                let p = m.pt(b.0, (b.1 + t.1) / 2)
                if i == 0 { rib.move(to: p) } else { rib.addLine(to: p) }
            }
            ctx.stroke(rib, with: .color(Theme.leafSoft.opacity(0.9 * alpha)), lineWidth: max(1, m.s * 0.15))
        case .moss:
            ctx.fill(shape, with: .color(Theme.moss.opacity(alpha)))
            for (i, t) in top.enumerated() where i % 2 == (seed % 2) {
                let p = m.pt(t.0, t.1)
                let r = m.s * 0.55
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r * 1.2, width: r * 2, height: r * 2)), with: .color(Theme.mossLight.opacity(alpha)))
            }
        case .feather:
            ctx.fill(shape, with: .color(Theme.feather.opacity(alpha)))
            ctx.stroke(shape, with: .color(Theme.featherShaft.opacity(0.5 * alpha)), lineWidth: 0.6)
            var shaft = Path()
            for (i, (b, t)) in zip(bottom, top).enumerated() {
                let p = m.pt(b.0, (b.1 + t.1) / 2)
                if i == 0 { shaft.move(to: p) } else { shaft.addLine(to: p) }
            }
            ctx.stroke(shaft, with: .color(Theme.featherShaft.opacity(alpha)), lineWidth: max(1, m.s * 0.12))
        case .down:
            for (b, t) in zip(bottom, top) {
                let p = m.pt(b.0, (b.1 + t.1) / 2)
                let r = m.s * 0.8
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)), with: .color(Theme.down.opacity(0.95 * alpha)))
            }
        case .silk:
            var line = Path()
            for (i, t) in top.enumerated() {
                let p = m.pt(t.0, t.1)
                if i == 0 { line.move(to: p) } else { line.addLine(to: p) }
            }
            ctx.stroke(line, with: .color(Theme.silk.opacity(alpha)), style: StrokeStyle(lineWidth: max(1, m.s * 0.25), lineCap: .round, dash: [m.s * 0.8, m.s * 0.3]))
        default:
            ctx.fill(shape, with: .color(color(kind).opacity(alpha)))
        }
    }
}

/// 木と巣の絵（Canvas 1 枚。状態が変わったときだけ描き直す）
struct NestCanvas: View {
    /// UI テスト（-uiTestFresh）では空の若葉と花を描かない（描画を軽くして「押せない」のゆらぎを減らす。11/26 の学び）
    nonisolated(unsafe) static var simple = false

    let nest: Nest
    let bloom: Int
    /// 最後の材料を描かない（落ちる動きを上に重ねるため）
    var hideLast = false
    var ghost: Piece?
    var ghostKind: Kind?
    var showEgg = true
    var hatched = false
    var topY: Double

    var body: some View {
        Canvas { ctx, size in
            let m = WorldMap(size: size, topY: topY, centerX: nest.tree.cx)
            NestCanvas.drawSky(&ctx, size: size, seed: Int(nest.tree.cx * 7))
            NestCanvas.drawTree(&ctx, map: m, tree: nest.tree, base: nest.base, bloom: bloom)
            let pieces = hideLast ? Array(nest.pieces.dropLast()) : nest.pieces
            for p in pieces { PieceArt.draw(p, in: &ctx, map: m) }
            if let g = ghost, !g.lost {
                PieceArt.draw(g, in: &ctx, map: m, alpha: 0.32)
            }
            if showEgg, nest.egg != nil || hatched {
                let ex = nest.cup().col
                let ey = nest.h[ex]
                if hatched {
                    NestCanvas.drawChick(&ctx, at: m.pt(Double(ex) + 0.5, ey + 1.6), s: m.s)
                } else {
                    NestCanvas.drawEgg(&ctx, at: m.pt(Double(ex) + 0.5, ey + 1.5), s: m.s)
                }
            }
        }
        .accessibilityHidden(true)
    }

    static func drawSky(_ ctx: inout GraphicsContext, size: CGSize, seed: Int) {
        let rect = CGRect(origin: .zero, size: size)
        ctx.fill(Path(rect), with: .linearGradient(Gradient(colors: [Theme.skyTop, Theme.skyBottom]), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
        if simple { return }
        // 遠くの若葉のかたまり
        var r = SeededRandom(seed: UInt64(seed + 11))
        for i in 0..<14 {
            let x = r.double() * size.width
            let y = size.height * (0.15 + r.double() * 0.75)
            let rad = size.width * (0.08 + r.double() * 0.09)
            let c = i % 3 == 0 ? Theme.leafSoft : Color(hex: 0xC4E3A4)
            ctx.fill(Path(ellipseIn: CGRect(x: x - rad, y: y - rad * 0.8, width: rad * 2, height: rad * 1.6)), with: .color(c.opacity(0.55)))
        }
    }

    static func bloomColor(_ b: Int) -> Color {
        [Color.white, Theme.petal, Color(hex: 0xC8E89A), Color(hex: 0xF6DD7A)][b % 4]
    }

    static func drawTree(_ ctx: inout GraphicsContext, map m: WorldMap, tree: Tree, base: [Double], bloom: Int) {
        let fork = m.pt(tree.cx, tree.base)
        // 幹
        var trunk = Path()
        trunk.move(to: CGPoint(x: fork.x - m.s * 3.2, y: m.size.height + 4))
        trunk.addQuadCurve(to: CGPoint(x: fork.x - m.s * 1.6, y: fork.y + m.s * 2.6), control: CGPoint(x: fork.x - m.s * 2.0, y: fork.y + m.s * 8))
        trunk.addLine(to: CGPoint(x: fork.x + m.s * 1.6, y: fork.y + m.s * 2.6))
        trunk.addQuadCurve(to: CGPoint(x: fork.x + m.s * 3.6, y: m.size.height + 4), control: CGPoint(x: fork.x + m.s * 2.4, y: fork.y + m.s * 8))
        trunk.closeSubpath()
        ctx.fill(trunk, with: .color(Theme.bark))
        // 2 本の枝（上の線が巣の土台）
        for side in [-1.0, 1.0] {
            let slope = side < 0 ? tree.slopeL : tree.slopeR
            let endX = tree.cx + side * (tree.spread + 1.5)
            let endY = tree.base + (tree.spread + 1.5) * slope
            var arm = Path()
            arm.move(to: m.pt(tree.cx, tree.base))
            arm.addLine(to: m.pt(endX, endY))
            arm.addLine(to: m.pt(endX + side * 4, endY + 3.5 * slope + 1))
            arm.addLine(to: m.pt(endX + side * 4, endY + 3.5 * slope - 0.6))
            arm.addLine(to: m.pt(endX, endY - 2.0))
            arm.addLine(to: m.pt(tree.cx + side * 1.2, tree.base - 3.4))
            arm.addLine(to: m.pt(tree.cx, tree.base - 3.0))
            arm.closeSubpath()
            ctx.fill(arm, with: .color(Theme.bark))
            // 枝の上の明るい縁
            var rim = Path()
            rim.move(to: m.pt(tree.cx, tree.base - 0.1))
            rim.addLine(to: m.pt(endX, endY - 0.1))
            ctx.stroke(rim, with: .color(Theme.barkSoft.opacity(0.8)), style: StrokeStyle(lineWidth: max(1, m.s * 0.3), lineCap: .round))
            if simple { continue }
            // 枝先の若葉と花
            let tip = m.pt(endX + side * 4.5, endY + 3.5 * slope + 0.5)
            for k in 0..<5 {
                let a = Double(k) * 1.3 + (side < 0 ? 0.4 : 1.1)
                let c = CGPoint(x: tip.x + CGFloat(cos(a)) * m.s * 2.4, y: tip.y + CGFloat(sin(a)) * m.s * 1.8)
                let r = m.s * (1.5 + Double(k % 2) * 0.6)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r * 0.6, width: r * 2, height: r * 1.2)), with: .color(k % 2 == 0 ? Theme.leaf : Theme.mossLight))
            }
            for k in 0..<4 {
                let c = CGPoint(x: tip.x + CGFloat(k - 2) * m.s * 1.4, y: tip.y - m.s * CGFloat(1.5 + Double(k % 2)))
                drawFlower(&ctx, at: c, r: m.s * 0.55, color: bloomColor(bloom))
            }
        }
        // こぶ
        if let kx = tree.knotX {
            let c = m.pt(kx, base[max(0, min(59, Int(kx)))] - 0.6)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - m.s, y: c.y - m.s * 0.7, width: m.s * 2, height: m.s * 1.4)), with: .color(Theme.barkDeep))
        }
    }

    static func drawFlower(_ ctx: inout GraphicsContext, at c: CGPoint, r: CGFloat, color: Color) {
        for i in 0..<5 {
            let a = Double(i) / 5 * 2 * .pi
            let p = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - r * 0.7, y: p.y - r * 0.7, width: r * 1.4, height: r * 1.4)), with: .color(color))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.45, y: c.y - r * 0.45, width: r * 0.9, height: r * 0.9)), with: .color(Theme.gold))
    }

    static func drawEgg(_ ctx: inout GraphicsContext, at c: CGPoint, s: CGFloat) {
        let w = s * 2.6
        let h = s * 3.1
        let rect = CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h)
        ctx.fill(Path(ellipseIn: rect.offsetBy(dx: s * 0.2, dy: s * 0.3)), with: .color(Theme.barkDeep.opacity(0.25)))
        ctx.fill(Path(ellipseIn: rect), with: .color(Theme.egg))
        for (dx, dy, r) in [(-0.3, -0.5, 0.22), (0.35, 0.1, 0.18), (-0.1, 0.6, 0.15), (0.4, -0.7, 0.12)] {
            let p = CGPoint(x: c.x + CGFloat(dx) * s, y: c.y + CGFloat(dy) * s)
            ctx.fill(Path(ellipseIn: CGRect(x: p.x - CGFloat(r) * s, y: p.y - CGFloat(r) * s, width: CGFloat(r) * 2 * s, height: CGFloat(r) * 2 * s)), with: .color(Theme.eggSpot))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - w * 0.28, y: c.y - h * 0.36, width: w * 0.22, height: h * 0.18)), with: .color(.white.opacity(0.8)))
    }

    static func drawChick(_ ctx: inout GraphicsContext, at c: CGPoint, s: CGFloat) {
        let r = s * 1.7
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r * 0.9, width: r * 2, height: r * 1.8)), with: .color(Color(hex: 0xF3E1A6)))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - s * 0.7, y: c.y - s * 0.6, width: s * 0.35, height: s * 0.35)), with: .color(Theme.ink))
        var beak = Path()
        beak.move(to: CGPoint(x: c.x + s * 0.1, y: c.y - s * 0.4))
        beak.addLine(to: CGPoint(x: c.x + s * 1.0, y: c.y - s * 0.15))
        beak.addLine(to: CGPoint(x: c.x + s * 0.1, y: c.y + s * 0.1))
        ctx.fill(beak, with: .color(Theme.gold))
    }
}

/// 小鳥（材料を運ぶ）。まるい体・小さなくちばし
struct CarrierBird: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            // しっぽ
            var tail = Path()
            tail.move(to: CGPoint(x: w * 0.18, y: h * 0.5))
            tail.addLine(to: CGPoint(x: 0, y: h * 0.32))
            tail.addLine(to: CGPoint(x: w * 0.04, y: h * 0.58))
            tail.closeSubpath()
            ctx.fill(tail, with: .color(Color(hex: 0x6F8A9A)))
            // 体
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.12, y: h * 0.18, width: w * 0.7, height: h * 0.66)), with: .color(Color(hex: 0x7FA3B5)))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.3, y: h * 0.45, width: w * 0.46, height: h * 0.36)), with: .color(Color(hex: 0xF2EEDF)))
            // 羽
            var wing = Path()
            wing.move(to: CGPoint(x: w * 0.3, y: h * 0.38))
            wing.addQuadCurve(to: CGPoint(x: w * 0.62, y: h * 0.1), control: CGPoint(x: w * 0.36, y: h * 0.05))
            wing.addQuadCurve(to: CGPoint(x: w * 0.3, y: h * 0.38), control: CGPoint(x: w * 0.56, y: h * 0.36))
            ctx.fill(wing, with: .color(Color(hex: 0x5C7E90)))
            // 目とくちばし
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.64, y: h * 0.32, width: w * 0.07, height: w * 0.07)), with: .color(Theme.ink))
            var beak = Path()
            beak.move(to: CGPoint(x: w * 0.8, y: h * 0.42))
            beak.addLine(to: CGPoint(x: w * 0.96, y: h * 0.5))
            beak.addLine(to: CGPoint(x: w * 0.8, y: h * 0.56))
            ctx.fill(beak, with: .color(Theme.gold))
        }
        .accessibilityHidden(true)
    }
}

/// 図鑑・結果のひな（鳥の色で描く）
struct BirdBadge: View {
    let bird: Bird
    var known = true

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            let body = known ? Color(hex: bird.body) : Theme.leafSoft
            let belly = known ? Color(hex: bird.belly) : Theme.leafPaper
            let accent = known ? Color(hex: bird.accent) : Theme.leafSoft
            // 巣
            var nest = Path()
            nest.addEllipse(in: CGRect(x: w * 0.1, y: h * 0.66, width: w * 0.8, height: h * 0.26))
            ctx.fill(nest, with: .color(known ? Theme.twig : Theme.leafSoft))
            for i in 0..<6 {
                var t = Path()
                let x = w * (0.14 + Double(i) * 0.13)
                t.move(to: CGPoint(x: x, y: h * 0.7))
                t.addLine(to: CGPoint(x: x + w * 0.14, y: h * 0.86))
                ctx.stroke(t, with: .color(known ? Theme.barkSoft : Theme.leafPaper), lineWidth: 1.2)
            }
            // 体
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.2, y: h * 0.22, width: w * 0.6, height: h * 0.56)), with: .color(body))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.32, y: h * 0.44, width: w * 0.36, height: h * 0.3)), with: .color(belly))
            // 頭の差し色
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.36, y: h * 0.2, width: w * 0.28, height: h * 0.12)), with: .color(accent))
            if known {
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.56, y: h * 0.36, width: w * 0.07, height: w * 0.07)), with: .color(Theme.ink))
                var beak = Path()
                beak.move(to: CGPoint(x: w * 0.7, y: h * 0.42))
                beak.addLine(to: CGPoint(x: w * 0.84, y: h * 0.47))
                beak.addLine(to: CGPoint(x: w * 0.7, y: h * 0.52))
                ctx.fill(beak, with: .color(Theme.gold))
            }
        }
        .accessibilityHidden(true)
    }
}

/// 材料の小さな札（残りの材料・説明）
struct KindIcon: View {
    let kind: Kind
    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 14
            let m = WorldMap(fixedScale: s, height: size.height)
            let y = Double(size.height / s) / 2 - kind.thick / 2 - (kind == .curve ? 1 : 0)
            PieceArt.drawLoose(kind, x: 7, y: y, angle: kind.rigid && kind != .curve ? -20 : 0, in: &ctx, map: m)
        }
        .accessibilityHidden(true)
    }
}

extension WorldMap {
    init(fixedScale s: CGFloat, height: CGFloat) {
        size = CGSize(width: s * 60, height: height)
        yBottom = 0
        yTop = Double(height / s)
        self.s = s
        ox = 0
    }
}
