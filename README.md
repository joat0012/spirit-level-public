# Spirit Level

線と円だけで描いたミニマルな水準器アプリ（Flutter / Android）。
スマホの置き方を加速度センサーで判定し、平置き・縦置き・横置きの画面を自動で切り替える。

<p>
  <img src="fastlane/metadata/android/ja-JP/images/phoneScreenshots/1.png" width="180" alt="平置き">
  <img src="fastlane/metadata/android/ja-JP/images/phoneScreenshots/3.png" width="180" alt="縦置き">
  <img src="fastlane/metadata/android/ja-JP/images/phoneScreenshots/4.png" width="400" alt="横置き">
</p>

## 機能

| モード | 判定 | 表示 |
| --- | --- | --- |
| 平置き | 画面が上を向いている | 円形水準器。X（左右）/ Y（前後）の2軸を表示 |
| 縦置き | 縦向きに立てている | 棒状水準器。立てた辺の傾きを1つの角度で表示 |
| 横置き | 横向きに立てている（左右どちらも可） | 横長の棒状水準器 |

- OS の画面向きは縦固定のまま、描画だけを回転させる。端末の回転ロックがオンでも動く。
- 平置きと立てた状態の境界（45°付近）、縦と横の境界にはヒステリシスを持たせ、表示がばたつかないようにしている。
- 水平（±0.5°未満）ならミント、傾いているとコーラルで表示する。
- CAL ボタン：タップで現在モードのゼロ点を補正、長押しでリセット。補正値はモードごとに `shared_preferences` へ保存する。
- 計測中は画面スリープを防止する（`wakelock_plus`）。
- 通信・広告・解析は一切なし。

## 構成

```
lib/
  main.dart                     テーマ設定と縦固定
  screens/level_screen.dart     向き判定とモードごとのレイアウト切替
  services/tilt_service.dart    加速度の平滑化（EMA）
  services/calibration_store.dart  モード別キャリブレーションの保存
  utils/tilt_math.dart          向き判定・角度計算などの純粋関数
  theme/palette.dart            配色
  widgets/                      円形水準器・棒状水準器・角度表示・CAL ボタン
```

## 開発

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

加速度の符号が端末で逆になる場合は、`lib/utils/tilt_math.dart` の `xSign` / `ySign` で調整する。

## ストア素材

スクリーンショット（`phoneScreenshots/1〜4.png`）とフィーチャーグラフィックは、実際のウィジェットをテスト上で描画して生成する。

```sh
flutter test tool/store_assets_test.dart
```

出力先は `fastlane/metadata/android/ja-JP/images/`。通常の `flutter test` では実行されない。

## ライセンス

[MIT License](LICENSE)
