import SwiftUI
import UIKit

@main
struct TwigNestApp: App {
    /// アプリ全体で 1 つだけ
    private let model = Launch.shared

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
        }
    }
}

struct RootView: View {
    let model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        @Bindable var model = model
        ZStack {
            if !model.onboarded {
                OnboardingView().transition(.opacity)
            } else if model.screen == .play {
                PlayView().transition(.opacity)
            } else {
                HomeView().transition(.opacity)
            }
        }
        .animation(Launch.isFreshUITest ? nil : .easeOut(duration: 0.25), value: model.screen)
        .transaction { t in
            if Launch.isFreshUITest {
                t.disablesAnimations = true
                t.animation = nil
            }
        }
        .environment(model)
        // 春の木の明るい空を自前で描くので、ライトに固定する（夜は絵の中で藍色にする）
        .preferredColorScheme(.light)
        .sheet(item: $model.activeSheet, onDismiss: {
            if model.summary != nil { model.resultClosed() }
        }) { sheet in
            SheetContent(sheet: sheet)
                .environment(model)
                .environment(\.locale, Lang.locale)
                .presentationCornerRadius(Theme.radiusL)
                .presentationDetents([.large])
        }
        // 手応えの表（README）：押す・動かす・回す・小枝が乗る・葉が乗る・落ちた・夜の風・朝の無事・孵る・卵が出る
        .sensoryFeedback(trigger: model.pressTick) { _, _ in model.hapticsOn ? .selection : nil }
        .sensoryFeedback(trigger: model.moveTick) { _, _ in model.hapticsOn ? .impact(weight: .light, intensity: 0.3) : nil }
        .sensoryFeedback(trigger: model.rotateTick) { _, _ in model.hapticsOn ? .impact(weight: .light, intensity: 0.5) : nil }
        .sensoryFeedback(trigger: model.landTick) { _, _ in model.hapticsOn ? .impact(weight: .medium, intensity: 0.8) : nil }
        .sensoryFeedback(trigger: model.softTick) { _, _ in model.hapticsOn ? .impact(flexibility: .soft, intensity: 0.5) : nil }
        .sensoryFeedback(trigger: model.lostTick) { _, _ in model.hapticsOn ? .warning : nil }
        .sensoryFeedback(trigger: model.gustTick) { _, _ in model.hapticsOn ? .impact(weight: .heavy, intensity: 0.9) : nil }
        .sensoryFeedback(trigger: model.safeTick) { _, _ in model.hapticsOn ? .success : nil }
        .sensoryFeedback(trigger: model.hatchTick) { _, _ in model.hapticsOn ? .success : nil }
        .sensoryFeedback(trigger: model.failTick) { _, _ in model.hapticsOn ? .error : nil }
        .modifier(WideOverride(on: Launch.scene == "wide" || Launch.scene == "widehome"))
        .task { await Launch.run(model) }
        .task { await model.purchases.load(); model.syncPro() }
        .onAppear { model.reduceMotion = reduceMotion }
        .onChange(of: reduceMotion) { _, v in model.reduceMotion = v }
        .onChange(of: scenePhase) { _, phase in
            guard !model.still, !Launch.isDemo, !Launch.isFreshUITest else { return }
            if phase == .active {
                model.now = Date()
                model.save.refreshStreak(today: model.today, yesterday: model.yesterday)
            }
        }
        .environment(\.locale, Lang.locale)
    }
}

/// 撮影の場面 wide だけ、広い画面の並べ方（size class regular）を強制する（Duo の内側は CI で描かれないため）
struct WideOverride: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View {
        if on {
            // CI の Duo は外側の画面しか撮れないので、内側に近い幅 820pt で並べて縮めて撮る
            GeometryReader { geo in
                let target: CGFloat = 820
                let scale = geo.size.width / target
                content
                    .environment(\.horizontalSizeClass, .regular)
                    .frame(width: target, height: geo.size.height / scale)
                    .scaleEffect(scale, anchor: .topLeading)
            }
        } else {
            content
        }
    }
}

/// 起動の仕方：ふつう・撮影（-screenshotScene <名前>）・デモ（-demo）・UI テスト（-uiTestFresh）。
/// 撮影とデモは見本のデータで動かし、保存されたデータを書き換えない
@MainActor
enum Launch {
    /// 撮る画面の名前。後ろに _ja を付けると日本語で撮る（CI のシミュレータは英語のため）
    static var scene: String? {
        var value = UserDefaults.standard.string(forKey: "screenshotScene") ?? ""
        if value.hasSuffix("_ja") { value = String(value.dropLast(3)) }
        return value.isEmpty || value == "launch" ? nil : value
    }

    static var forcesJapanese: Bool {
        UserDefaults.standard.string(forKey: "screenshotScene")?.hasSuffix("_ja") ?? false
    }

    static var isDemo: Bool { ProcessInfo.processInfo.arguments.contains("-demo") }
    static var isFreshUITest: Bool { ProcessInfo.processInfo.arguments.contains("-uiTestFresh") }

    static let shared: AppModel = makeModel()

    /// 撮影の日（決まった日にして、今日の木が毎回同じになるように）
    static func stageDate() -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 21, minute: 0)) ?? Date()
    }

    static func makeModel() -> AppModel {
        Lang.forcedJapanese = forcesJapanese
        if isFreshUITest {
            // シートの出入りの動きを止める（閉じかけのシートの下で、主なボタンが「押せない」と判定されないように）
            UIView.setAnimationsEnabled(false)
            NestCanvas.simple = true
            let model = AppModel(persists: false, now: stageDate())
            model.soundOn = false
            model.calm = true
            return model
        }
        guard isDemo || scene != nil else { return AppModel() }
        let model = AppModel(persists: false, now: stageDate())
        model.still = scene != nil
        let name = scene ?? ""
        model.onboarded = !name.hasPrefix("onboarding")
        model.onboardingPage = name == "onboarding2" ? 1 : (name == "onboarding3" ? 2 : 0)
        if name != "empty" && !name.hasPrefix("onboarding") {
            model.save = sampleSave(model)
        }
        if isDemo { model.save.tutorialDone = true }
        return model
    }

    /// 見本：遊んで 6 日目くらい
    static func sampleSave(_ model: AppModel) -> SaveData {
        var s = SaveData()
        s.streak = 5
        s.bestStreak = 7
        s.lastDaily = model.yesterday
        s.tutorialDone = true
        s.birds = [0: 2, 1: 1, 3: 1, 4: 2, 7: 1, 11: 1]
        s.hatchedTotal = 8
        s.playedTotal = 13
        s.piecesTotal = 410
        s.galesTotal = 11
        for (i, nights) in [5, 3, 5, 0, 5, 2].enumerated() where nights > 0 {
            let day = Days.offset(model.now, days: -(6 - i), calendar: model.calendar)
            s.days[day] = DayRecord(nights: nights, birdID: nights == 5 ? [0, 4, 11][i % 3] : nil, strength: 60 + nights * 5)
        }
        return s
    }

    /// 上手な解き手で、決まった日の決まった個数まで進める（夜は越える）
    static func advance(_ model: AppModel, day: Int, pieces: Int, kind: RunKind? = nil, pro: Bool = false) {
        var run = RunState(kind: kind ?? .daily(model.today), seed: kind == nil ? Days.seed(model.today) : 777, pro: pro)
        var steps = 0
        while steps < 200 && !run.finished && !(run.day == day && run.phase == .building && run.index >= pieces) && !(run.day == day && run.phase == .dusk) {
            switch run.phase {
            case .building:
                guard let k = run.current else { break }
                let c = Solver.smart(run.nest, k)
                run.setX(c.x)
                run.angleIndex = angleSteps.firstIndex(of: c.angle) ?? 2
                run.drop()
            case .dusk:
                _ = run.night()
            case .morning:
                run.nextDay()
            default:
                break
            }
            steps += 1
        }
        // 次の材料は、上手な解き手の場所の少し横に置く（影が見えるように）
        if let k = run.current {
            let c = Solver.smart(run.nest, k)
            run.setX(c.x + 2)
            run.angleIndex = angleSteps.firstIndex(of: c.angle) ?? 2
        }
        model.begin(run)
    }

    static func run(_ model: AppModel) async {
        if isDemo {
            await Demo.play(model)
            return
        }
        guard let scene else { return }
        if scene.hasPrefix("onboarding") { return }
        switch scene {
        case "play":
            advance(model, day: 0, pieces: 3)
            model.banner = model.dayBanner()
        case "build", "wide":
            advance(model, day: 2, pieces: 5)
            model.banner = nil
        case "dusk":
            advance(model, day: 1, pieces: 8)
        case "night":
            advance(model, day: 1, pieces: 8)
            model.night = .storm
            model.lastNight = NightResult(wind: .gale, rain: .heavy, removed: [], washed: 0, depth: 3, need: 2, eggSafe: true)
            model.banner = tr("強風と大雨の夜…", "A night of gales and rain…")
        case "morning":
            advance(model, day: 2, pieces: 8)
            model.startNight()
        case "late":
            advance(model, day: 4, pieces: 6)
            model.banner = nil
        case "hatch":
            advance(model, day: 4, pieces: 8)
            model.startNight()
            if model.run.phase != .hatched {
                // 見本の日が届かなかったときも撮れるように、決まった巣で
                model.run.phase = .hatched
                model.run.birdID = 1
                model.summary = RunSummary(kind: .daily(model.today), hatched: true, birdID: 1, nights: 5, strength: 82, depth: 3.4, soft: 4.2, streak: 6, newBird: true, treeID: model.run.treeID)
                model.activeSheet = .result
            }
        case "fail":
            model.run = RunState(kind: .daily(model.today), seed: Days.seed(model.today))
            model.screen = .play
            model.summary = RunSummary(kind: .daily(model.today), hatched: false, birdID: nil, nights: 3, strength: 58, depth: 0.8, soft: 2.1, streak: 6, newBird: false, treeID: model.run.treeID)
            model.activeSheet = .result
        case "pro":
            model.forcePro = true
            advance(model, day: 1, pieces: 6, kind: .free, pro: true)
        case "book": model.activeSheet = .book
        case "days": model.activeSheet = .days
        case "settings": model.activeSheet = .settings
        case "paywall": model.activeSheet = .paywall
        case "howto": model.activeSheet = .howto
        default: break
        }
    }
}

/// デモの再生（YouTube の録画用。人の操作なしで約 20 秒）
/// ホームの見本 → 今日の木 → 小鳥が動いて小枝を股に掛ける → 8 個積む → 嵐の夜（材料が飛ぶ）→ 朝 → 早回しで 5 夜 → ひな
@MainActor
enum Demo {
    static func play(_ model: AppModel) async {
        func wait(_ s: Double) async { try? await Task.sleep(for: .milliseconds(Int(s * 1000))) }
        model.soundOn = true
        model.onboarded = true
        await wait(2.0)
        model.startDaily()
        await wait(0.8)
        let start = Date()
        while !model.run.finished && Date().timeIntervalSince(start) < 17 {
            switch model.run.phase {
            case .building:
                guard let k = model.run.current else { break }
                let c = Solver.smart(model.run.nest, k)
                let fast = model.run.day >= 1
                // 小鳥を少しずつ動かして見せる
                let steps = fast ? 1 : 3
                for i in 1...steps {
                    model.setX(model.run.cursorX + (c.x - model.run.cursorX) * Double(i) / Double(steps))
                    await wait(fast ? 0.05 : 0.12)
                }
                model.run.angleIndex = angleSteps.firstIndex(of: c.angle) ?? 2
                model.drop()
                await wait(fast ? 0.18 : 0.45)
            case .dusk:
                model.startNight()
                // 夜の見せ方（約 4 秒）が朝になるまで待つ
                var waited = 0.0
                while model.night != .dawn && waited < 8 {
                    await wait(0.1)
                    waited += 0.1
                }
                await wait(0.8)
            case .morning:
                model.nextDay()
                await wait(0.3)
            case .hatched, .failed:
                break
            }
        }
    }
}
