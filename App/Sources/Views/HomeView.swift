import SwiftUI

/// ホーム：今日の木（見本の巣）・5 夜の予報・連続日数とひなの数。主なボタンは下に固定
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var hSize

    var body: some View {
        Group {
            if hSize == .regular {
                HStack(spacing: 0) {
                    hero
                    VStack(spacing: 14) {
                        header
                        info
                        birdStrip
                        Spacer(minLength: 0)
                        buttons
                    }
                    .padding(18)
                    .frame(width: 360)
                    .background(Theme.leafPaper.ignoresSafeArea())
                }
            } else {
                hero
                    .safeAreaInset(edge: .top, spacing: 0) { header.padding(.horizontal, 16).padding(.bottom, 6) }
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        VStack(spacing: 12) {
                            info
                            buttons
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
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

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(tr("こえだの巣", "Twig Nest")).font(Theme.title(28)).foregroundStyle(Theme.ink)
                Text(tr("落として組んで、5 夜を越えろ", "Drop, stack, survive five nights"))
                    .font(Theme.body(13)).foregroundStyle(Theme.inkSoft)
            }
            Spacer(minLength: 4)
            Button { model.press(); model.activeSheet = .settings } label: {
                Image(systemName: "gearshape.fill").font(.system(size: 18, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.leafPaper.opacity(0.92)))
                    .foregroundStyle(Theme.leafDeep)
            }
            .accessibilityLabel(tr("設定", "Settings"))
            .accessibilityIdentifier("main.settings")
        }
        .padding(.top, 4)
    }

    private var hero: some View {
        let today = model.todayRun
        let nest = model.homeNest()
        return ZStack(alignment: .bottomLeading) {
            NestCanvas(nest: nest, bloom: today.tree.bloom, showEgg: true, topY: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(tr("今日の木", "Today's tree")).font(Theme.body(12)).foregroundStyle(Theme.inkSoft)
                Text(today.tree.name).font(Theme.title(22)).foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(LeafShape(tip: 0.35).fill(Theme.leafPaper.opacity(0.92)))
            .padding(14)
        }
    }

    private var info: some View {
        VStack(spacing: 10) {
            ForecastRow(forecast: model.todayRun.forecast, current: model.resumable.map { $0.kind == .daily(model.today) ? $0.day : -1 } ?? -1)
            HStack(spacing: 10) {
                stat(icon: "flame.fill", value: "\(model.save.streak)", label: tr("連続の日", "day streak"), tint: Theme.warn)
                stat(icon: "bird.fill", value: "\(model.save.birds.keys.count)/\(model.pro ? Bird.all.count : Bird.freeCount)",
                     label: tr("見つけたひな", "chicks found"), tint: Theme.leafDeep)
                stat(icon: "checkmark.seal.fill", value: todayMark, label: tr("今日の結果", "today"), tint: Theme.gold)
            }
        }
    }

    /// 広い画面：図鑑の 12 羽（見つけた鳥は色つき）
    private var birdStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tr("ひなの図鑑", "Chick book")).font(Theme.head(16)).foregroundStyle(Theme.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(Bird.all.prefix(Bird.freeCount)) { b in
                    BirdBadge(bird: b, known: (model.save.birds[b.id] ?? 0) > 0)
                        .frame(height: 52)
                        .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(Color.white.opacity(0.7)))
                }
            }
        }
    }

    private var todayMark: String {
        guard let r = model.save.days[model.today] else { return "—" }
        return r.nights >= 5 ? tr("孵った", "hatched") : trf("%d 夜", "%d nights", r.nights)
    }

    private func stat(icon: String, value: String, label: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 16, weight: .bold)).foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(Theme.number(17)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
                Text(label).font(Theme.body(11)).foregroundStyle(Theme.inkSoft).lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: Theme.radiusS).fill(Color.white.opacity(0.75)))
    }

    private var buttons: some View {
        VStack(spacing: 10) {
            Button { model.startDaily() } label: {
                if let r = model.resumable, r.kind == .daily(model.today) {
                    Text(trf("続きから（%d 日目の朝）", "Continue (morning of day %d)", r.day + 1))
                } else if model.playedToday {
                    Text(tr("今日の木でもう一度", "Build today's tree again"))
                } else {
                    Text(tr("今日の木で巣をつくる", "Build on today's tree"))
                }
            }
            .buttonStyle(LeafButtonStyle())
            .accessibilityIdentifier("main.daily")
            HStack(spacing: 8) {
                Button { model.startFree() } label: { Label(tr("自由に", "Free"), systemImage: "leaf.fill") }
                    .buttonStyle(PebbleButtonStyle())
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("main.free")
                Button { model.press(); model.activeSheet = .book } label: { Label(tr("図鑑", "Chicks"), systemImage: "book.fill") }
                    .buttonStyle(PebbleButtonStyle())
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("main.book")
                Button { model.press(); model.activeSheet = .days } label: { Label(tr("過去", "Past"), systemImage: "calendar") }
                    .buttonStyle(PebbleButtonStyle())
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("main.days")
            }
        }
    }
}
