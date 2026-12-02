# App Store 提出の準備

> 名前・説明・キーワードなどの正本は `docs/app-store.json`（`.github/workflows/asc.yml` の metadata が App Store Connect に API で入れる）。ここは審査の危険と、本人がすることの記録。

| 項目 | 内容 |
|---|---|
| Bundle ID | com.enludus.daily.025 |
| アプリ名 | こえだの巣：嵐の夜をこえて / Twig Nest: Stormy Nights |
| サポート URL | https://github.com/enludus-daily/app-20261202-twig-nest/issues |
| プライバシーポリシー URL | https://github.com/enludus-daily/app-20261202-twig-nest/blob/main/PRIVACY.md |
| 年齢区分の答え | すべて「なし」の想定（暴力・ギャンブル・Web 閲覧・生成 AI なし。卵が巣から転がり出る表現はあるが、割れる・傷つく描写はない）。4+ の見込み。本人が入力 |
| 輸出コンプライアンス | `ITSAppUsesNonExemptEncryption = NO`（標準の暗号だけ。ビルドの答えは asc が NO で入れる） |

## 審査の危険

- 4.3(b) の種類に当たらない理由：ゲーム（物理で積む巣づくりのパズル）。懐中電灯・効果音・壁紙・タイマー・占いなどではない。前日までのアプリ（湖のポーカー・洗濯物のタワーディフェンスなど）と仕組みも見た目も違う
- 既存のアプリとの意味のある違い：性質の違う材料（すべる葉・くっつく苔・飛びやすい羽）を枝の股に物理で組み、夜の風と雨に耐える巣を作る。巣を組むゲーム（浮かぶ巣のブロックパズル）や鳥を積むゲームはあるが、材料の性質と天気で巣が崩れるものは見当たらない
- 長く使える価値（4.2）：毎日変わる木と 5 夜の天気（だれでも同じ）、連続日数、巣の材料で変わるひなの図鑑 12 羽（Pro 30 羽）、木 12 本（Pro 30 本）
- 他社の名前・商標・見た目を使っていないか：使っていない（絵はすべて Canvas の自作。鳥は実在の種の名前だけ）
- Apple Intelligence を使う場合、使えない端末での動き：使わない

## 収益の道筋（本人が選ぶ）

- 形：買い切りの Pro ¥480（`docs/products.json`、`com.enludus.daily.025.pro`）。広告なし
- 理由：続けて増える中身（サーバー）がないので、サブスクより買い切り。物理パズル・巣づくりの買い切り（¥300〜¥800）と同じか安く、今日の木は無料のまま十分に遊べる（README「課金」）

## App プライバシーの答え（下書き。申告は本人。公開 API がない）

- データの収集：**なし**（根拠：通信しない、解析・広告 SDK なし、保存は端末の UserDefaults だけ）
- トラッキング：なし
- Privacy manifest：`App/Resources/PrivacyInfo.xcprivacy`（UserDefaults: CA92.1）

## スクリーンショット

CI の artifact `screenshots`（iPhone Duo のシミュレータ）。足りない画面は本人と相談。

## 本人がすること

- [ ] App プライバシーを申告する（API がない）
- [ ] 年齢区分を答える
- [ ] TestFlight で動作を確かめる（内部テストのグループ `daily-internal` に自動で配信される）
- [ ] スクリーンショットを確かめる
- [ ] 審査に提出する
