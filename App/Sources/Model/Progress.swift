import Foundation

/// 遊び方
enum RunKind: Codable, Equatable, Hashable, Sendable {
    /// 今日の木（日付で木・天気・材料が決まる。だれでも同じ）
    case daily(String)
    /// 自由に組む（毎回ちがう木）
    case free
    /// 過去の日の木（Pro）
    case past(String)
    /// のんびり（Pro。雨なし・強風なし）
    case calm

    var isDaily: Bool { if case .daily = self { return true } else { return false } }
}

enum Phase: String, Codable, Sendable {
    /// 材料を落としている
    case building
    /// 8 個を積んだ。夜を待つ
    case dusk
    /// 夜が明けた（結果を見ている）
    case morning
    /// 5 夜を越えて、ひなが生まれた
    case hatched
    /// 卵が転がり出た
    case failed
}

/// 1 夜の記録
struct NightLog: Codable, Equatable, Sendable {
    var wind: Wind
    var rain: Rain
    var blown: Int
    var washed: Int
    var depth: Double
    var safe: Bool
}

/// 遊んでいる途中の全部（1 日の終わりに保存する）
struct RunState: Codable, Equatable, Sendable {
    var kind: RunKind
    var seed: UInt64
    var treeID: Int
    var nest: Nest
    var forecast: Forecast
    var day = 0
    var bag: [Kind]
    var index = 0
    var cursorX: Double
    var angleIndex = 2
    var phase: Phase = .building
    var nights: [NightLog] = []
    var lostPieces = 0
    var proPool = false
    var birdID: Int?
    var nightRng: SeededRandom

    init(kind: RunKind, seed: UInt64, pro: Bool = false) {
        self.kind = kind
        self.seed = seed
        let isDaily = kind.isDaily
        let info = TreeInfo.pick(seed: seed, pro: pro && !isDaily)
        treeID = info.id
        nest = Nest(tree: info.shape)
        var calm = false
        if case .calm = kind { calm = true }
        forecast = Forecast(seed: seed, calm: calm)
        let usePro = pro && !isDaily
        proPool = usePro
        bag = Bag.make(seed: seed, day: 0, pro: usePro)
        cursorX = info.shape.cx
        nightRng = SeededRandom(seed: seed &* 99 &+ 1)
    }

    var tree: TreeInfo { TreeInfo.all[treeID] }
    var angle: Int { angleSteps[angleIndex] }
    var current: Kind? { phase == .building && index < bag.count ? bag[index] : nil }
    var remaining: ArraySlice<Kind> { index < bag.count ? bag[index...] : [] }
    var galesSurvived: Int { nights.filter { $0.wind == .gale && $0.safe }.count }
    var finished: Bool { phase == .hatched || phase == .failed }
    var eggLaid: Bool { !nights.isEmpty || nest.egg != nil }

    /// 動かせる範囲（木の股の少し外まで）
    var minX: Double { nest.tree.cx - nest.tree.spread - 3 }
    var maxX: Double { nest.tree.cx + nest.tree.spread + 3 }

    mutating func move(_ dx: Double) {
        cursorX = min(maxX, max(minX, ((cursorX + dx) * 2).rounded() / 2))
    }

    mutating func setX(_ x: Double) {
        cursorX = min(maxX, max(minX, (x * 2).rounded() / 2))
    }

    mutating func rotate() { angleIndex = (angleIndex + 1) % angleSteps.count }

    /// 今の材料を落とす
    @discardableResult
    mutating func drop() -> Piece? {
        guard let k = current else { return nil }
        let p = nest.drop(k, x: cursorX, angle: k.rigid ? angle : 0)
        if p.lost { lostPieces += 1 }
        index += 1
        if index >= bag.count { phase = .dusk }
        return p
    }

    /// 夜を越す
    mutating func night() -> NightResult? {
        guard phase == .dusk else { return nil }
        let r = nest.night(wind: forecast.wind[day], rain: forecast.rain[day], rng: &nightRng)
        nights.append(NightLog(wind: r.wind, rain: r.rain, blown: r.blown, washed: r.washed, depth: r.depth, safe: r.eggSafe))
        if !r.eggSafe {
            phase = .failed
        } else if day >= Forecast.nights - 1 {
            phase = .hatched
            birdID = Bird.hatch(traits, pro: proPool).id
        } else {
            phase = .morning
        }
        return r
    }

    /// 次の朝の材料
    mutating func nextDay() {
        guard phase == .morning else { return }
        day += 1
        bag = Bag.make(seed: seed, day: day, pro: proPool)
        index = 0
        phase = .building
    }

    var traits: NestTraits { NestTraits(nest: nest, galesSurvived: galesSurvived) }
}

struct DayRecord: Codable, Equatable, Sendable {
    /// 越えた夜の数（5 でひな）
    var nights: Int
    var birdID: Int?
    var strength: Int
}

/// 保存するもの（1 日の終わり＝夜が明けたときと、遊び終わりだけ書く）
struct SaveData: Codable, Equatable, Sendable {
    var streak = 0
    var bestStreak = 0
    var lastDaily: String?
    var days: [String: DayRecord] = [:]
    /// 生まれたひな（id → 数）
    var birds: [Int: Int] = [:]
    var hatchedTotal = 0
    var playedTotal = 0
    var piecesTotal = 0
    var galesTotal = 0
    var tutorialDone = false
    /// 途中の遊び（夜が明けるたびに書く。続きから遊べる）
    var current: RunState?

    mutating func recordDaily(day: String, yesterday: String, record: DayRecord) -> (streak: Int, newBest: Bool) {
        let already = days[day] != nil
        if let old = days[day], old.nights >= record.nights {
            // 2 回目以降は良いほうを残す
        } else {
            days[day] = record
        }
        if !already {
            streak = (lastDaily == yesterday || lastDaily == day) ? streak + 1 : 1
            lastDaily = day
        }
        let newBest = streak > bestStreak
        bestStreak = max(bestStreak, streak)
        return (streak, newBest)
    }

    /// 開いたとき：昨日も今日も遊んでいなければ連続は 0
    mutating func refreshStreak(today: String, yesterday: String) {
        if lastDaily != today && lastDaily != yesterday { streak = 0 }
    }

    static func load() -> SaveData {
        guard let data = UserDefaults.standard.data(forKey: "save"),
              let s = try? JSONDecoder().decode(SaveData.self, from: data) else { return SaveData() }
        return s
    }

    func store() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: "save") }
    }
}

enum Days {
    static func key(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    static func offset(_ date: Date, days: Int, calendar: Calendar = .current) -> String {
        key(calendar.date(byAdding: .day, value: days, to: date) ?? date, calendar: calendar)
    }

    static func number(_ key: String) -> Int {
        Int(key.replacingOccurrences(of: "-", with: "")) ?? 0
    }

    static func seed(_ key: String) -> UInt64 { UInt64(number(key)) &* 2_654_435_761 }

    static func short(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 3, let m = Int(p[1]), let d = Int(p[2]) else { return key }
        return "\(m)/\(d)"
    }
}

/// 自動の解き手（テストとデモと撮影に使う）
enum Solver {
    /// 上手な解き手：器の深さ・留まる強さ・ふかふかを見て、置き場所と傾きを選ぶ
    static func smart(_ nest: Nest, _ kind: Kind) -> (x: Double, angle: Int) {
        let t = nest.tree
        var best: (s: Double, x: Double, a: Int)?
        let lo = Int((t.cx - t.spread - 1) * 2)
        let hi = Int((t.cx + t.spread + 1) * 2)
        for xi in lo...hi {
            let x = Double(xi) / 2
            for a in kind.rigid ? angleSteps : [0] {
                var m = nest
                let p = m.drop(kind, x: x, angle: a)
                let s = p.lost ? -50 : score(m)
                if best == nil || s > best!.s { best = (s, x, a) }
            }
        }
        return (best?.x ?? t.cx, best?.a ?? 0)
    }

    static func score(_ n: Nest) -> Double {
        let d = n.cup().depth
        let hs = n.holds().map { $0.hold }.reduce(0, +)
        return 4.0 * min(d, 9) + hs * 0.5 + 0.5 * min(n.softness(), 5)
    }

    /// でたらめに落とす
    static func random(_ nest: Nest, _ kind: Kind, rng: inout SeededRandom) -> (x: Double, angle: Int) {
        let t = nest.tree
        let x = t.cx - t.spread - 2 + rng.double() * (2 * t.spread + 4)
        return (x, angleSteps[rng.int(5)])
    }
}
