import Foundation
import Testing
@testable import TwigNest

/// 自動の解き手で 5 日を遊ぶ（Python の試作と同じ手順）
struct Sim {
    var leafNights: [Bool] = []
    var galeEggOut: [Bool] = []

    /// 5 夜を越えたら true
    mutating func run(seed: UInt64, smart: Bool) -> Bool {
        let tree = TreeInfo.all[Int(seed % 12)].shape
        var nest = Nest(tree: tree)
        let fc = Forecast(seed: seed)
        var r = SeededRandom(seed: seed &* 1000 &+ 7)
        var nr = SeededRandom(seed: seed &* 99 &+ 1)
        for day in 0..<Forecast.nights {
            for k in Bag.make(seed: seed, day: day) {
                let c = smart ? Solver.smart(nest, k) : Solver.random(nest, k, rng: &r)
                nest.drop(k, x: c.x, angle: c.angle)
            }
            let leaves = nest.count(.leaf)
            let res = nest.night(wind: fc.wind[day], rain: fc.rain[day], rng: &nr)
            if fc.rain[day] != .none && leaves >= 3 { leafNights.append(res.washed > 0) }
            if fc.wind[day] == .gale { galeEggOut.append(!res.eggSafe) }
            if !res.eggSafe { return false }
        }
        return true
    }
}

struct TensionTests {
    // うれしい：股に掛けて苔でつなぐ解き手は 5 夜を越える（8 割以上）、でたらめは 2 割以下
    @Test func smartBuilderSurvivesMostRuns() {
        var sim = Sim()
        let wins = (1...40).filter { sim.run(seed: UInt64($0), smart: true) }.count
        #expect(Double(wins) / 40 >= 0.8, "上手な巣が 5 夜を越えた割合 \(wins)/40")
    }

    @Test func randomDropsRarelySurvive() {
        var sim = Sim()
        let wins = (1...300).filter { sim.run(seed: UInt64($0), smart: false) }.count
        #expect(Double(wins) / 300 <= 0.2, "でたらめな巣が 5 夜を越えた割合 \(wins)/300")
    }

    // 惜しい：葉を 3 枚以上使った巣は、雨の夜に 1 枚以上流れる（4〜6 割）
    // 怖い：強風の夜に、でたらめな巣から卵が出る（3〜5 割）
    @Test func leavesWashAndGalesScare() {
        var sim = Sim()
        for s in 1...300 { _ = sim.run(seed: UInt64(s), smart: false) }
        let wash = Double(sim.leafNights.filter { $0 }.count) / Double(max(1, sim.leafNights.count))
        let out = Double(sim.galeEggOut.filter { $0 }.count) / Double(max(1, sim.galeEggOut.count))
        #expect(sim.leafNights.count >= 50)
        #expect(wash >= 0.4 && wash <= 0.6, "葉が流れた割合 \(wash)")
        #expect(out >= 0.3 && out <= 0.5, "強風で卵が出た割合 \(out)")
    }

    @Test func everyDayHasOneOrTwoGalesAndNeverOnTheFirstNight() {
        for s in 0..<500 {
            let f = Forecast(seed: Days.seed(Days.offset(Date(timeIntervalSince1970: 1_780_000_000), days: s)))
            let gales = f.wind.filter { $0 == .gale }.count
            #expect(gales >= 1 && gales <= 2)
            #expect(f.wind[0] != .gale)
        }
    }

    @Test func calmModeHasNoRainAndNoGale() {
        let f = Forecast(seed: 12345, calm: true)
        #expect(!f.wind.contains(.gale))
        #expect(f.rain.allSatisfy { $0 == .none })
    }
}

struct NestTests {
    let tree = TreeInfo.all[0].shape

    @Test func aTwigAcrossTheForkRestsOnBothArms() {
        var n = Nest(tree: tree)
        let p = n.drop(.twig, x: tree.cx, angle: 0)
        #expect(!p.lost)
        #expect(Double(p.contactL) + 0.5 < tree.cx)
        #expect(Double(p.contactR) + 0.5 > tree.cx)
        // 股に掛かった小枝は、ただ置いた葉より強く留まる
        n.drop(.leaf, x: tree.cx + 15, angle: 0)
        let hs = n.holds()
        #expect(hs[0].hold > 0.8)
    }

    @Test func droppingOutsideTheBranchLosesThePiece() {
        var n = Nest(tree: tree)
        let p = n.drop(.twig, x: 2, angle: 0)
        #expect(p.lost)
        #expect(n.pieces.isEmpty)
    }

    @Test func aLeafOnASteepSlopeSlidesDown() {
        let steep = Tree(cx: 30, spread: 11, slopeL: 1.0, slopeR: 1.0)
        var n = Nest(tree: steep)
        let p = n.drop(.leaf, x: 37, angle: 0)
        #expect(!p.lost)
        #expect(p.x < 37)
    }

    @Test func curvedTwigsMakeADeeperCupThanStraightOnes() {
        var a = Nest(tree: tree)
        var b = Nest(tree: tree)
        for x in [26.0, 34.0] {
            a.drop(.curve, x: x, angle: 0)
            b.drop(.twig, x: x, angle: 0)
        }
        a.drop(.moss, x: 30, angle: 0)
        b.drop(.moss, x: 30, angle: 0)
        #expect(a.cup().depth >= b.cup().depth)
    }

    @Test func mossOnTopHoldsATwigOnTheSlope() {
        var a = Nest(tree: tree)
        a.drop(.twig, x: 36, angle: 40)
        let alone = a.holds()[0].hold
        a.drop(.moss, x: 36, angle: 0)
        #expect(a.holds()[0].hold > alone)
    }

    @Test func emptyForkHasNoCup() {
        let n = Nest(tree: tree)
        #expect(n.cup().depth == 0)
    }

    @Test func nestRoundTripsThroughSave() throws {
        var n = Nest(tree: tree)
        n.drop(.twig, x: 30, angle: 0)
        n.drop(.curve, x: 28, angle: 20)
        n.drop(.leaf, x: 31, angle: 0)
        n.egg = n.cup().col
        let data = try JSONEncoder().encode(n)
        let back = try JSONDecoder().decode(Nest.self, from: data)
        #expect(back.pieces.count == 3)
        #expect(back.h == n.h)
        #expect(back.egg == n.egg)
    }
}

struct RunTests {
    @Test func aDayIsEightPiecesThenNight() {
        var run = RunState(kind: .daily("2026-12-02"), seed: Days.seed("2026-12-02"))
        #expect(run.bag.count == Bag.perDay)
        for _ in 0..<Bag.perDay { run.drop() }
        #expect(run.phase == .dusk)
        #expect(run.current == nil)
        _ = run.night()
        #expect(run.phase == .morning || run.phase == .failed)
        if run.phase == .morning {
            run.nextDay()
            #expect(run.day == 1)
            #expect(run.phase == .building)
        }
    }

    @Test func todaysTreeIsTheSameForEveryone() {
        let a = RunState(kind: .daily("2026-12-02"), seed: Days.seed("2026-12-02"))
        let b = RunState(kind: .daily("2026-12-02"), seed: Days.seed("2026-12-02"), pro: true)
        #expect(a.treeID == b.treeID)
        #expect(a.bag == b.bag)
        #expect(a.forecast == b.forecast)
        #expect(a.treeID < TreeInfo.freeCount)
    }

    @Test func smartPlayHatchesABird() {
        var run = RunState(kind: .free, seed: 3)
        var steps = 0
        while !run.finished && steps < 100 {
            switch run.phase {
            case .building:
                let k = run.current!
                let c = Solver.smart(run.nest, k)
                run.setX(c.x)
                run.angleIndex = angleSteps.firstIndex(of: c.angle) ?? 2
                run.drop()
            case .dusk: _ = run.night()
            case .morning: run.nextDay()
            default: break
            }
            steps += 1
        }
        #expect(run.finished)
        if run.phase == .hatched {
            #expect(run.birdID != nil)
            #expect(run.birdID! < Bird.freeCount)
        }
    }

    @Test func proBagHasAProMaterialFreeDoesNot() {
        for d in 0..<5 {
            #expect(Bag.make(seed: 77, day: d).allSatisfy { Kind.free.contains($0) })
            #expect(Bag.make(seed: 77, day: d, pro: true).contains { Kind.proOnly.contains($0) })
        }
    }

    @Test func runRoundTripsThroughSave() throws {
        var run = RunState(kind: .daily("2026-12-02"), seed: Days.seed("2026-12-02"))
        for _ in 0..<Bag.perDay { run.drop() }
        _ = run.night()
        let back = try JSONDecoder().decode(RunState.self, from: JSONEncoder().encode(run))
        #expect(back.nest.pieces.count == run.nest.pieces.count)
        #expect(back.phase == run.phase)
        #expect(back.nightRng.state == run.nightRng.state)
    }
}

struct BirdTests {
    @Test func materialsDecideTheChick() {
        var moss = NestTraits()
        moss.counts[Kind.moss.rawValue] = 8
        moss.counts[Kind.twig.rawValue] = 2
        #expect(Bird.hatch(moss, pro: false).ja == "メジロ")
        var feather = NestTraits()
        feather.counts[Kind.feather.rawValue] = 8
        feather.counts[Kind.twig.rawValue] = 2
        #expect(Bird.hatch(feather, pro: false).ja == "シジュウカラ")
    }

    @Test func freeHatchesStayInTheFreeBook() {
        var t = NestTraits()
        t.counts[Kind.bark.rawValue] = 10
        #expect(!Bird.hatch(t, pro: false).isPro)
        #expect(Bird.hatch(t, pro: true).isPro)
    }

    @Test func catalogSizes() {
        #expect(Bird.all.count == 30)
        #expect(TreeInfo.all.count == 30)
        #expect(Bird.all.enumerated().allSatisfy { $0.offset == $0.element.id && $0.element.likes.count == 11 })
        #expect(TreeInfo.all.enumerated().allSatisfy { $0.offset == $0.element.id })
    }

    @Test func everyBirdCanHatch() {
        // 30 羽それぞれ、好みのとおりの巣を作れば生まれる
        for b in Bird.all {
            var t = NestTraits()
            for k in 0..<8 { t.counts[k] = Int((b.likes[k] * 10).rounded()) }
            t.depth = b.likes[8] * 10
            t.soft = b.likes[9] * 8
            t.galesSurvived = Int(b.likes[10] * 2 + 0.5)
            #expect(Bird.hatch(t, pro: b.isPro).id == b.id, "\(b.ja)")
        }
    }
}

struct SaveTests {
    @Test func streakCountsConsecutiveDays() {
        var s = SaveData()
        _ = s.recordDaily(day: "2026-12-01", yesterday: "2026-11-30", record: DayRecord(nights: 5, birdID: 1, strength: 80))
        let r = s.recordDaily(day: "2026-12-02", yesterday: "2026-12-01", record: DayRecord(nights: 3, birdID: nil, strength: 60))
        #expect(r.streak == 2)
        s.refreshStreak(today: "2026-12-05", yesterday: "2026-12-04")
        #expect(s.streak == 0)
    }
}
