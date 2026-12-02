import SwiftUI

/// 春の木の上を横から見た世界：若葉の緑・空の水色・小枝の茶・白い花びら。夜は藍色。
/// 12/1（夕焼けの湖・木の札）、11/30（空色のベランダ）と並べて違うように、
/// 地は明るい若葉と空、文字は濃い森の緑、ボタンは丸い葉っぱの形。書体は丸ゴシック（.rounded）。
enum Theme {
    // 若葉（主役の色）：accent / soft / deep / paper / 飾り
    static let leaf = Color(hex: 0x6DB548)
    static let leafSoft = Color(hex: 0xD6EDBE)
    static let leafDeep = Color(hex: 0x2F6B2A)
    static let leafPaper = Color(hex: 0xF4FAEA)
    static let petal = Color(hex: 0xFBE3EA)

    // 枝の茶
    static let bark = Color(hex: 0x7A5236)
    static let barkDeep = Color(hex: 0x4E321F)
    static let barkSoft = Color(hex: 0xC9A27E)
    static let twig = Color(hex: 0x8B5E3C)
    static let twigCurve = Color(hex: 0x76492B)

    // 空
    static let skyTop = Color(hex: 0xBDE5F6)
    static let skyBottom = Color(hex: 0xEAF7DC)
    static let nightTop = Color(hex: 0x16203D)
    static let nightBottom = Color(hex: 0x33466E)
    static let rain = Color(hex: 0xB4CCEC)
    static let dawn = Color(hex: 0xFFD9A0)

    // 材料
    static let moss = Color(hex: 0x4F8F3A)
    static let mossLight = Color(hex: 0x86BF5A)
    static let feather = Color(hex: 0xF6F3EC)
    static let featherShaft = Color(hex: 0xA89E90)
    static let down = Color(hex: 0xFFFFFF)
    static let silk = Color(hex: 0xEEF3FF)

    // 卵
    static let egg = Color(hex: 0xD9EFF1)
    static let eggSpot = Color(hex: 0x7E9AA0)

    // 文字（明るい地の上は濃い緑。小さい灰色の文字は使わない）
    static let ink = Color(hex: 0x1F3320)
    static let inkSoft = Color(hex: 0x3C5A3A)
    static let warn = Color(hex: 0xC0563A)
    static let gold = Color(hex: 0xE9B53C)

    // 書体：見出しは丸ゴシックの太字、本文は丸ゴシック、数は等幅
    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func head(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded).monospacedDigit() }

    // 角丸：小 10・中 18・大 28（葉っぱのボタンは非対称）
    static let radiusS: CGFloat = 10
    static let radiusM: CGFloat = 18
    static let radiusL: CGFloat = 28

    // 余白：4・8・12・16・24
    static let gap: CGFloat = 8

    // 影は 2 種類：部品（柔らかい木の影）と、持ち上がった部品
    static let shadowSoft = Color(hex: 0x2F4A20).opacity(0.14)
    static let shadowLift = Color(hex: 0x2F4A20).opacity(0.24)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

/// 葉っぱの形（左上と右下が丸く、右上と左下がとがる）
struct LeafShape: Shape {
    var tip: CGFloat = 0.28
    func path(in r: CGRect) -> Path {
        let big = min(r.height * 0.5, 22)
        let small = big * tip
        return Path(roundedRect: r, cornerRadii: RectangleCornerRadii(topLeading: big, bottomLeading: small, bottomTrailing: big, topTrailing: small), style: .continuous)
    }
}

/// 主なボタン：濃い若葉の葉っぱの形
struct LeafButtonStyle: ButtonStyle {
    var fill: Color = Theme.leafDeep
    var text: Color = .white
    var height: CGFloat = 54

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.head(17))
            .foregroundStyle(text)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(
                LeafShape()
                    .fill(fill)
                    .overlay(LeafShape().stroke(Color.white.opacity(0.25), lineWidth: 1).padding(2))
                    .shadow(color: Theme.shadowLift, radius: configuration.isPressed ? 2 : 6, y: configuration.isPressed ? 1 : 4)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// 小さいボタン：明るい若葉の丸
struct PebbleButtonStyle: ButtonStyle {
    var fill: Color = Theme.leafPaper
    var text: Color = Theme.leafDeep

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.head(15))
            .foregroundStyle(text)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                Capsule().fill(fill)
                    .overlay(Capsule().stroke(Theme.leafDeep.opacity(0.25), lineWidth: 1))
                    .shadow(color: Theme.shadowSoft, radius: 4, y: 2)
            )
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// 札：生成りの葉の地に濃い緑の文字
struct LeafCard<Content: View>: View {
    var padding: CGFloat = 14
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LeafShape(tip: 0.35)
                    .fill(Theme.leafPaper)
                    .overlay(LeafShape(tip: 0.35).stroke(Theme.leaf.opacity(0.35), lineWidth: 1))
                    .shadow(color: Theme.shadowSoft, radius: 8, y: 3)
            )
    }
}
