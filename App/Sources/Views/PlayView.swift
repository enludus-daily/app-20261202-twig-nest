import SwiftUI

/// 巣をつくる画面：上に木と巣、下に材料と操作（下に固定）。広い画面では右に予報と操作
struct PlayView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var hSize

    var body: some View {
        Group {
            if hSize == .regular {
                HStack(spacing: 0) {
                    VStack(spacing: 0) {
                        topBar
                        NestStage()
                    }
                    VStack(spacing: 12) {
                        ForecastPanel()
                        RemainingList()
                        Spacer(minLength: 0)
                        controls
                    }
                    .padding(16)
                    .frame(width: 340)
                    .background(Theme.leafPaper.ignoresSafeArea())
                }
            } else {
                NestStage()
                    .safeAreaInset(edge: .top, spacing: 0) { topBar }
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        controls
                            .padding(.horizontal, 14)
                            .padding(.top, 10)
                            .padding(.bottom, 6)
                            .background(
                                Theme.leafPaper
                                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: Theme.radiusL, topTrailingRadius: Theme.radiusL))
                                    .shadow(color: Theme.shadowSoft, radius: 10, y: -2)
                                    .ignoresSafeArea(edges: .bottom)
                            )
                    }
            }
        }
        .background(Theme.skyBottom.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button { model.quit() } label: {
                Image(systemName: "house.fill").font(.system(size: 17, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.leafPaper.opacity(0.92)))
                    .foregroundStyle(Theme.leafDeep)
            }
            .accessibilityLabel(tr("ホームへ", "Home"))
            .accessibilityIdentifier("main.quit")
            VStack(alignment: .leading, spacing: 0) {
                Text(trf("%d 日目 / 5", "Day %d / 5", min(model.run.day + 1, 5)))
                    .font(Theme.title(20)).foregroundStyle(Theme.ink)
                Text(model.run.tree.name + "・" + modeName)
                    .font(Theme.body(13)).foregroundStyle(Theme.inkSoft).lineLimit(1)
            }
            Spacer(minLength: 4)
            NightPips(run: model.run)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Theme.skyTop.opacity(0.85).ignoresSafeArea(edges: .top))
    }

    private var modeName: String {
        switch model.run.kind {
        case .daily: tr("今日の木", "Today's tree")
        case .free: tr("自由に組む", "Free build")
        case .past(let d): trf("%@ の木", "Tree of %@", Days.short(d))
        case .calm: tr("のんびり", "Calm")
        }
    }

    @ViewBuilder private var controls: some View {
        VStack(spacing: 10) {
            MaterialStrip()
            NestMeters()
            switch model.run.phase {
            case .building:
                HStack(spacing: 8) {
                    Button { model.move(-1) } label: { Image(systemName: "arrow.left").font(.system(size: 20, weight: .heavy)) }
                        .buttonStyle(PebbleButtonStyle())
                        .frame(width: 58)
                        .accessibilityLabel(tr("左へ", "Left"))
                        .accessibilityIdentifier("main.left")
                    Button { model.rotate() } label: {
                        Label(tr("回す", "Turn"), systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(PebbleButtonStyle(fill: model.run.current?.rigid == true ? Theme.leafPaper : Theme.leafSoft.opacity(0.5)))
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("main.rotate")
                    Button { model.move(1) } label: { Image(systemName: "arrow.right").font(.system(size: 20, weight: .heavy)) }
                        .buttonStyle(PebbleButtonStyle())
                        .frame(width: 58)
                        .accessibilityLabel(tr("右へ", "Right"))
                        .accessibilityIdentifier("main.right")
                    Button { model.drop() } label: { Text(tr("落とす", "Drop")) }
                        .buttonStyle(LeafButtonStyle())
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("main.drop")
                }
            case .dusk:
                Button { model.startNight() } label: {
                    Label(tr("夜にする", "Let night fall"), systemImage: "moon.stars.fill")
                }
                .buttonStyle(LeafButtonStyle(fill: Theme.nightBottom))
                .disabled(model.night != .none)
                .accessibilityIdentifier("main.night")
            case .morning:
                Button { model.nextDay() } label: {
                    Label(tr("朝へ（材料が 8 個とどく）", "Morning (8 new materials)"), systemImage: "sun.max.fill")
                }
                .buttonStyle(LeafButtonStyle())
                .disabled(model.night != .dawn && model.night != .none)
                .accessibilityIdentifier("main.morning")
            case .hatched, .failed:
                Button { model.activeSheet = .result } label: {
                    Text(model.run.phase == .hatched ? tr("生まれたひなを見る", "Meet the chick") : tr("結果を見る", "See the result"))
                }
                .buttonStyle(LeafButtonStyle())
                .accessibilityIdentifier("main.result")
            }
        }
    }
}

/// 5 夜の印（越えた夜は葉、まだの夜は月、強風の夜は赤い縁）
struct NightPips: View {
    let run: RunState
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<Forecast.nights, id: \.self) { i in
                let done = i < run.nights.count
                let ok = done && run.nights[i].safe
                ZStack {
                    Circle().fill(done ? (ok ? Theme.leaf : Theme.warn) : Theme.nightBottom.opacity(i == run.day ? 1 : 0.55))
                    if run.forecast.wind[i] == .gale && !done {
                        Circle().stroke(Theme.warn, lineWidth: 2)
                    }
                    Image(systemName: done ? (ok ? "checkmark" : "xmark") : (run.forecast.wind[i] == .gale ? "wind" : "moon.fill"))
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                }
                .frame(width: 22, height: 22)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(trf("%d 夜を越えた", "%d nights survived", run.nights.filter(\.safe).count))
    }
}

/// 今の材料と、このあとの材料
struct MaterialStrip: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 10) {
            if let k = model.run.current {
                KindIcon(kind: k)
                    .frame(width: 46, height: 30)
                    .padding(4)
                    .background(Circle().fill(Theme.leafSoft))
                VStack(alignment: .leading, spacing: 1) {
                    Text(k.name).font(Theme.head(16)).foregroundStyle(Theme.ink)
                    Text(k.trait).font(Theme.body(13)).foregroundStyle(Theme.inkSoft).lineLimit(2).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 4)
                HStack(spacing: -6) {
                    ForEach(Array(model.run.remaining.dropFirst().prefix(4).enumerated()), id: \.offset) { _, n in
                        KindIcon(kind: n).frame(width: 26, height: 18)
                            .padding(3)
                            .background(Circle().fill(Theme.leafPaper).overlay(Circle().stroke(Theme.leaf.opacity(0.4), lineWidth: 1)))
                    }
                }
                Text(verbatim: "\(model.run.remaining.count)")
                    .font(Theme.number(15)).foregroundStyle(Theme.leafDeep)
            } else if let r = model.lastNight {
                Image(systemName: r.eggSafe ? "sun.max.fill" : "cloud.bolt.rain.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(r.eggSafe ? Theme.gold : Theme.warn)
                Text(model.banner ?? "").font(Theme.head(15)).foregroundStyle(Theme.ink).lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            } else {
                Image(systemName: "moon.stars.fill").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.nightBottom)
                Text(trf("今夜は %@。器の深さは足りている？", "Tonight: %@. Is the cup deep enough?",
                         model.weatherText(model.run.forecast.wind[model.run.day], model.run.forecast.rain[model.run.day])))
                    .font(Theme.head(15)).foregroundStyle(Theme.ink).lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
        }
        .frame(minHeight: 44)
    }
}

/// 器の深さ（今夜の目安と比べる）・ふかふか・強さ
struct NestMeters: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let nest = model.run.nest
        let depth = nest.cup().depth
        let wind = model.run.forecast.wind[min(model.run.day, 4)]
        let need = wind.need + (model.run.forecast.rain[min(model.run.day, 4)] == .heavy ? 0.4 : 0)
        HStack(spacing: 10) {
            meter(tr("器の深さ", "Cup depth"), value: min(depth / 4, 1), mark: min(need * 1.25 / 4, 1),
                  text: model.depthWord(depth), color: depth >= need * 1.25 ? Theme.leaf : Theme.warn, id: "depth")
            meter(tr("ふかふか", "Softness"), value: min(nest.softness() / 6, 1), mark: nil,
                  text: String(format: "%.1f", nest.softness()), color: Theme.gold, id: "soft")
            meter(tr("強さ", "Sturdy"), value: Double(nest.strength()) / 100, mark: nil,
                  text: "\(nest.strength())", color: Theme.twig, id: "strength")
        }
    }

    private func meter(_ title: String, value: Double, mark: Double?, text: String, color: Color, id: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title).font(Theme.body(12)).foregroundStyle(Theme.inkSoft)
                Spacer(minLength: 2)
                Text(text).font(Theme.number(13)).foregroundStyle(Theme.ink)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.leafSoft.opacity(0.7))
                    Capsule().fill(color).frame(width: max(4, g.size.width * value))
                    if let mark {
                        Rectangle().fill(Theme.ink).frame(width: 2, height: 12).offset(x: g.size.width * mark - 1)
                    }
                }
            }
            .frame(height: 8)
            .animation(model.motionOff ? nil : .spring(response: 0.4, dampingFraction: 0.7), value: value)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title + " " + text)
        .accessibilityIdentifier("meter." + id)
    }
}

/// 木と巣と小鳥。左右になぞると小鳥が動く
struct NestStage: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        GeometryReader { geo in
            let run = model.run
            let topY = stageTop(run.nest)
            let map = WorldMap(size: geo.size, topY: topY, centerX: run.nest.tree.cx)
            let storm = model.night == .storm
            ZStack {
                NestCanvas(nest: run.nest, bloom: run.tree.bloom, hideLast: animateLast, ghost: model.preview,
                           showEgg: run.eggLaid, hatched: run.phase == .hatched && model.night != .storm, topY: topY)
                    .offset(x: storm ? CGFloat(model.gustTick % 2 == 0 ? -3 : 3) : 0)
                    .animation(model.motionOff ? nil : .spring(response: 0.18, dampingFraction: 0.3), value: model.gustTick)
                if animateLast, let last = run.nest.pieces.last {
                    FallingPiece(piece: last, map: map, motionOff: model.motionOff)
                        .id(model.dropCount)
                }
                if !model.flying.isEmpty {
                    FlyingPieces(pieces: model.flying, map: map, motionOff: model.motionOff)
                }
                NightOverlay(stage: model.night, rain: model.lastNight?.rain ?? .none, animate: !model.motionOff)
                if let k = run.current {
                    let p = map.pt(run.cursorX, topY - 6)
                    Carry(kind: k, angle: k.rigid ? run.angle : 0, s: map.s)
                        .position(x: p.x, y: p.y)
                        .animation(model.motionOff ? nil : .spring(response: 0.28, dampingFraction: 0.75), value: run.cursorX)
                }
                if let b = model.banner {
                    VStack {
                        Text(b)
                            .font(Theme.head(15))
                            .foregroundStyle(model.night == .dusk || model.night == .storm ? .white : Theme.ink)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(model.night == .dusk || model.night == .storm ? Theme.nightTop.opacity(0.8) : Theme.leafPaper.opacity(0.94)))
                            .padding(.top, 8)
                            .padding(.horizontal, 12)
                        Spacer()
                    }
                    .allowsHitTesting(false)
                    .transition(.opacity)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in model.setX(map.worldX(v.location.x)) }
            )
        }
        .clipped()
    }

    private var animateLast: Bool {
        model.dropCount > 0 && !model.motionOff && model.run.phase != .morning && model.night == .none && model.run.index > 0
    }

    private func stageTop(_ n: Nest) -> Double {
        let lo = max(0, Int(n.tree.cx - n.tree.spread) - 2)
        let hi = min(Tree.width - 1, Int(n.tree.cx + n.tree.spread) + 2)
        let top = (lo...hi).map { n.h[$0] }.max() ?? 20
        return max(46, top + 16)
    }
}

/// 小鳥と運んでいる材料
struct Carry: View {
    let kind: Kind
    let angle: Int
    let s: CGFloat

    var body: some View {
        VStack(spacing: -s * 0.8) {
            CarrierBird().frame(width: s * 6, height: s * 4.4)
            Canvas { ctx, size in
                let m = WorldMap(fixedScale: s, height: size.height)
                let w = Double(size.width / s)
                PieceArt.drawLoose(kind, x: w / 2, y: Double(size.height / s) / 2 - (kind == .curve ? 1 : 0), angle: angle, in: &ctx, map: m)
            }
            .frame(width: s * 14, height: s * 9)
        }
        .allowsHitTesting(false)
    }
}

/// 落とした材料が上から落ちてくる
struct FallingPiece: View {
    let piece: Piece
    let map: WorldMap
    let motionOff: Bool
    @State private var landed = false

    var body: some View {
        Canvas { ctx, _ in PieceArt.draw(piece, in: &ctx, map: map) }
            .offset(y: landed || motionOff ? 0 : -map.s * 14)
            .allowsHitTesting(false)
            .onAppear {
                guard !motionOff else { return }
                withAnimation(.interpolatingSpring(stiffness: 260, damping: 18)) { landed = true }
            }
    }
}

/// 夜に風で飛ぶ・雨で流れる材料
struct FlyingPieces: View {
    let pieces: [Piece]
    let map: WorldMap
    let motionOff: Bool
    @State private var gone = false

    var body: some View {
        Canvas { ctx, _ in for p in pieces { PieceArt.draw(p, in: &ctx, map: map) } }
            .offset(x: gone ? map.s * 40 : 0, y: gone ? map.s * 6 : 0)
            .rotationEffect(.degrees(gone ? 18 : 0))
            .opacity(gone ? 0 : 1)
            .allowsHitTesting(false)
            .onAppear {
                guard !motionOff else { gone = true; return }
                withAnimation(.easeIn(duration: 0.9)) { gone = true }
            }
    }
}

/// 夜の色・雨・月、朝の光
struct NightOverlay: View {
    let stage: NightStage
    let rain: Rain
    let animate: Bool

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.nightTop, Theme.nightBottom], startPoint: .top, endPoint: .bottom)
                .opacity(stage == .dusk ? 0.55 : (stage == .storm ? 0.72 : 0))
            if stage == .storm && rain != .none {
                if animate {
                    TimelineView(.animation(minimumInterval: 1.0 / 20)) { t in
                        RainLines(rain: rain, phase: t.date.timeIntervalSinceReferenceDate)
                    }
                } else {
                    RainLines(rain: rain, phase: 0)
                }
            }
            if stage == .dusk || stage == .storm {
                VStack {
                    // 月は左上（右上の暗い丸は撮影の検査に引っかかるため）
                    HStack {
                        Circle().fill(Color(hex: 0xFFF4C8)).frame(width: 34, height: 34)
                            .overlay(Circle().fill(Theme.nightBottom).frame(width: 26, height: 26).offset(x: 10, y: -6))
                            .clipShape(Circle())
                            .padding(.leading, 24).padding(.top, 64)
                        Spacer()
                    }
                    Spacer()
                }
            }
            if stage == .dawn {
                LinearGradient(colors: [Theme.dawn.opacity(0.45), .clear], startPoint: .topTrailing, endPoint: .bottomLeading)
            }
        }
        .allowsHitTesting(false)
        .animation(animate ? .easeInOut(duration: 0.6) : nil, value: stage)
    }
}

struct RainLines: View {
    let rain: Rain
    let phase: Double

    var body: some View {
        Canvas { ctx, size in
            var r = SeededRandom(seed: 5)
            let n = rain == .heavy ? 90 : 45
            let shift = CGFloat(phase.truncatingRemainder(dividingBy: 1)) * size.height
            for _ in 0..<n {
                let x = CGFloat(r.double()) * size.width
                let y = (CGFloat(r.double()) * size.height + shift).truncatingRemainder(dividingBy: size.height)
                var line = Path()
                line.move(to: CGPoint(x: x, y: y))
                line.addLine(to: CGPoint(x: x - 6, y: y + 16))
                ctx.stroke(line, with: .color(Theme.rain.opacity(0.8)), lineWidth: 1.4)
            }
        }
    }
}

/// 5 夜の予報（広い画面の右と、ホーム）
struct ForecastPanel: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(tr("5 夜の予報", "Five-night forecast")).font(Theme.head(17)).foregroundStyle(Theme.ink)
            ForecastRow(forecast: model.run.forecast, current: model.run.day, done: model.run.nights.count)
        }
        .padding(12)
        .background(LeafShape(tip: 0.35).fill(Color.white.opacity(0.7)))
    }
}

struct ForecastRow: View {
    let forecast: Forecast
    var current: Int = -1
    var done: Int = 0

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<Forecast.nights, id: \.self) { i in
                VStack(spacing: 3) {
                    Text(trf("%d夜", "N%d", i + 1)).font(Theme.number(12)).foregroundStyle(i == current ? Theme.leafDeep : Theme.inkSoft)
                    Image(systemName: icon(i))
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(forecast.wind[i] == .gale ? Theme.warn : Theme.nightBottom)
                        .frame(height: 22)
                    Text(word(i)).font(Theme.body(11)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(i == current ? Theme.leafSoft : Color.clear))
                .opacity(i < done ? 0.45 : 1)
            }
        }
    }

    private func icon(_ i: Int) -> String {
        switch (forecast.wind[i], forecast.rain[i]) {
        case (.gale, .none): "wind"
        case (.gale, _): "cloud.bolt.rain.fill"
        case (_, .heavy): "cloud.heavyrain.fill"
        case (_, .light): "cloud.drizzle.fill"
        case (.breeze, .none): "wind"
        default: "moon.stars.fill"
        }
    }

    private func word(_ i: Int) -> String {
        [tr("おだやか", "calm"), tr("そよ風", "breezy"), tr("強風", "gale")][forecast.wind[i].rawValue]
    }
}

/// 広い画面：今日このあと落とす材料と、その性質
struct RemainingList: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(trf("今日の材料（のこり %d）", "Today's materials (%d left)", model.run.remaining.count))
                .font(Theme.head(16)).foregroundStyle(Theme.ink)
            ForEach(Array(model.run.bag.enumerated()), id: \.offset) { i, k in
                HStack(spacing: 10) {
                    KindIcon(kind: k).frame(width: 40, height: 24)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(k.name).font(Theme.head(14)).foregroundStyle(Theme.ink)
                        Text(k.trait).font(Theme.body(12)).foregroundStyle(Theme.inkSoft).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 0)
                    if i < model.run.index {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.leaf)
                    } else if i == model.run.index && model.run.phase == .building {
                        Image(systemName: "arrow.left.circle.fill").foregroundStyle(Theme.leafDeep)
                    }
                }
                .padding(.vertical, 3)
                .padding(.horizontal, 8)
                .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(i == model.run.index && model.run.phase == .building ? Theme.leafSoft : Color.white.opacity(0.6)))
                .opacity(i < model.run.index ? 0.55 : 1)
            }
        }
    }
}
