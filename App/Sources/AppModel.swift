import Foundation
import Observation
import SwiftUI

enum Screen: Equatable { case home, play }

enum Sheet: String, Identifiable {
    case result, book, days, settings, paywall, howto
    var id: String { rawValue }
}

/// 夜の見せ方の段階
enum NightStage: Equatable { case none, dusk, storm, dawn }

/// 遊び終わりのまとめ
struct RunSummary: Equatable {
    var kind: RunKind
    var hatched: Bool
    var birdID: Int?
    var nights: Int
    var strength: Int
    var depth: Double
    var soft: Double
    var streak: Int
    var newBird: Bool
    var treeID: Int
}

@MainActor
@Observable
final class AppModel {
    // 保存
    var save: SaveData
    private let persists: Bool
    var onboarded: Bool { didSet { if persists { UserDefaults.standard.set(onboarded, forKey: "onboarded") } } }
    var soundOn: Bool { didSet { if persists { UserDefaults.standard.set(soundOn, forKey: "soundOn") } } }
    var hapticsOn: Bool { didSet { if persists { UserDefaults.standard.set(hapticsOn, forKey: "hapticsOn") } } }
    var lastPaywallDay: String? { didSet { if persists { UserDefaults.standard.set(lastPaywallDay, forKey: "lastPaywallDay") } } }

    // 画面
    var screen: Screen = .home
    var activeSheet: Sheet?
    var onboardingPage = 0
    /// 撮影中（動きを止める）
    var still = false
    /// UI テスト：動きを止め、待ちを短くする
    var calm = false
    var reduceMotion = false
    var now: Date
    let calendar = Calendar.current

    // 課金
    let purchases: PurchaseStore
    var isPro = false
    var forcePro = false

    // 遊び
    var run = RunState(kind: .free, seed: 1) {
        didSet {
            // 描くたびに計算しないよう、巣が変わったときだけ数え直す（UI テストの「押せない」を減らす。11/26 の学び）
            let nestChanged = run.nest.h != oldValue.nest.h || run.nest.egg != oldValue.nest.egg || run.day != oldValue.day
            if nestChanged { refreshStats() }
            if nestChanged || run.cursorX != oldValue.cursorX || run.angleIndex != oldValue.angleIndex || run.index != oldValue.index || run.phase != oldValue.phase {
                refreshPreview()
            }
        }
    }
    /// 器の深さ・ふかふか・強さ（巣が変わったときだけ数える）
    private(set) var stats = NestStats()
    /// 落とす前の見込み（影）
    private(set) var preview: Piece?
    var summary: RunSummary?
    var banner: String?
    var night: NightStage = .none
    var lastNight: NightResult?
    /// いちばん新しく落とした材料（落ちる動き）
    var dropCount = 0
    /// 夜に飛んでいった材料（飛んでいく動き）
    var flying: [Piece] = []
    @ObservationIgnored private var nightTask: Task<Void, Never>?

    // 手応え（振動のきっかけ）
    var pressTick = 0
    var moveTick = 0
    var rotateTick = 0
    var landTick = 0
    var softTick = 0
    var lostTick = 0
    var gustTick = 0
    var safeTick = 0
    var hatchTick = 0
    var failTick = 0

    init(persists: Bool = true, now: Date = Date()) {
        self.persists = persists
        self.now = now
        let d = UserDefaults.standard
        if persists {
            save = SaveData.load()
            onboarded = d.bool(forKey: "onboarded")
            soundOn = d.object(forKey: "soundOn") as? Bool ?? true
            hapticsOn = d.object(forKey: "hapticsOn") as? Bool ?? true
            lastPaywallDay = d.string(forKey: "lastPaywallDay")
        } else {
            save = SaveData()
            onboarded = false
            soundOn = true
            hapticsOn = true
            lastPaywallDay = nil
        }
        let bundle = Bundle.main.bundleIdentifier ?? "com.enludus.daily.025"
        let pro = ProductID.pro(bundleID: bundle)
        purchases = PurchaseStore(productIDs: [pro], proProductIDs: [pro])
        save.refreshStreak(today: today, yesterday: yesterday)
    }

    // MARK: 日付

    var today: String { Days.key(now, calendar: calendar) }
    var yesterday: String { Days.offset(now, days: -1, calendar: calendar) }
    var playedToday: Bool { save.days[today] != nil }
    var todayRun: RunState { RunState(kind: .daily(today), seed: Days.seed(today)) }

    var pro: Bool { isPro || forcePro }

    func syncPro() { isPro = purchases.entitlements.isPro }

    /// 動きを止めるか（撮影・UI テスト・動きを減らす設定）
    var motionOff: Bool { still || calm || reduceMotion }

    // MARK: 始める

    /// 続きがあれば今日の木はそこから
    var resumable: RunState? {
        guard let c = save.current, !c.finished else { return nil }
        return c
    }

    func startDaily() {
        press()
        if let c = resumable, c.kind == .daily(today) {
            begin(c)
        } else {
            begin(todayRun)
        }
    }

    func resume() {
        guard let c = resumable else { return }
        press()
        begin(c)
    }

    func startFree() {
        press()
        let seed = UInt64(Date().timeIntervalSince1970 * 1000) & 0xFFFF_FFFF
        begin(RunState(kind: .free, seed: seed, pro: pro))
    }

    func startCalm() {
        guard pro else { openPaywall(); return }
        press()
        activeSheet = nil
        let seed = UInt64(Date().timeIntervalSince1970 * 1000) & 0xFFFF_FFFF
        begin(RunState(kind: .calm, seed: seed, pro: true))
    }

    func startPast(_ day: String) {
        guard pro else { openPaywall(); return }
        press()
        activeSheet = nil
        begin(RunState(kind: .past(day), seed: Days.seed(day), pro: false))
    }

    func begin(_ state: RunState) {
        run = state
        summary = nil
        lastNight = nil
        night = .none
        flying = []
        banner = run.phase == .building ? dayBanner() : nil
        screen = .play
    }

    func quit() {
        press()
        // 夜の見せ方の途中なら、そのまま最後まで進めて保存する（止めると巣が崩れる前のまま残るため）
        if nightTask == nil || night == .none || night == .dawn {
            night = .none
            flying = []
        }
        screen = .home
    }

    /// はじめての 1 日目：材料ごとに次の一歩を案内する
    func tutorialHint() -> String? {
        guard !save.tutorialDone, run.day == 0, run.phase == .building, let k = run.current else { return nil }
        switch k {
        case .twig: return tr("小枝：股の両方の枝に乗る所で落とすと強い", "Twig: drop it where it rests on both branches")
        case .curve: return tr("曲がった小枝：「回す」で傾けて、器の縁に", "Bent twig: Turn it, then use it as the cup's rim")
        case .leaf: return tr("葉：すべって低い所へ。器の底をふかふかに", "Leaf: it slides down. Line the bottom of the cup")
        case .moss: return tr("苔：小枝の上に落とすと、まわりを留める", "Moss: drop it on twigs to bind them")
        case .feather: return tr("羽：器の真ん中に。上に重ねると飛ばない", "Feather: in the middle, then cover it so it won't blow away")
        default: return nil
        }
    }

    func dayBanner() -> String {
        if let hint = tutorialHint(), run.index > 0 { return hint }
        if run.day == 0 && run.nights.isEmpty && !save.tutorialDone {
            return tr("なぞると小鳥が動く。うすい影が止まる場所。「落とす」で置く", "Slide to move the bird. The faint shadow is where it lands. Tap Drop")
        }
        if run.day == 0 && run.nights.isEmpty {
            return tr("1 日目：股に小枝を掛けて、卵の器をつくろう", "Day 1: lay twigs across the fork to cup an egg")
        }
        return trf("%d 日目の朝。今夜は %@", "Morning of day %d. Tonight: %@", run.day + 1, weatherText(run.forecast.wind[run.day], run.forecast.rain[run.day]))
    }

    /// ホームに見せる巣：続きがあればその巣、なければ今日の木に決まった手順で組んだ見本（起動を重くしないよう解き手は使わない）
    @ObservationIgnored private var cachedHome: (key: String, nest: Nest)?
    func homeNest() -> Nest {
        if let c = resumable { return c.nest }
        if let cached = cachedHome, cached.key == today { return cached.nest }
        let tree = todayRun.nest.tree
        var n = Nest(tree: tree)
        let cx = tree.cx
        let steps: [(Kind, Double, Int)] = [(.twig, cx, 0), (.curve, cx - 3, 20), (.curve, cx + 3, -20), (.moss, cx, 0),
                                            (.leaf, cx - 1, 0), (.feather, cx + 1, 0), (.twig, cx - 6, 40), (.twig, cx + 6, -40)]
        for s in steps { n.drop(s.0, x: s.1, angle: s.2) }
        n.egg = n.cup().col
        cachedHome = (today, n)
        return n
    }

    // MARK: 操作

    func press() {
        pressTick += 1
        SoundBox.shared.play(.tap, on: soundOn && !still)
    }

    func move(_ dx: Double) {
        guard run.phase == .building else { return }
        let before = run.cursorX
        run.move(dx)
        if run.cursorX != before {
            moveTick += 1
            SoundBox.shared.play(.tick, on: soundOn && !still)
        }
    }

    func setX(_ x: Double) {
        guard run.phase == .building else { return }
        let before = run.cursorX
        run.setX(x)
        if run.cursorX != before { moveTick += 1 }
    }

    func rotate() {
        guard run.phase == .building, let k = run.current, k.rigid else { return }
        run.rotate()
        rotateTick += 1
        SoundBox.shared.play(.rotate, on: soundOn && !still)
    }

    private func refreshPreview() {
        guard let k = run.current else { preview = nil; return }
        preview = run.nest.preview(k, x: run.cursorX, angle: k.rigid ? run.angle : 0)
    }

    private func refreshStats() {
        stats = NestStats(nest: run.nest)
    }

    func drop() {
        guard let k = run.current, let p = run.drop() else { return }
        dropCount += 1
        banner = nil
        if p.lost {
            lostTick += 1
            SoundBox.shared.play(.lost, on: soundOn && !still)
            banner = trf("%@ は枝から落ちた", "The %@ fell off the branch", k.name)
        } else if k.rigid {
            landTick += 1
            SoundBox.shared.play(.clack, on: soundOn && !still)
        } else {
            softTick += 1
            SoundBox.shared.play(.rustle, on: soundOn && !still)
        }
        if !p.lost, let hint = tutorialHint() { banner = hint }
        if run.phase == .dusk {
            if !save.tutorialDone {
                save.tutorialDone = true
            }
            banner = trf("8 個積んだ。今夜は %@", "Eight placed. Tonight: %@", weatherText(run.forecast.wind[run.day], run.forecast.rain[run.day]))
        }
    }

    /// 夜を越す（風と雨の見せ方 → 朝の結果）
    func startNight() {
        guard run.phase == .dusk, night == .none else { return }
        press()
        let wind = run.forecast.wind[run.day]
        let before = run.nest.pieces
        guard let result = run.night() else { return }
        lastNight = result
        if motionOff {
            night = .dawn
            flying = []
            finishNight(result)
            return
        }
        // 夜の間は、崩れる前の巣を見せておき、飛んだ材料を外へ流す
        nightTask?.cancel()
        let shown = run.nest
        run.nest = Nest(rebuilding: shown.tree, pieces: before, egg: shown.egg)
        nightTask = Task { [weak self] in
            guard let self else { return }
            withAnimation(.easeInOut(duration: 0.8)) { self.night = .dusk }
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.easeIn(duration: 0.3)) { self.night = .storm }
            let gusts = wind == .gale ? 3 : (wind == .breeze ? 2 : 1)
            for _ in 0..<gusts {
                self.gustTick += 1
                SoundBox.shared.play(.wind, on: self.soundOn)
                try? await Task.sleep(for: .milliseconds(450))
            }
            if result.rain != .none { SoundBox.shared.play(.rain, on: self.soundOn) }
            withAnimation(.easeOut(duration: 0.9)) {
                self.flying = result.removed
                self.run.nest = shown
            }
            try? await Task.sleep(for: .milliseconds(1100))
            withAnimation(.easeInOut(duration: 0.8)) {
                self.night = .dawn
                self.flying = []
            }
            self.finishNight(result)
        }
    }

    private func finishNight(_ r: NightResult) {
        let lost = r.blown > 0 || r.washed > 0
        if r.eggSafe {
            if run.phase == .hatched {
                hatchTick += 1
                SoundBox.shared.play(.hatch, on: soundOn && !still)
            } else {
                safeTick += 1
                SoundBox.shared.play(.chirp, on: soundOn && !still)
            }
            var parts: [String] = []
            if r.blown > 0 { parts.append(trf("風で %d 個とんだ", "%d blown away", r.blown)) }
            if r.washed > 0 { parts.append(trf("雨で葉が %d 枚流れた", "%d leaves washed off", r.washed)) }
            let tail = lost ? parts.joined(separator: tr("・", ", ")) : tr("巣はびくともしない", "Not a twig moved")
            banner = trf("卵は無事！ %@", "The egg is safe! %@", tail)
        } else {
            failTick += 1
            SoundBox.shared.play(.fail, on: soundOn && !still)
            banner = tr("卵が器から転がり出た…親鳥がくわえて別の木へ", "The egg rolled out… the parent carries it to another tree")
        }
        if run.finished {
            finishRun()
        } else {
            // 保存は 1 日の終わりだけ
            storeProgress()
        }
    }

    func nextDay() {
        guard run.phase == .morning else { return }
        press()
        run.nextDay()
        night = .none
        lastNight = nil
        banner = dayBanner()
    }

    private func storeProgress() {
        guard persists, !still, !calm else { return }
        save.current = run
        save.store()
    }

    func finishRun() {
        let n = run.nest
        let strength = n.strength()
        save.playedTotal += 1
        save.piecesTotal += Bag.perDay * (run.day + 1)
        save.galesTotal += run.galesSurvived
        var newBird = false
        if run.phase == .hatched, let id = run.birdID {
            newBird = (save.birds[id] ?? 0) == 0
            save.birds[id, default: 0] += 1
            save.hatchedTotal += 1
        }
        var streak = save.streak
        if case .daily(let day) = run.kind {
            let rec = DayRecord(nights: run.nights.filter(\.safe).count, birdID: run.birdID, strength: strength)
            streak = save.recordDaily(day: day, yesterday: yesterday, record: rec).streak
        }
        save.current = nil
        if persists && !still && !calm { save.store() }
        summary = RunSummary(kind: run.kind, hatched: run.phase == .hatched, birdID: run.birdID,
                             nights: run.nights.filter(\.safe).count, strength: strength, depth: n.cup().depth,
                             soft: n.softness(), streak: streak, newBird: newBird, treeID: run.treeID)
        let delay = motionOff ? 0 : 1.2
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(Int(delay * 1000)))
            self?.activeSheet = .result
        }
    }

    /// 結果を閉じたあと：生まれた直後（価値を感じた直後）に 1 日 1 回だけ Pro を案内する
    func resultClosed() {
        let hatched = summary?.hatched ?? false
        summary = nil
        screen = .home
        night = .none
        if hatched && !pro && lastPaywallDay != today && save.hatchedTotal >= 1 && !calm && !still {
            lastPaywallDay = today
            Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(500))
                self?.activeSheet = .paywall
            }
        }
    }

    func openPaywall() {
        press()
        activeSheet = .paywall
    }

    // MARK: 言葉

    func weatherText(_ w: Wind, _ r: Rain) -> String {
        let wind = [tr("おだやか", "calm"), tr("そよ風", "breezy"), tr("強風", "gale")][w.rawValue]
        switch r {
        case .none: return wind
        case .light: return wind + tr("・小雨", ", drizzle")
        case .heavy: return wind + tr("・大雨", ", downpour")
        }
    }

    /// 器の深さの言葉
    func depthWord(_ d: Double) -> String {
        if d < 0.6 { return tr("平ら", "flat") }
        if d < 1.4 { return tr("浅い", "shallow") }
        if d < 2.6 { return tr("ほどよい", "snug") }
        return tr("深い", "deep")
    }
}

extension Kind {
    var name: String {
        switch self {
        case .twig: tr("小枝", "twig")
        case .curve: tr("曲がった小枝", "bent twig")
        case .leaf: tr("葉", "leaf")
        case .moss: tr("苔", "moss")
        case .feather: tr("羽", "feather")
        case .down: tr("綿毛", "thistle down")
        case .bark: tr("木の皮", "bark")
        case .silk: tr("クモの糸", "spider silk")
        }
    }

    var trait: String {
        switch self {
        case .twig: tr("まっすぐ。股に掛けると強い", "Straight. Strong across the fork")
        case .curve: tr("曲がっている。器を深くする", "Bent. Deepens the cup")
        case .leaf: tr("すべる。ふかふか、雨で流れる", "Slippery. Soft, but rain washes it")
        case .moss: tr("くっつく。まわりを留める", "Sticky. Binds its neighbours")
        case .feather: tr("軽い。とてもふかふか、風に弱い", "Light. Very soft, wind takes it")
        case .down: tr("ふわふわ。いちばんやわらかい", "Fluffy. The softest of all")
        case .bark: tr("平たく重い。風に強い", "Flat and heavy. Wind-proof")
        case .silk: tr("細い糸。まわりを強く留める", "Fine thread. Binds tightly")
        }
    }
}

extension Nest {
    /// 決まった材料のまま組み直す（夜の見せ方で、崩れる前の巣を見せる）
    init(rebuilding tree: Tree, pieces: [Piece], egg: Int?) {
        self.init(tree: tree)
        for p in pieces { drop(p.kind, x: p.x, angle: p.angle) }
        self.egg = egg
    }
}

/// 巣の数（画面に出す 3 つの目盛り）
struct NestStats: Equatable {
    var depth = 0.0
    var soft = 0.0
    var strength = 0

    init() {}

    init(nest: Nest) {
        depth = nest.cup().depth
        soft = nest.softness()
        strength = nest.strength()
    }
}
