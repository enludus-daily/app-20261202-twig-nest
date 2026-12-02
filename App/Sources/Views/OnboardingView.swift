import SwiftUI

/// 最初の案内（3 ページ）：組む → 夜 → ひな。絵は本物の巣の決まりで組んだ見本
struct OnboardingView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let page = model.onboardingPage
        VStack(spacing: 0) {
            ZStack {
                NestCanvas(nest: Self.sample(page), bloom: 1, showEgg: page > 0, hatched: page == 2, topY: 40)
                NightOverlay(stage: page == 1 ? .storm : (page == 2 ? .dawn : .none), rain: .light, animate: false)
                if page == 0 {
                    GeometryReader { g in
                        let m = WorldMap(size: g.size, topY: 40, centerX: TreeInfo.all[0].shape.cx)
                        Carry(kind: .curve, angle: 0, s: m.s).position(m.pt(26, 33))
                    }
                }
            }
            .frame(maxHeight: .infinity)
            .clipped()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Capsule().fill(i == page ? Theme.leafDeep : Theme.leafSoft).frame(width: i == page ? 26 : 10, height: 8)
                    }
                }
                Text(title(page)).font(Theme.title(26)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail(page)).font(Theme.body(16)).foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                if page < 2 {
                    Button {
                        model.press()
                        withAnimation(model.motionOff ? nil : .easeInOut(duration: 0.3)) { model.onboardingPage += 1 }
                    } label: { Text(tr("つぎへ", "Next")) }
                        .buttonStyle(LeafButtonStyle())
                        .accessibilityIdentifier("main.onboardNext")
                } else {
                    Button {
                        model.press()
                        model.onboarded = true
                    } label: { Text(tr("はじめる", "Let's build")) }
                        .buttonStyle(LeafButtonStyle())
                        .accessibilityIdentifier("main.onboardStart")
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 8)
            .background(
                Theme.leafPaper
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: Theme.radiusL, topTrailingRadius: Theme.radiusL))
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .background(Theme.skyBottom.ignoresSafeArea())
    }

    private func title(_ p: Int) -> String {
        [tr("小鳥になって、巣を組む", "Be the bird. Build the nest."),
         tr("夜は風と雨がくる", "Nights bring wind and rain"),
         tr("5 夜を越えたら、ひなが生まれる", "Survive five nights, meet a chick")][p]
    }

    private func detail(_ p: Int) -> String {
        [tr("左右になぞって、小枝・葉・苔・羽を枝の股に落とす。曲がった小枝を股に掛けると、器が深くなる。",
            "Slide left and right, then drop twigs, leaves, moss and feathers into the fork. Bent twigs across the fork make a deeper cup."),
         tr("1 日 8 個を積んだら夜。風は外側の材料を飛ばし、雨は葉を流す。卵が器に残れば朝が来る。",
            "Eight pieces a day, then night. Wind strips loose pieces, rain washes leaves away. Keep the egg in the cup until morning."),
         tr("どんなひなが生まれるかは、巣の材料しだい。苔が多いとメジロ、羽が多いとシジュウカラ。図鑑は 12 羽。",
            "The chick depends on your materials: moss brings a white-eye, feathers a great tit. Twelve to find.")][p]
    }

    /// 案内の絵（決まった手順で組んだ巣）
    static func sample(_ page: Int) -> Nest {
        var n = Nest(tree: TreeInfo.all[0].shape)
        let steps: [(Kind, Double, Int)] = [(.twig, 30, 0), (.curve, 27, 20), (.curve, 33, -20), (.moss, 30, 0), (.leaf, 29, 0), (.twig, 24, 40), (.feather, 31, 0), (.twig, 36, -40)]
        let count = page == 0 ? 4 : steps.count
        for s in steps.prefix(count) { n.drop(s.0, x: s.1, angle: s.2) }
        n.egg = n.cup().col
        return n
    }
}
