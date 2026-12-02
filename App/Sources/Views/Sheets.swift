import StoreKit
import SwiftUI

struct SheetContent: View {
    let sheet: Sheet
    var body: some View {
        switch sheet {
        case .result: ResultSheet()
        case .book: BookSheet()
        case .days: DaysSheet()
        case .settings: SettingsSheet()
        case .paywall: PaywallSheet()
        case .howto: HowtoSheet()
        }
    }
}

/// シートの共通の枠（若葉の地・上に見出しと閉じる・下に固定の操作）
private struct SheetFrame<Content: View, Bottom: View>: View {
    @Environment(AppModel.self) private var model
    var title: String
    @ViewBuilder var content: Content
    @ViewBuilder var bottom: Bottom

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) { content }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
        }
        .background(Theme.leafPaper.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                Text(title).font(Theme.title(22)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                Button { model.press(); model.activeSheet = nil } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .heavy))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Theme.leafSoft))
                        .foregroundStyle(Theme.leafDeep)
                }
                .accessibilityLabel(tr("閉じる", "Close"))
                .accessibilityIdentifier("main.close")
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 6)
            .background(Theme.leafPaper)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottom }
    }
}

/// 下に操作がないシートの、下の余白（下の端の安全な余白に地の色を敷く）
private struct SheetBottomSpacer: View {
    var body: some View {
        Theme.leafPaper.frame(height: 8).ignoresSafeArea(edges: .bottom)
    }
}

// MARK: 結果

struct ResultSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = model.summary
        let bird = s?.birdID.map { Bird.all[$0] }
        SheetFrame(title: s?.hatched == true ? tr("ひなが生まれた！", "A chick hatched!") : tr("巣立ちならず", "No chick this time")) {
            if let s {
                // 組み上げた巣（孵ったらひな、届かなかったら嵐の夜）
                ZStack(alignment: .bottomTrailing) {
                    NestCanvas(nest: model.run.nest, bloom: model.run.tree.bloom, showEgg: s.hatched, hatched: s.hatched, topY: 40)
                    if !s.hatched {
                        NightOverlay(stage: .storm, rain: .heavy, animate: false)
                    }
                    if let bird {
                        BirdBadge(bird: bird).frame(width: 110, height: 96)
                            .background(Circle().fill(Theme.leafPaper.opacity(0.92)).frame(width: 118, height: 118))
                            .padding(10)
                    }
                }
                .frame(height: 230)
                .clipShape(LeafShape(tip: 0.3))
                .accessibilityHidden(true)
                VStack(spacing: 10) {
                    if let bird {
                        Text(bird.name).font(Theme.title(30)).foregroundStyle(Theme.ink)
                        if s.newBird {
                            Text(tr("図鑑に新しく載った", "New in your chick book"))
                                .font(Theme.head(14)).foregroundStyle(.white)
                                .padding(.horizontal, 12).padding(.vertical, 5)
                                .background(Capsule().fill(Theme.leafDeep))
                        }
                        Text(trf("ヒント：%@", "Hint: %@", bird.hint)).font(Theme.body(14)).foregroundStyle(Theme.inkSoft)
                    } else {
                        Text(trf("%d 夜を越えた。あと %d 夜", "Survived %d nights. %d to go", s.nights, max(0, 5 - s.nights)))
                            .font(Theme.title(22)).foregroundStyle(Theme.ink)
                        Text(tr("器が浅いと、風の夜に卵が転がる。曲がった小枝を股に掛けて、縁を高く。",
                                "A shallow cup lets the egg roll out on windy nights. Hook bent twigs across the fork to raise the rim."))
                            .font(Theme.body(15)).foregroundStyle(Theme.inkSoft).multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                HStack(spacing: 8) {
                    fact(tr("越えた夜", "Nights"), "\(s.nights)/5")
                    fact(tr("強さ", "Sturdy"), "\(s.strength)")
                    fact(tr("器", "Cup"), model.depthWord(s.depth))
                    fact(tr("ふかふか", "Softness"), String(format: "%.1f", s.soft))
                }
                if s.kind.isDaily {
                    LeafCard {
                        HStack {
                            Image(systemName: "flame.fill").foregroundStyle(Theme.warn)
                            Text(trf("連続 %d 日。明日はちがう木と天気。", "%d-day streak. Tomorrow brings a new tree and weather.", s.streak))
                                .font(Theme.head(15)).foregroundStyle(Theme.ink)
                        }
                    }
                }
            }
        } bottom: {
            HStack(spacing: 8) {
                if let s {
                    ShareLink(item: shareText(s)) { Label(tr("共有", "Share"), systemImage: "square.and.arrow.up") }
                        .buttonStyle(PebbleButtonStyle())
                        .frame(maxWidth: .infinity)
                }
                Button { model.press(); model.activeSheet = nil } label: { Text(tr("ホームへ", "Home")) }
                    .buttonStyle(LeafButtonStyle())
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("main.resultHome")
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 8)
            .background(Theme.leafPaper.ignoresSafeArea(edges: .bottom))
        }
    }

    private func shareText(_ s: RunSummary) -> String {
        let tree = TreeInfo.all[s.treeID].name
        if let id = s.birdID {
            return trf("こえだの巣：%@ の木で 5 夜を越えて、%@ が生まれた 🪺", "Twig Nest: survived five nights in the %@ and hatched a %@ 🪺", tree, Bird.all[id].name)
        }
        return trf("こえだの巣：%@ の木で %d 夜を越えた", "Twig Nest: survived %d nights in the %@", tree, s.nights)
    }

    private func fact(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.number(18)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(Theme.body(12)).foregroundStyle(Theme.inkSoft)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(Color.white))
    }
}

// MARK: 図鑑

struct BookSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SheetFrame(title: tr("ひなの図鑑", "Chick book")) {
            Text(trf("%d / %d 羽。巣の材料で、生まれるひなが変わる。", "%d of %d found. Materials decide the chick.",
                     model.save.birds.keys.count, model.pro ? Bird.all.count : Bird.freeCount))
                .font(Theme.body(15)).foregroundStyle(Theme.inkSoft)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                ForEach(Bird.all) { b in cell(b) }
            }
        } bottom: {
            SheetBottomSpacer()
        }
    }

    @ViewBuilder private func cell(_ b: Bird) -> some View {
        let count = model.save.birds[b.id] ?? 0
        let locked = b.isPro && !model.pro
        VStack(spacing: 4) {
            BirdBadge(bird: b, known: count > 0).frame(width: 70, height: 60)
            Text(count > 0 ? b.name : (locked ? "Pro" : "？？？")).font(Theme.head(13)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
            Text(count > 0 ? trf("%d 羽", "×%d", count) : b.hint).font(Theme.body(11)).foregroundStyle(Theme.inkSoft)
                .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 130)
        .background(LeafShape(tip: 0.35).fill(count > 0 ? Color.white : Theme.leafSoft.opacity(0.45)))
        .overlay(alignment: .topTrailing) {
            if locked { Image(systemName: "lock.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.leafDeep).padding(8) }
        }
        .onTapGesture { if locked { model.openPaywall() } }
    }
}

// MARK: 過去の日

struct DaysSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        SheetFrame(title: tr("過去の木", "Past trees")) {
            Text(tr("毎日、木と天気が変わる。Pro なら過去 30 日の木にもう一度挑める。", "Every day brings a new tree and weather. Pro lets you replay the last 30 days."))
                .font(Theme.body(15)).foregroundStyle(Theme.inkSoft)
            ForEach(1...30, id: \.self) { back in
                let key = Days.offset(model.now, days: -back, calendar: model.calendar)
                row(key)
            }
        } bottom: {
            SheetBottomSpacer()
        }
    }

    private func row(_ key: String) -> some View {
        let run = RunState(kind: .past(key), seed: Days.seed(key))
        let rec = model.save.days[key]
        return Button { model.startPast(key) } label: {
            HStack(spacing: 10) {
                Text(Days.short(key)).font(Theme.number(16)).foregroundStyle(Theme.ink).frame(width: 52, alignment: .leading)
                VStack(alignment: .leading, spacing: 1) {
                    Text(run.tree.name).font(Theme.head(15)).foregroundStyle(Theme.ink)
                    Text(trf("強風 %d 夜", "%d gale nights", run.forecast.wind.filter { $0 == .gale }.count))
                        .font(Theme.body(12)).foregroundStyle(Theme.inkSoft)
                }
                Spacer()
                if let rec {
                    if let id = rec.birdID {
                        BirdBadge(bird: Bird.all[id]).frame(width: 34, height: 30)
                    } else {
                        Text(trf("%d 夜", "%d nights", rec.nights)).font(Theme.number(14)).foregroundStyle(Theme.inkSoft)
                    }
                }
                Image(systemName: model.pro ? "play.fill" : "lock.fill").foregroundStyle(Theme.leafDeep)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(Color.white))
        }
        .buttonStyle(.plain)
    }
}

// MARK: 設定

struct SettingsSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        SheetFrame(title: tr("設定", "Settings")) {
            LeafCard {
                VStack(spacing: 6) {
                    Toggle(tr("音", "Sound"), isOn: $model.soundOn).font(Theme.head(16)).foregroundStyle(Theme.ink)
                    Toggle(tr("振動", "Haptics"), isOn: $model.hapticsOn).font(Theme.head(16)).foregroundStyle(Theme.ink)
                }
                .tint(Theme.leaf)
            }
            Button { model.press(); model.activeSheet = .howto } label: { Label(tr("遊び方と材料", "How to play & materials"), systemImage: "questionmark.circle.fill") }
                .buttonStyle(PebbleButtonStyle())
            Button { model.startCalm() } label: { Label(tr("のんびり（雨なし・強風なし）", "Calm mode (no rain, no gales)"), systemImage: model.pro ? "sun.haze.fill" : "lock.fill") }
                .buttonStyle(PebbleButtonStyle())
            Button { model.openPaywall() } label: { Label(model.pro ? tr("Pro を使っています", "You have Pro") : tr("Pro を見る", "See Pro"), systemImage: "sparkles") }
                .buttonStyle(PebbleButtonStyle())
            Button { Task { await model.purchases.restore(); model.syncPro() } } label: { Text(tr("購入を復元", "Restore purchases")) }
                .buttonStyle(PebbleButtonStyle())
            LeafCard {
                VStack(alignment: .leading, spacing: 4) {
                    Text(trf("ひな %d 羽・巣 %d 回・越えた強風 %d 夜", "%d chicks · %d nests · %d gales survived",
                             model.save.hatchedTotal, model.save.playedTotal, model.save.galesTotal))
                        .font(Theme.head(15)).foregroundStyle(Theme.ink)
                    Text(trf("いちばん長い連続：%d 日", "Longest streak: %d days", model.save.bestStreak))
                        .font(Theme.body(14)).foregroundStyle(Theme.inkSoft)
                    Text(tr("データはこの端末の中だけ。集めない・送らない。", "Your data stays on this device. Nothing is collected or sent."))
                        .font(Theme.body(13)).foregroundStyle(Theme.inkSoft)
                }
            }
        } bottom: {
            SheetBottomSpacer()
        }
    }
}

// MARK: 遊び方

struct HowtoSheet: View {
    var body: some View {
        SheetFrame(title: tr("遊び方", "How to play")) {
            LeafCard {
                VStack(alignment: .leading, spacing: 6) {
                    Text(tr("1 日 8 個 → 夜 → 朝、を 5 回", "8 pieces → night → morning, five times")).font(Theme.head(16)).foregroundStyle(Theme.ink)
                    Text(tr("木の上をなぞるか ← → で動かし、「回す」で小枝の傾きを変えて「落とす」。うすい影が止まる場所。",
                            "Slide on the tree or tap ← → to move, Turn to tilt twigs, then Drop. The faint shadow shows where it lands."))
                        .font(Theme.body(14)).foregroundStyle(Theme.inkSoft).fixedSize(horizontal: false, vertical: true)
                    Text(tr("夜：上や外側の材料ほど風で飛ぶ。上に重ねた材料と苔が留める。雨は葉を流す。最後に卵が器に残っていれば朝。",
                            "Night: exposed pieces blow away; pieces on top and moss hold them down. Rain washes leaves. If the egg stays in the cup, morning comes."))
                        .font(Theme.body(14)).foregroundStyle(Theme.inkSoft).fixedSize(horizontal: false, vertical: true)
                    Text(tr("器の深さの黒い線が、今夜の目安。", "The black mark on Cup depth is tonight's target."))
                        .font(Theme.body(14)).foregroundStyle(Theme.inkSoft)
                }
            }
            ForEach(Kind.allCases, id: \.self) { k in
                HStack(spacing: 12) {
                    KindIcon(kind: k).frame(width: 56, height: 34)
                        .background(Circle().fill(Theme.leafSoft).frame(width: 52, height: 52))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(k.name + (Kind.proOnly.contains(k) ? "（Pro）" : "")).font(Theme.head(15)).foregroundStyle(Theme.ink)
                        Text(k.trait).font(Theme.body(13)).foregroundStyle(Theme.inkSoft)
                    }
                    Spacer(minLength: 0)
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(Color.white))
            }
        } bottom: {
            SheetBottomSpacer()
        }
    }
}

// MARK: Pro

struct PaywallSheet: View {
    @Environment(AppModel.self) private var model
    @State private var buying = false
    @State private var message: String?

    var body: some View {
        SheetFrame(title: tr("こえだの巣 Pro", "Twig Nest Pro")) {
            Text(tr("一度の購入で、ずっと。今日の木は無料のまま。", "One purchase, forever. Today's tree stays free."))
                .font(Theme.head(15)).foregroundStyle(Theme.ink)
            ZStack(alignment: .bottomTrailing) {
                NestCanvas(nest: Self.sample, bloom: 1, showEgg: true, topY: 40)
                HStack(spacing: -10) {
                    ForEach([12, 20, 29], id: \.self) { i in BirdBadge(bird: Bird.all[i]).frame(width: 58, height: 50) }
                }
                .padding(10)
            }
            .frame(height: 190)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radiusM))
            .accessibilityHidden(true)
            perk("tree.fill", tr("木 30 本（＋18）", "30 trees (+18)"), tr("ウメ・トチノキ・ユリノキなど、股の形がちがう木", "Plum, horse chestnut, tulip tree and more, each with its own fork"))
            perk("leaf.fill", tr("材料 3 つ：綿毛・木の皮・クモの糸", "3 materials: down, bark, spider silk"), tr("いちばんふかふか・風に強い・まわりを強く留める", "Softest, wind-proof, binds tight"))
            perk("bird.fill", tr("ひなの図鑑 30 羽（＋18）", "30 chicks (+18)"), tr("オオルリ・アカゲラ・カワセミなど", "Blue-and-white flycatcher, woodpecker, kingfisher…"))
            perk("calendar", tr("過去 30 日の木をやり直す", "Replay the last 30 days"), tr("連続が切れた日の木にも、もう一度", "Go back to the trees you missed"))
            perk("sun.haze.fill", tr("のんびり：雨なし・強風なし", "Calm mode: no rain, no gales"), tr("組むことだけを、気楽に", "Just build, no pressure"))
        } bottom: {
            VStack(spacing: 8) {
                if let product = model.purchases.products.first {
                    Button {
                        buying = true
                        Task {
                            let outcome = await model.purchases.purchase(product)
                            model.syncPro()
                            buying = false
                            switch outcome {
                            case .purchased: model.activeSheet = nil
                            case .failed: message = tr("購入できませんでした。時間をおいて試してください。", "The purchase didn't go through. Please try again later.")
                            case .pending: message = tr("承認を待っています。", "Waiting for approval.")
                            case .cancelled: break
                            }
                        }
                    } label: {
                        Text(trf("%@ で Pro にする", "Get Pro for %@", product.displayPrice))
                    }
                    .buttonStyle(LeafButtonStyle())
                    .disabled(buying || model.pro)
                    .accessibilityIdentifier("paywall.buy")
                } else {
                    Text(model.purchases.loadState == .loading ? tr("読み込み中…", "Loading…")
                         : tr("いまは購入できません。通信を確かめて、あとでもう一度開いてください。", "Purchases aren't available right now. Check your connection and try again later."))
                        .font(Theme.head(14)).foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(Color.white))
                }
                if model.pro {
                    Text(tr("Pro を使っています。ありがとう！", "You have Pro. Thank you!")).font(Theme.head(15)).foregroundStyle(Theme.leafDeep)
                }
                if let message {
                    Text(message).font(Theme.head(14)).foregroundStyle(Theme.warn)
                }
                Button {
                    Task { await model.purchases.restore(); model.syncPro() }
                } label: {
                    Text(tr("購入を復元", "Restore purchases")).font(Theme.head(15))
                }
                .foregroundStyle(Theme.leafDeep)
                .frame(minHeight: 36)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(Theme.leafSoft.ignoresSafeArea(edges: .bottom))
        }
        .task { if model.purchases.products.isEmpty { await model.purchases.load(); model.syncPro() } }
    }

    static let sample: Nest = {
        var n = Nest(tree: TreeInfo.all[12].shape)
        let steps: [(Kind, Double, Int)] = [(.bark, 30, 0), (.curve, 27, 20), (.curve, 33, -20), (.silk, 30, 0), (.moss, 29, 0), (.down, 30, 0), (.twig, 25, 40), (.twig, 35, -40)]
        for s in steps { n.drop(s.0, x: s.1, angle: s.2) }
        n.egg = n.cup().col
        return n
    }()

    private func perk(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.system(size: 20, weight: .bold)).foregroundStyle(Theme.leafDeep).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.head(16)).foregroundStyle(Theme.ink)
                Text(detail).font(Theme.body(14)).foregroundStyle(Theme.inkSoft).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(LeafShape(tip: 0.35).fill(Color.white))
    }
}
