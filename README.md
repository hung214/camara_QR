# 電子發票掃描器（PWA）

Flutter Web 建置的 **台灣紙本電子發票雙 QR Code 掃描器** PWA，支援 iPhone（iOS Safari / 加入主畫面）與 Android 同時掃描發票左右兩個 QR Code，解析出發票號碼與消費明細。

- **線上測試網址**：<https://hung214.github.io/camara_QR/>
- **目前版本**：`v1.1.0`（2026-12-01，對應下方更新紀錄 #1–#6）
  - 線上部署版本可隨時查詢：<https://hung214.github.io/camara_QR/version.txt>（內含版本號與來源 commit）
  - 對應 git tag：`v1.1.0`；之後每次功能批次版本號 +0.1.0（`pubspec.yaml` 的 `version`）

## 架構與技術

| 項目 | 選擇 | 說明 |
|---|---|---|
| 框架 | Flutter 3.47（Web, Material 3） | `--pwa-strategy=offline-first` 產出 PWA |
| 掃描引擎 | `mobile_scanner 7.5` | Web 上 Safari 17+ 用原生 BarcodeDetector API，其餘瀏覽器自動 fallback 至 **zxing-wasm**（首次使用從 CDN 載入約 2MB） |
| 多碼偵測 | `BarcodeCapture.barcodes` | 一次回傳畫面中所有 QR Code，依 `**` 起始符 + 座標 x 判斷左右 |
| 發票解析 | 財政部規格書 Ver 1.9 | 77 碼票頭 + 左右碼明細合併、Big5 / UTF-8 / Base64 三種編碼 |
| 紀錄儲存 | `shared_preferences` | Web 上存於 localStorage |
| 雙機測試 | `qr_flutter` | 內建示範模式：一台顯示發票 QR、另一台掃描 |

## 專案結構

```
lib/
├── main.dart                     # App 進入點與路由
├── data/sample_invoice.dart      # 財政部官方範例（雙機示範用）
├── models/invoice.dart           # 發票 / 明細資料模型
├── services/
│   ├── invoice_parser.dart       # 核心：雙碼合併與解析邏輯
│   ├── big5_decoder*.dart        # Web 上用 TextDecoder('big5') 還原 Big5 品名
│   ├── preview_stabilizer*.dart  # 修復 iOS Safari 預覽尺寸錯亂（見更新紀錄 3）
│   ├── image_qr_scanner*.dart    # 從相簿照片解碼 QR（見更新紀錄 4）
│   └── history_store.dart        # 掃描紀錄持久化
├── screens/
│   ├── home_screen.dart          # 主畫面（HTTPS 環境檢查提示）
│   ├── scan_screen.dart          # 掃描：雙碼狀態機 + iOS PWA 相機生命週期管理
│   ├── result_screen.dart        # 解析結果（票頭 + 明細 + 警示）
│   ├── history_screen.dart       # 掃描紀錄
│   ├── manual_input_screen.dart  # 手動貼上字串測試解析（免相機）
│   ├── gallery_scan_screen.dart  # 從相簿照片掃描（見更新紀錄 4）
│   └── demo_screen.dart          # 雙機示範模式（顯示示範發票 QR）
└── widgets/scan_overlay.dart     # 左右取景框 + 掃描線動畫
```

## 版本更新紀錄

### 7. 版本標記 v1.1.0（2026-12-01）

建立版本管理機制，之後可隨時確認「目前使用／線上部署」的是哪一版：

- `pubspec.yaml` 版本升為 `1.1.0+1`，並打上 git tag `v1.1.0`（之後功能批次 +0.1.0）；
- 主畫面標題下方顯示版本號（`package_info_plus` 讀取 pubspec 版本，讀取失敗時自動隱藏）；
- `deploy_web.sh` 部署時在線上根目錄寫入 `version.txt`（版本號 + 來源 commit + 建置時間），deploy 訊息也帶上版本，線上版可直接開 <https://hung214.github.io/camara_QR/version.txt> 查詢。

### 6. 掃描畫面新增相機按鈕（拍照辨識一鍵直達）（2026-11-30）

- 掃描畫面底部面板改為**兩顆並排圖示按鈕**：📷 **直接拍照辨識**（`capture="environment"` 直接開後置鏡頭）＋ 🖼 **從相簿選擇**；
- 相機未啟動時也能用拍照辨識（走系統相機，不需 getUserMedia 權限），作為即時掃描之外的備援路徑；
- 解析結果同樣以全螢幕 Dialog 呈現，不離開掃描頁（避免 platform view 轉場問題）。

### 5. 從相簿掃描新增「直接拍照辨識」（2026-11-30）

- 圖片來源擴充為 `ImagePickSource.gallery / camera`：camera 模式在 file input 加上
  `capture="environment"`，點擊即直接開啟**後置鏡頭**拍照（iOS Safari / PWA / Android Chrome 皆支援）；
- 「從相簿掃描」頁改為雙按鈕：**直接拍照辨識**（主）＋ **從相簿選擇**（輔），拍完立即解碼並顯示預覽與左右碼狀態；
- 掃描畫面的 🖼 按鈕維持不帶 `capture`，iOS 會顯示「拍照 / 照片圖庫」系統選單，兩種來源都能用；
- 拍照來源與相簿共用同一條解碼管線（縮圖 → zxing-wasm → 原生 BarcodeDetector 備援），行為一致。

### 4. 從相簿掃描（圖片解碼）功能（2026-11-30）

mobile_scanner 的 `analyzeImage` 在 Web 不支援，自行實作圖片解碼管線：

- **檔案選擇**：隱藏 `<input type="file" accept="image/*">` 開啟系統相簿選擇器（iOS Safari/PWA 皆可用，不需相機權限），支援 `cancel` 事件偵測取消；
- **解碼管線**：Blob → `createImageBitmap` → 等比縮小繪製到 canvas（最長邊 1800px，兼顧速度與 12MP 照片的辨識率）→ 依位元組特徵嗅探 MIME（JPEG/PNG/GIF/BMP/WebP/HEIC）；
- **雙解碼引擎**：優先 **zxing-wasm 3.1.6**（IIFE build 掛 `window.ZXingWASM`，與掃描器共用同一份已載入的腳本；`tryHarder + tryRotate` 提升照片辨識率），載入失敗時退回瀏覽器原生 **BarcodeDetector**（Safari 17+）；
- **入口**：① 主畫面「從相簿掃描」獨立頁（含照片預覽與左右碼狀態）；② 掃描畫面底部 📷／🖼 按鈕（見更新紀錄 6），直接在相機頁拍照或選照片並以 Dialog 開結果（不離開相機，避免 platform view 轉場問題）；
- 解析器新增 `InvoiceParser.pickLeftRight()`：從照片中的多個 QR 值依 `**` 起始符與 77 碼規則分類左右碼（含單元測試 5 案例）。

### 3. iOS Safari「返回掃描畫面後相機預覽尺寸錯亂」修正（2026-11-30）

**現象**：iPhone 掃描完發票、查看結果返回掃描畫面後，鏡頭預覽有很高機率不再是原本的滿版尺寸（變形、黑邊或縮小）。

**根源**（從 mobile_scanner 7.5 原始碼確認）：
- Flutter Web 頁面轉場會對相機 platform view（`<video>`）做平移變換，iOS Safari 在變換後極易保留錯誤的排版狀態；
- plugin 在 `stop()` 時把 video 從畫面移除、`start()` 時重建，重建後 Safari 可能帶舊尺寸。

**修正**：
1. **結果頁改為全螢幕 Dialog**（`showGeneralDialog`，淡入 + 微縮放轉場）——底層相機的 `<video>` 元素從頭到尾不離開畫面樹、不被任何轉場變換，返回時預覽即為原樣，且相機不必重啟、速度更快；
2. **新增 `lib/services/preview_stabilizer*.dart`**——相機每次啟動/重啟後自動：等 `<video>` 拿到實際解析度（`videoWidth > 0`）→ 若被 Safari 暫停則 `play()` 恢復 → 以寬度微調（100% → 100.5% → 100%）強制 Safari 重算版面；
3. 關閉結果頁與背景回前景（相機重啟）後皆自動執行穩定程序。

### 2. 掃描介面質感升級（2026-11-29）

- 取景框重繪：柔光漸層遮罩（邊緣暗、底部漸深）、發光柔邊 + 半透明細框、20px 圓角 + 圓角括號、emerald 成功色；
- 讀取回饋：任一碼讀到時該框出現向外擴散的**脈衝環**（0.65 秒淡出）+ 中央勾勾圖示 + 淡綠填充；左右碼都讀完後掃描線自動隱藏；
- 底部面板改為**毛玻璃**（BackdropFilter 高斯模糊 + 白描邊），等待中的狀態燈改為**呼吸光點**，狀態晶片平滑變色 + 碼數淡入；
- 取景框下方新增「左碼 · 票頭」「右碼 · 明細」標籤（讀到後轉綠）。

### 1. 初版功能（2026-11-29）

- Flutter Web PWA（offline-first service worker + manifest，GitHub Pages 部署腳本）；
- `mobile_scanner 7.5` 掃描引擎：Safari 17+ 用原生 BarcodeDetector API，其餘瀏覽器 fallback 至 zxing-wasm；
- 雙 QR Code 同時偵測與合併解析（財政部規格書 Ver 1.9），支援 Big5 / UTF-8 / Base64 三種編碼，含非官方「右碼重複標頭」相容處理；
- iOS PWA 相機生命週期管理：使用者手勢啟動、背景釋放串流、前景自動重啟（防黑畫面）；
- 掃描紀錄（localStorage）、手動輸入解析、雙機示範模式（顯示示範發票 QR 供另一台掃描）；
- 解析器單元測試 13 案例。

## 兩台裝置測試流程

### 1️⃣ 部署到 GitHub Pages（HTTPS，兩台手機都能開相機）

```bash
./scripts/deploy_web.sh
```

- 部署後網址：`https://hung214.github.io/camara_QR/`
- **第一次部署**需到 GitHub 倉庫 → `Settings → Pages → Build and deployment`：
  Source 選 **Deploy from a branch**，Branch 選 **gh-pages / (root)**，儲存後等 1~2 分鐘生效。

### 2️⃣ iPhone（iOS Safari / PWA）

1. 兩台裝置都用 Safari / Chrome 開啟上面的網址（**必須 HTTPS**，相機權限要求）。
2. iPhone 點「分享 → 加入主畫面」→ 從主畫面圖示開啟即是 PWA（獨立視窗模式）。
3. 點「掃描發票」→「啟動相機」→ 允許相機權限。
4. 把發票**左右兩個 QR Code 同時對準取景框**，左右狀態燈都變綠即自動解析。

> iOS PWA 相機黑畫面防護已內建：切到背景或鎖屏時自動釋放相機串流（`visibilitychange` → 停止 track），回到前景自動重新啟動並重新綁定預覽。
>
> 💡 部署新版本後，已加入主畫面的 PWA 需**殺掉 App 重開**（或 Safari 先重新整理一次）才會抓到新版 service worker。

### 3️⃣ 沒有發票紙本？用雙機示範模式

- 裝置 A：首頁 →「雙機示範模式」→ 螢幕亮度調高，顯示官方規格書的示範發票 QR。
- 裝置 B：開「掃描發票」對準裝置 A 的畫面 → 應解析出：乾電池 1×105、口罩 1×210、牛奶 1×25，總計 340 元。

### 4️⃣ 本機開發

```bash
./scripts/run_dev.sh          # 區網 HTTP（僅能測 UI，相機不可用）
flutter run -d chrome         # 本機 Chrome（localhost 可測相機）
flutter test                  # 解析器單元測試（13 案例）
```

## 發票 QR Code 解析規則（規格書 Ver 1.9）

- **左碼前 77 碼**：字軌 10 + 民國日期 7 + 隨機碼 4 + 銷售額 8（hex）+ 總計額 8（hex）+ 買方 8 + 賣方 8 + 加密驗證 24。
- **左碼第 78 碼起**：`:自用區:品目數:總筆數:編碼:品名:數量:單價...`
- **右碼**：`**` 起始符 + 接續明細（Base64 模式時右碼整段為 Base64，先解碼再合併）。
- 編碼參數：`0` Big5（Web 端以 TextDecoder 還原）、`1` UTF-8、`2` Base64、`3` 境外電商 UTF-8。
- 官方範例：`AB11223344 1020523 9999 00000144 00000154 00000000 01234567 <24碼>:**********:3:3:1:乾電池:1:105:` ＋ `**口罩:1:210:牛奶:1:25`。

## 已知限制

- zxing-wasm 從 jsDelivr CDN 載入，**離線 PWA 首次掃描需網路**（iOS 17+ 用原生 API 不受影響）。
- 發票明細最多記載於 QR 的筆數有限，超過時會顯示「僅記載 X/Y 筆品目」提醒（此為規格行為）。
- 境外電商發票（規格三）之 10 碼金額欄位未特殊處理，解析為最佳努力。
- 相機解析度要求 1920×1080；部分 Android 裝置若對焦慢，請離發票 10~15 公分。
