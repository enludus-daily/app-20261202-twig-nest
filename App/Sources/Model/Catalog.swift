import Foundation

/// 木（12 は無料、30 まで Pro）。形は巣の決まり（Tree）、名前と花の色は絵に使う
struct TreeInfo: Sendable, Identifiable {
    let id: Int
    let ja: String
    let en: String
    let shape: Tree
    /// 花・若葉の色（0 白い花・1 桃色の花・2 黄緑の若葉・3 黄色の花）
    let bloom: Int

    var name: String { tr(ja, en) }
    var isPro: Bool { id >= TreeInfo.freeCount }

    static let freeCount = 12

    static let all: [TreeInfo] = [
        TreeInfo(id: 0, ja: "ヤマザクラ", en: "Wild Cherry", shape: Tree(cx: 30, spread: 11, slopeL: 0.7, slopeR: 0.7), bloom: 1),
        TreeInfo(id: 1, ja: "コナラ", en: "Konara Oak", shape: Tree(cx: 28, spread: 12, slopeL: 0.55, slopeR: 0.9), bloom: 2),
        TreeInfo(id: 2, ja: "ケヤキ", en: "Zelkova", shape: Tree(cx: 32, spread: 10, slopeL: 0.9, slopeR: 0.6), bloom: 2),
        TreeInfo(id: 3, ja: "クスノキ", en: "Camphor", shape: Tree(cx: 30, spread: 13, slopeL: 0.5, slopeR: 0.5), bloom: 2),
        TreeInfo(id: 4, ja: "イロハモミジ", en: "Maple", shape: Tree(cx: 29, spread: 11, slopeL: 0.8, slopeR: 0.65, knotX: 24, knotH: 1.5), bloom: 2),
        TreeInfo(id: 5, ja: "ハナミズキ", en: "Dogwood", shape: Tree(cx: 31, spread: 12, slopeL: 0.6, slopeR: 0.85), bloom: 0),
        TreeInfo(id: 6, ja: "エゴノキ", en: "Snowbell", shape: Tree(cx: 30, spread: 10, slopeL: 1.0, slopeR: 1.0), bloom: 0),
        TreeInfo(id: 7, ja: "ヤマボウシ", en: "Kousa", shape: Tree(cx: 27, spread: 12, slopeL: 0.6, slopeR: 0.6), bloom: 0),
        TreeInfo(id: 8, ja: "シラカバ", en: "Birch", shape: Tree(cx: 33, spread: 11, slopeL: 0.75, slopeR: 0.55), bloom: 2),
        TreeInfo(id: 9, ja: "ブナ", en: "Beech", shape: Tree(cx: 30, spread: 12, slopeL: 0.65, slopeR: 0.95, knotX: 36, knotH: 1.2), bloom: 2),
        TreeInfo(id: 10, ja: "クヌギ", en: "Sawtooth Oak", shape: Tree(cx: 29, spread: 13, slopeL: 0.55, slopeR: 0.7), bloom: 3),
        TreeInfo(id: 11, ja: "リンゴ", en: "Apple", shape: Tree(cx: 31, spread: 11, slopeL: 0.85, slopeR: 0.75), bloom: 0),
        // Pro
        TreeInfo(id: 12, ja: "ウメ", en: "Plum", shape: Tree(cx: 30, spread: 9, slopeL: 1.1, slopeR: 0.9), bloom: 1),
        TreeInfo(id: 13, ja: "モモ", en: "Peach", shape: Tree(cx: 28, spread: 11, slopeL: 0.7, slopeR: 1.0), bloom: 1),
        TreeInfo(id: 14, ja: "ハクモクレン", en: "Magnolia", shape: Tree(cx: 31, spread: 10, slopeL: 0.95, slopeR: 0.7), bloom: 0),
        TreeInfo(id: 15, ja: "トチノキ", en: "Horse Chestnut", shape: Tree(cx: 30, spread: 14, slopeL: 0.45, slopeR: 0.5), bloom: 0),
        TreeInfo(id: 16, ja: "ホオノキ", en: "Japanese Bigleaf", shape: Tree(cx: 29, spread: 12, slopeL: 0.6, slopeR: 0.8, knotX: 33, knotH: 1.0), bloom: 0),
        TreeInfo(id: 17, ja: "カツラ", en: "Katsura", shape: Tree(cx: 32, spread: 11, slopeL: 0.8, slopeR: 0.8), bloom: 2),
        TreeInfo(id: 18, ja: "サルスベリ", en: "Crape Myrtle", shape: Tree(cx: 30, spread: 10, slopeL: 0.75, slopeR: 1.05), bloom: 1),
        TreeInfo(id: 19, ja: "ナナカマド", en: "Rowan", shape: Tree(cx: 28, spread: 12, slopeL: 0.9, slopeR: 0.6), bloom: 0),
        TreeInfo(id: 20, ja: "ミズキ", en: "Giant Dogwood", shape: Tree(cx: 31, spread: 13, slopeL: 0.5, slopeR: 0.65), bloom: 0),
        TreeInfo(id: 21, ja: "アオダモ", en: "Ash", shape: Tree(cx: 30, spread: 11, slopeL: 0.65, slopeR: 0.65, knotX: 26, knotH: 1.3), bloom: 0),
        TreeInfo(id: 22, ja: "ヒメシャラ", en: "Stewartia", shape: Tree(cx: 29, spread: 10, slopeL: 0.85, slopeR: 0.95), bloom: 0),
        TreeInfo(id: 23, ja: "オリーブ", en: "Olive", shape: Tree(cx: 32, spread: 12, slopeL: 0.7, slopeR: 0.55), bloom: 2),
        TreeInfo(id: 24, ja: "ユリノキ", en: "Tulip Tree", shape: Tree(cx: 30, spread: 12, slopeL: 0.9, slopeR: 0.9), bloom: 3),
        TreeInfo(id: 25, ja: "イチョウ", en: "Ginkgo", shape: Tree(cx: 31, spread: 11, slopeL: 0.6, slopeR: 0.75), bloom: 3),
        TreeInfo(id: 26, ja: "ハルニレ", en: "Elm", shape: Tree(cx: 29, spread: 13, slopeL: 0.65, slopeR: 0.5), bloom: 2),
        TreeInfo(id: 27, ja: "スダジイ", en: "Chinquapin", shape: Tree(cx: 30, spread: 11, slopeL: 0.8, slopeR: 0.7, knotX: 35, knotH: 1.4), bloom: 3),
        TreeInfo(id: 28, ja: "ミズナラ", en: "Mongolian Oak", shape: Tree(cx: 28, spread: 12, slopeL: 0.75, slopeR: 0.85), bloom: 2),
        TreeInfo(id: 29, ja: "ヤマナシ", en: "Wild Pear", shape: Tree(cx: 31, spread: 10, slopeL: 1.0, slopeR: 0.8), bloom: 0),
    ]

    static func pick(seed: UInt64, pro: Bool) -> TreeInfo {
        let n = pro ? all.count : freeCount
        return all[Int(seed % UInt64(n))]
    }
}

/// 巣の材料の組み合わせ（ひなの種類を決める）
struct NestTraits: Codable, Equatable, Sendable {
    var counts: [Int] = Array(repeating: 0, count: Kind.allCases.count)
    var depth: Double = 0
    var soft: Double = 0
    var galesSurvived = 0

    init() {}

    init(nest: Nest, galesSurvived: Int) {
        for p in nest.pieces { counts[p.kind.rawValue] += 1 }
        depth = nest.cup().depth
        soft = nest.softness()
        self.galesSurvived = galesSurvived
    }

    /// 特徴：材料ごとの割合 8 つ・深さ・ふかふか・越えた強風
    var features: [Double] {
        let total = Double(max(1, counts.reduce(0, +)))
        return counts.map { Double($0) / total } + [min(depth, 12) / 10, min(soft, 10) / 8, Double(galesSurvived) / 2]
    }
}

/// ひな（図鑑。12 は無料、30 まで Pro）
struct Bird: Sendable, Identifiable {
    let id: Int
    let ja: String
    let en: String
    /// 体・おなか・差し色（0xRRGGBB）
    let body: UInt32
    let belly: UInt32
    let accent: UInt32
    /// 好む巣：twig curve leaf moss feather down bark silk depth soft gale
    let likes: [Double]
    let hintJa: String
    let hintEn: String

    var name: String { tr(ja, en) }
    var hint: String { tr(hintJa, hintEn) }
    var isPro: Bool { id >= Bird.freeCount }

    static let freeCount = 12

    /// 好みとの近さ（好みの大きさで割る。何でも好きな鳥ばかり選ばれないように）
    func score(_ t: NestTraits) -> Double {
        let norm = sqrt(likes.map { $0 * $0 }.reduce(0, +))
        return zip(likes, t.features).map { $0 * $1 }.reduce(0, +) / max(norm, 0.001)
    }

    /// 巣から生まれるひな（いちばん好みに合う 1 羽）
    static func hatch(_ t: NestTraits, pro: Bool) -> Bird {
        let pool = pro ? all : Array(all.prefix(freeCount))
        var best = pool[0]
        var bestScore = -Double.infinity
        for b in pool {
            let s = b.score(t)
            if s > bestScore { best = b; bestScore = s }
        }
        return best
    }

    static let all: [Bird] = [
        Bird(id: 0, ja: "スズメ", en: "Sparrow", body: 0x9A6A44, belly: 0xEDE2CF, accent: 0x3A2A20,
             likes: [1.6, 0.2, 0.2, 0.2, 0.2, 0, 0, 0, 0.2, 0.1, 0], hintJa: "まっすぐの小枝が多い巣", hintEn: "Lots of straight twigs"),
        Bird(id: 1, ja: "メジロ", en: "White-eye", body: 0x9DB84A, belly: 0xE9EDC4, accent: 0xFFFFFF,
             likes: [0.2, 0.2, 0.2, 2.2, 0.3, 0, 0, 0, 0.1, 0.3, 0], hintJa: "苔をたっぷり", hintEn: "Plenty of moss"),
        Bird(id: 2, ja: "シジュウカラ", en: "Great Tit", body: 0x6F8A9A, belly: 0xF2F0E4, accent: 0x222428,
             likes: [0.2, 0.2, 0.1, 0.3, 2.4, 0, 0, 0, 0.1, 0.4, 0], hintJa: "羽を多めに", hintEn: "Feathers, feathers"),
        Bird(id: 3, ja: "ウグイス", en: "Bush Warbler", body: 0x8E8E5A, belly: 0xDCD8B8, accent: 0x5D5D3A,
             likes: [0.1, 0.2, 2.2, 0.3, 0.2, 0, 0, 0, 0.1, 0.3, 0], hintJa: "葉をたくさん残す", hintEn: "Keep many leaves"),
        Bird(id: 4, ja: "ヤマガラ", en: "Varied Tit", body: 0xB0603A, belly: 0xE8C9A6, accent: 0x2A2626,
             likes: [0.3, 2.2, 0.1, 0.2, 0.2, 0, 0, 0, 0.4, 0, 0], hintJa: "曲がった小枝で深い器", hintEn: "Curved twigs, deep cup"),
        Bird(id: 5, ja: "エナガ", en: "Long-tailed Tit", body: 0xE9E2E6, belly: 0xFFFFFF, accent: 0xC88A9A,
             likes: [0, 0.1, 0.2, 1.4, 1.4, 0, 0, 0, 0, 0.6, 0], hintJa: "苔と羽を半分ずつ", hintEn: "Half moss, half feathers"),
        Bird(id: 6, ja: "ジョウビタキ", en: "Daurian Redstart", body: 0x5A5856, belly: 0xD8803C, accent: 0xFFFFFF,
             likes: [1.0, 0, 1.0, 0, 0, 0, 0, 0, 0.2, 0, 0.2], hintJa: "小枝と葉", hintEn: "Twigs and leaves"),
        Bird(id: 7, ja: "ヒヨドリ", en: "Bulbul", body: 0x7C8590, belly: 0xB9BEC4, accent: 0x9A5A40,
             likes: [0.8, 0.4, 0, 0, 0, 0, 0, 0, 1.6, 0, 0.3], hintJa: "とても深い器", hintEn: "A very deep cup"),
        Bird(id: 8, ja: "ツバメ", en: "Swallow", body: 0x23305A, belly: 0xF4EEE6, accent: 0xC4463A,
             likes: [0.6, 0, 0, 1.0, 0, 0, 0, 0, 0.3, 0, 1.0], hintJa: "強風を 2 回越える", hintEn: "Survive two gales"),
        Bird(id: 9, ja: "モズ", en: "Shrike", body: 0xA8754E, belly: 0xEBDCC4, accent: 0x2C2622,
             likes: [0.9, 1.0, 0, 0, 0, 0, 0, 0, 0.3, 0, 0.5], hintJa: "2 種類の小枝で強い巣", hintEn: "Both twig kinds, sturdy"),
        Bird(id: 10, ja: "キビタキ", en: "Narcissus Flycatcher", body: 0x2B2A28, belly: 0xF2C230, accent: 0xE88A2A,
             likes: [0, 0, 1.0, 0, 1.0, 0, 0, 0, 0, 0.4, 0], hintJa: "葉と羽", hintEn: "Leaves and feathers"),
        Bird(id: 11, ja: "カワラヒワ", en: "Greenfinch", body: 0x8C8A44, belly: 0xD9CB7A, accent: 0xF0C838,
             likes: [0, 0, 0.3, 0.3, 0.3, 0, 0, 0, 0, 1.8, 0], hintJa: "とてもふかふか", hintEn: "Super soft"),
        // Pro
        Bird(id: 12, ja: "オオルリ", en: "Blue-and-white Flycatcher", body: 0x2A57A8, belly: 0xF4F4F0, accent: 0x18264A,
             likes: [0.2, 0.2, 0.2, 0.6, 0, 1.6, 0, 0, 0.3, 0.3, 0], hintJa: "綿毛を入れる", hintEn: "Add thistle down"),
        Bird(id: 13, ja: "コゲラ", en: "Pygmy Woodpecker", body: 0x6C5A4A, belly: 0xE4DCCF, accent: 0xFFFFFF,
             likes: [0.3, 0, 0, 0, 0, 0, 1.8, 0, 0.2, 0, 0.2], hintJa: "木の皮", hintEn: "Strips of bark"),
        Bird(id: 14, ja: "ルリビタキ", en: "Red-flanked Bluetail", body: 0x3D6BB8, belly: 0xEFE8DC, accent: 0xE29A3A,
             likes: [0, 0, 0.3, 0.6, 0.4, 1.2, 0, 0, 0, 0.6, 0], hintJa: "綿毛と苔", hintEn: "Down and moss"),
        Bird(id: 15, ja: "ミソサザイ", en: "Wren", body: 0x6E4C34, belly: 0xA58466, accent: 0x3E2A1C,
             likes: [0.2, 0.3, 0.6, 1.2, 0, 0, 0.6, 0, 0, 0, 0], hintJa: "苔と木の皮", hintEn: "Moss and bark"),
        Bird(id: 16, ja: "イカル", en: "Japanese Grosbeak", body: 0x8E8E94, belly: 0xC4C2C4, accent: 0xE8C030,
             likes: [0.6, 0.6, 0, 0, 0, 0, 0.8, 0, 0.6, 0, 0], hintJa: "小枝と木の皮で深く", hintEn: "Twigs, bark, deep"),
        Bird(id: 17, ja: "ホオジロ", en: "Meadow Bunting", body: 0xA4683E, belly: 0xD8B48C, accent: 0xFFFFFF,
             likes: [0.4, 0, 1.0, 0, 0, 0, 0, 0.8, 0, 0.2, 0], hintJa: "葉とクモの糸", hintEn: "Leaves and spider silk"),
        Bird(id: 18, ja: "セキレイ", en: "Wagtail", body: 0x2A2A2C, belly: 0xFFFFFF, accent: 0x9A9A9A,
             likes: [0.5, 0, 0, 0, 0.5, 0, 0, 0.6, 0, 0, 0.8], hintJa: "クモの糸で強風を越える", hintEn: "Silk through a gale"),
        Bird(id: 19, ja: "コマドリ", en: "Japanese Robin", body: 0xD0642E, belly: 0xD9D4CC, accent: 0x5A4A3A,
             likes: [0, 0.4, 0.4, 0.4, 0, 0.6, 0, 0, 0.2, 0.8, 0], hintJa: "いろいろでふかふか", hintEn: "Mixed and soft"),
        Bird(id: 20, ja: "アカゲラ", en: "Great Spotted Woodpecker", body: 0x232326, belly: 0xF2EEE6, accent: 0xD0303A,
             likes: [0, 0, 0, 0, 0, 0, 1.4, 0, 0.4, 0, 0.6], hintJa: "木の皮で強風を越える", hintEn: "Bark through a gale"),
        Bird(id: 21, ja: "カケス", en: "Jay", body: 0xB49278, belly: 0xD6C4B2, accent: 0x3A6EC8,
             likes: [0.8, 0.8, 0, 0, 0, 0, 0, 0, 0.8, 0, 0.6], hintJa: "小枝ばかりで深く強く", hintEn: "All twigs, deep, sturdy"),
        Bird(id: 22, ja: "ツグミ", en: "Dusky Thrush", body: 0x6A5040, belly: 0xF0E6D6, accent: 0xB0643A,
             likes: [0.3, 0.3, 0.6, 0.6, 0, 0, 0, 0, 0.5, 0.2, 0], hintJa: "葉と苔で深い器", hintEn: "Leaves, moss, deep cup"),
        Bird(id: 23, ja: "ムクドリ", en: "Starling", body: 0x4A4044, belly: 0x8A8086, accent: 0xE8A030,
             likes: [0.7, 0, 0.3, 0, 0.6, 0, 0, 0, 0.2, 0.3, 0], hintJa: "小枝と羽", hintEn: "Twigs and feathers"),
        Bird(id: 24, ja: "ゴジュウカラ", en: "Nuthatch", body: 0x6A84A0, belly: 0xF0E4D4, accent: 0x2A2A2E,
             likes: [0, 0, 0, 0.6, 0, 0, 1.0, 0.6, 0.2, 0, 0], hintJa: "木の皮と糸と苔", hintEn: "Bark, silk and moss"),
        Bird(id: 25, ja: "キクイタダキ", en: "Goldcrest", body: 0x8EA052, belly: 0xE0E2C0, accent: 0xF0B020,
             likes: [0, 0, 0, 0.8, 0, 0.4, 0, 1.4, 0, 0.4, 0], hintJa: "クモの糸をたっぷり", hintEn: "Lots of spider silk"),
        Bird(id: 26, ja: "ヒバリ", en: "Skylark", body: 0xA08A6A, belly: 0xE6DAC4, accent: 0x6A5440,
             likes: [0.2, 0, 1.2, 0, 0.4, 0.4, 0, 0, 0, 0.5, 0], hintJa: "葉と綿毛", hintEn: "Leaves and down"),
        Bird(id: 27, ja: "オナガ", en: "Azure-winged Magpie", body: 0x8AB0D0, belly: 0xEDE8E2, accent: 0x1E1E22,
             likes: [0.6, 0.6, 0, 0, 0, 0, 0, 0, 0.4, 0, 1.4], hintJa: "強風を 2 回、小枝で", hintEn: "Two gales on twigs"),
        Bird(id: 28, ja: "サンコウチョウ", en: "Paradise Flycatcher", body: 0x3A2E46, belly: 0xCFC8D4, accent: 0x4AA0D8,
             likes: [0, 0, 0, 0.6, 0, 0, 0.4, 1.0, 0.2, 0.2, 0.4], hintJa: "糸と苔と木の皮", hintEn: "Silk, moss and bark"),
        Bird(id: 29, ja: "カワセミ", en: "Kingfisher", body: 0x2A8AB8, belly: 0xE08A3A, accent: 0xFFFFFF,
             likes: [0, 0, 0, 0, 0, 0.8, 0.8, 0.8, 0.6, 0.6, 0.6], hintJa: "Pro の材料を全部", hintEn: "Every Pro material"),
    ]
}
