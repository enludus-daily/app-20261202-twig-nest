import Foundation

// 巣づくりの決まり（画面から切り離して、テストできる形にする）。
// 横から見た木の股に、材料を上から落として積む。地面の代わりに「高さの地図」（列ごとのいちばん上の高さ）を持つ。
// 数字は先に Python で試作して決めた（README「うれしい・怖いを数字で」）。

/// 決まった種から同じ並びを出す乱数（SplitMix64）
struct SeededRandom: Codable, Equatable, Sendable {
    var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// 0 以上 1 未満
    mutating func double() -> Double { Double(next() >> 11) * (1.0 / 9_007_199_254_740_992.0) }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) }
}

/// 材料
enum Kind: Int, Codable, CaseIterable, Sendable, Hashable {
    case twig, curve, leaf, moss, feather
    /// Pro の材料
    case down, bark, silk

    static let free: [Kind] = [.twig, .curve, .leaf, .moss, .feather]
    static let proOnly: [Kind] = [.down, .bark, .silk]

    var length: Double { [12.0, 11.0, 7.0, 5.0, 5.0, 4.0, 9.0, 8.0][rawValue] }
    var thick: Double { [1.2, 1.2, 0.6, 1.6, 0.5, 0.9, 1.0, 0.3][rawValue] }
    /// 形を保つ（小枝・木の皮）か、下に沿う（葉・苔・羽・綿毛・糸）か
    var rigid: Bool { self == .twig || self == .curve || self == .bark }
    var baseHold: Double { [0.55, 0.55, 0.25, 0.45, 0.10, 0.20, 0.70, 0.35][rawValue] }
    /// 風の受けやすさ
    var windK: Double { [0.8, 0.8, 1.2, 0.5, 1.6, 1.0, 0.6, 0.4][rawValue] }
    /// 器の底にあるときのふかふか点
    var softness: Double { [0, 0, 1.0, 0.8, 1.6, 1.8, 0, 0.3][rawValue] }
    /// くっつく（近くの材料を留める）
    var sticky: Bool { self == .moss || self == .silk }
    /// 沿うものが滑り出す傾き
    var slipLimit: Double { self == .leaf ? 0.35 : 0.9 }
}

/// 木の股の形（横から見た 2 本の枝）
struct Tree: Codable, Equatable, Sendable {
    var cx: Double
    var spread: Double
    var slopeL: Double
    var slopeR: Double
    var base: Double = 10
    /// 枝のこぶ（位置, 高さ）
    var knotX: Double?
    var knotH: Double = 0

    static let width = 60
    static let none = -1e9

    func heights() -> [Double] {
        var h = [Double](repeating: Tree.none, count: Tree.width)
        for c in 0..<Tree.width {
            let x = Double(c) + 0.5
            let d = x - cx
            if d >= -spread && d <= spread {
                h[c] = base + abs(d) * (d < 0 ? slopeL : slopeR)
            }
        }
        if let kx = knotX {
            for c in 0..<Tree.width where abs(Double(c) + 0.5 - kx) < 1.5 && h[c] > Tree.none {
                h[c] += knotH
            }
        }
        return h
    }
}

/// 落とした材料 1 つ（落ちて止まった場所）
struct Piece: Codable, Equatable, Sendable {
    var kind: Kind
    var x: Double
    var angle: Int
    var y: Double = 0
    var cols: [Int] = []
    var bottom: [Int: Double] = [:]
    var top: [Int: Double] = [:]
    var contactL = 0
    var contactR = 0
    var onBase = false
    var lost = false
}

/// 傾き（度）。回すボタンで順に変わる
let angleSteps = [-40, -20, 0, 20, 40]

enum Physics {
    /// 形を保つ材料の、列ごとの下の高さのずれ
    static func profile(_ kind: Kind, x: Double, angle: Int) -> [(Int, Double)] {
        let t = Double(angle) * .pi / 180
        let half = kind.length / 2 * cos(t)
        let c0 = max(0, Int(floor(x - half)))
        let c1 = min(Tree.width - 1, Int(floor(x + half)))
        guard c0 <= c1 else { return [] }
        var out: [(Int, Double)] = []
        for c in c0...c1 {
            let cxp = Double(c) + 0.5
            var dy = (cxp - x) * tan(t)
            if kind == .curve {
                let u = (cxp - x) / max(half, 0.1)
                dy += 2.0 * u * u
            }
            out.append((c, dy))
        }
        return out
    }

    /// 材料を落として止める。h を書き換える
    static func place(_ h: inout [Double], base: [Double], piece p: inout Piece) {
        let kind = p.kind
        var x = p.x
        if kind.rigid {
            for _ in 0..<10 {
                let prof = profile(kind, x: x, angle: p.angle)
                let sup = prof.filter { h[$0.0] > Tree.none }
                if sup.isEmpty { p.lost = true; return }
                let y = sup.map { h[$0.0] - $0.1 }.max() ?? 0
                let cont = sup.filter { h[$0.0] - $0.1 >= y - 1.0 }.map { $0.0 }
                let left = cont.contains { Double($0) + 0.5 <= x + 0.6 }
                let right = cont.contains { Double($0) + 0.5 >= x - 0.6 }
                if left && right {
                    p.x = x
                    p.y = y
                    p.cols = prof.map { $0.0 }
                    for (c, dy) in prof {
                        p.bottom[c] = y + dy
                        p.top[c] = y + dy + kind.thick
                        h[c] = max(h[c], y + dy + kind.thick)
                    }
                    p.contactL = cont.min() ?? 0
                    p.contactR = cont.max() ?? 0
                    p.onBase = prof.contains { item in
                        let c = item.0
                        return base[c] > Tree.none && cont.contains(c) && abs(base[c] - (y + item.1)) < 0.35
                    }
                    return
                }
                // 支えのない側へ傾いて滑る
                x += right ? -1.5 : 1.5
            }
            p.lost = true
        } else {
            let half = kind.length / 2
            for _ in 0..<12 {
                let c0 = Int(floor(x - half))
                let c1 = Int(floor(x + half))
                let cols = c0 <= c1 ? (c0...c1).filter { $0 >= 0 && $0 < Tree.width } : []
                let sup = cols.filter { h[$0] > Tree.none }
                if sup.isEmpty || sup.count < max(1, cols.count / 2) { p.lost = true; return }
                let slope = (h[sup[sup.count - 1]] - h[sup[0]]) / Double(max(1, sup.count))
                if abs(slope) > kind.slipLimit {
                    x += slope > 0 ? -1.0 : 1.0
                    continue
                }
                p.x = x
                p.cols = sup
                for c in sup {
                    p.bottom[c] = h[c]
                    h[c] += kind.thick
                    p.top[c] = h[c]
                }
                p.y = p.bottom.values.min() ?? 0
                p.contactL = sup[0]
                p.contactR = sup[sup.count - 1]
                p.onBase = sup.contains { abs(base[$0] - (p.bottom[$0] ?? 0)) < 0.35 }
                return
            }
            p.lost = true
        }
    }
}

/// 巣（木の股と、積んだ材料と、卵の場所）
struct Nest: Codable, Equatable, Sendable {
    let tree: Tree
    private(set) var pieces: [Piece] = []
    /// 卵のある列（最初の夜に産む）
    var egg: Int?
    private(set) var h: [Double]
    let base: [Double]

    enum CodingKeys: String, CodingKey { case tree, pieces, egg }

    init(tree: Tree) {
        self.tree = tree
        base = tree.heights()
        h = base
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tree = try c.decode(Tree.self, forKey: .tree)
        base = tree.heights()
        h = base
        pieces = try c.decode([Piece].self, forKey: .pieces)
        egg = try c.decodeIfPresent(Int.self, forKey: .egg)
        rebuild()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(tree, forKey: .tree)
        try c.encode(pieces.map { Piece(kind: $0.kind, x: $0.x, angle: $0.angle) }, forKey: .pieces)
        try c.encodeIfPresent(egg, forKey: .egg)
    }

    /// 残った材料を、置いた順に落とし直す（下が抜けると上が崩れる）
    mutating func rebuild() {
        var hh = base
        var kept: [Piece] = []
        for p in pieces {
            var q = Piece(kind: p.kind, x: p.x, angle: p.angle)
            Physics.place(&hh, base: base, piece: &q)
            if !q.lost { kept.append(q) }
        }
        pieces = kept
        h = hh
    }

    /// 落とす。止まった材料を返す（lost なら木から落ちた）
    @discardableResult
    mutating func drop(_ kind: Kind, x: Double, angle: Int) -> Piece {
        var p = Piece(kind: kind, x: x, angle: angle)
        Physics.place(&h, base: base, piece: &p)
        if !p.lost { pieces.append(p) }
        return p
    }

    /// 落とす前の見込み（影の表示）
    func preview(_ kind: Kind, x: Double, angle: Int) -> Piece {
        var hh = h
        var p = Piece(kind: kind, x: x, angle: angle)
        Physics.place(&hh, base: base, piece: &p)
        return p
    }

    /// 器：卵のある列と深さ（材料でできた縁の低いほう − 底）
    func cup() -> (col: Int, depth: Double) {
        let lo = max(0, Int(tree.cx - tree.spread))
        let hi = min(Tree.width - 1, Int(tree.cx + tree.spread))
        let cands = (lo...hi).filter { h[$0] > Tree.none }
        guard !cands.isEmpty else { return (0, 0) }
        var ex: Int
        if let e = egg, h[e] > Tree.none {
            ex = e
        } else {
            // 最初に産む場所は股の真ん中の近く
            let mid = cands.filter { abs(Double($0) + 0.5 - tree.cx) <= 5 }
            ex = (mid.isEmpty ? cands : mid).min { a, b in
                if h[a] != h[b] { return h[a] < h[b] }
                return abs(Double(a) + 0.5 - tree.cx) < abs(Double(b) + 0.5 - tree.cx)
            } ?? cands[0]
        }
        // 低いほうへ転がる
        for _ in 0..<Tree.width {
            let l = ex > 0 ? h[ex - 1] : Tree.none
            let r = ex < Tree.width - 1 ? h[ex + 1] : Tree.none
            if l > Tree.none && l < h[ex] - 0.05 && (r <= Tree.none || l <= r) {
                ex -= 1
            } else if r > Tree.none && r < h[ex] - 0.05 {
                ex += 1
            } else {
                break
            }
        }
        let hh = h
        let bb = base
        func material(_ c: Int) -> Bool { hh[c] > Tree.none && hh[c] > bb[c] + 0.3 }
        let rl = (max(0, ex - 9)..<ex).filter(material).map { hh[$0] }.max() ?? hh[ex]
        let rr = ((ex + 1)..<max(ex + 1, min(Tree.width, ex + 10))).filter(material).map { hh[$0] }.max() ?? hh[ex]
        return (ex, max(0, min(rl, rr) - hh[ex]))
    }

    /// 材料ごとの (留まる強さ, 風にさらされる割合)
    func holds() -> [(hold: Double, exposure: Double)] {
        var res: [(hold: Double, exposure: Double)] = []
        for (i, p) in pieces.enumerated() {
            var cov = 0
            let later = pieces[(i + 1)...]
            for c in p.cols {
                let t = p.top[c] ?? 0
                if later.contains(where: { q in
                    guard let b = q.bottom[c] else { return false }
                    return b >= t - 0.4 && b <= t + 1.0
                }) { cov += 1 }
            }
            let cf = Double(cov) / Double(max(1, p.cols.count))
            var hold = p.kind.baseHold + 0.35 * cf
            if p.kind.rigid && Double(p.contactR - p.contactL) >= 0.55 * Double(p.cols.count) { hold += 0.15 }
            if p.kind.rigid && p.onBase && Double(p.contactL) + 0.5 < tree.cx - 2 && Double(p.contactR) + 0.5 > tree.cx + 2 {
                // 股に掛かっている
                hold += 0.3 + (p.kind == .curve ? 0.1 : 0)
            }
            for (j, q) in pieces.enumerated() where j != i && q.kind.sticky {
                let touches = p.cols.contains { c in
                    guard let qb = q.bottom[c], let qt = q.top[c], let pt = p.top[c], let pb = p.bottom[c] else { return false }
                    return abs(qb - pt) < 1.0 || abs(qt - pb) < 1.0
                }
                if touches {
                    hold += q.kind == .silk ? 0.4 : 0.3
                    break
                }
            }
            res.append((hold: min(0.95, hold), exposure: 1 - cf))
        }
        return res
    }

    /// ふかふか度（器の底の近くの、やわらかい材料）
    func softness() -> Double {
        let ex = cup().col
        var n = 0.0
        for p in pieces where p.kind.softness > 0 && p.cols.contains(where: { abs($0 - ex) <= 4 }) {
            n += p.kind.softness
        }
        return n
    }

    /// 巣の強さ（0〜100）
    func strength() -> Int {
        let hs = holds()
        guard !hs.isEmpty else { return 0 }
        let avg = hs.map { $0.hold }.reduce(0, +) / Double(hs.count)
        return Int((avg / 0.95 * 100).rounded())
    }

    func count(_ kind: Kind) -> Int { pieces.filter { $0.kind == kind }.count }

    /// 夜：風で飛ぶ・雨で流れる → 落とし直す → 卵が器に残るか
    mutating func night(wind: Wind, rain: Rain, rng: inout SeededRandom) -> NightResult {
        let hs = holds()
        var removedIdx: [Int] = []
        var washed = 0
        for (i, p) in pieces.enumerated() {
            let hold = hs[i].hold
            let exp = hs[i].exposure
            let prob = wind.force * exp * (1 - hold) * p.kind.windK
            if rng.double() < prob { removedIdx.append(i); continue }
            if p.kind == .leaf && rain.rawValue > 0 && rng.double() < Double(rain.rawValue) * 0.31 * (0.4 + 0.6 * exp) {
                removedIdx.append(i)
                washed += 1
            }
        }
        let removed = removedIdx.map { pieces[$0] }
        let gone = Set(removedIdx)
        pieces = pieces.enumerated().filter { !gone.contains($0.offset) }.map { $0.element }
        rebuild()
        egg = cup().col
        let result = cup()
        egg = result.col
        let need = wind.need * (0.75 + 0.5 * rng.double()) + (rain == .heavy ? 0.4 : 0)
        return NightResult(wind: wind, rain: rain, removed: removed, washed: washed, depth: result.depth, need: need, eggSafe: result.depth >= need)
    }
}

enum Wind: Int, Codable, Sendable {
    case calm, breeze, gale
    var force: Double { [0.15, 0.4, 0.75][rawValue] }
    /// 卵が残るのに要る器の深さ（の目安）
    var need: Double { [0.6, 1.4, 2.0][rawValue] }
}

enum Rain: Int, Codable, Sendable {
    case none, light, heavy
}

struct NightResult: Equatable, Sendable {
    var wind: Wind
    var rain: Rain
    var removed: [Piece]
    var washed: Int
    var depth: Double
    var need: Double
    var eggSafe: Bool
    var blown: Int { removed.count - washed }
}

/// 5 夜の天気（日付の種で決まる。強風は 1〜2 夜、最初の夜は強風にしない）
struct Forecast: Codable, Equatable, Sendable {
    var wind: [Wind]
    var rain: [Rain]

    static let nights = 5

    init(seed: UInt64, calm: Bool = false) {
        var r = SeededRandom(seed: seed &* 7 &+ 3)
        let gales = 1 + r.int(2)
        var w = [Wind](repeating: .calm, count: Forecast.nights)
        var idx = [1, 2, 3, 4]
        for _ in 0..<gales {
            let j = r.int(idx.count)
            w[idx.remove(at: j)] = .gale
        }
        for i in 0..<Forecast.nights where w[i] == .calm {
            w[i] = r.double() < 0.5 ? .breeze : .calm
        }
        var rn: [Rain] = []
        for _ in 0..<Forecast.nights {
            if r.double() < 0.45 {
                rn.append(r.double() < 0.3 ? .heavy : .light)
            } else {
                rn.append(.none)
            }
        }
        if calm {
            // のんびり（Pro）：雨なし・強風なし
            w = w.map { $0 == .gale ? .breeze : $0 }
            rn = rn.map { _ in .none }
        }
        wind = w
        rain = rn
    }
}

/// 1 日に落とす 8 個の材料（日付の種と日で決まる）
enum Bag {
    static let perDay = 8

    static func make(seed: UInt64, day: Int, pro: Bool = false) -> [Kind] {
        var r = SeededRandom(seed: seed &* 31 &+ UInt64(day))
        var b: [Kind] = [.twig, .twig, .twig, .curve, .leaf, .moss, .feather]
        let extra: [Kind] = [.twig, .curve, .leaf, .leaf, .moss, .feather]
        b.append(extra[r.int(extra.count)])
        for i in stride(from: b.count - 1, to: 0, by: -1) {
            let j = r.int(i + 1)
            b.swapAt(i, j)
        }
        if pro {
            // Pro の材料を 1 つ（小枝の 1 本と入れ替え）
            if let k = b.firstIndex(of: .twig) { b[k] = Kind.proOnly[r.int(3)] }
        }
        return b
    }
}
