# Starscape Forecast — 台灣銀河攝影預報

計算台灣各攝影景點**每晚的銀河可拍時段**、**銀心走位**與**最佳拍攝時刻**。
純天文計算（不依賴外部 API），可安裝為手機 App，**離線也能使用** —— 在深山沒訊號時特別實用。

## 功能

- **銀河季總覽**：3–10 月可拍、5–8 月最佳、12–1 月休季，首頁色帶標示當月狀態
- **自訂出發地**：用目前位置、常用車站或座標設定 base，景點依直線距離排序、標示「附近」
- **自訂景點**：可新增自己的私房點（名稱／座標／海拔／光害），與內建景點一起排序計算
- **景點列表 + 地圖**：25 個台灣熱門銀河景點，含海拔／光害（Bortle）／拍攝方位
- **每晚可拍時段**：天文暮光後 ∩ 銀心仰角 > 5.4° ∩ 月亮在地平線下
- **銀心走位**：升起／過中天（最高）／落下時刻與方位，附**指北針視覺化**
- **最佳拍攝時刻**：銀心過中天（穿越大氣最少、最銳利）並夾在可拍時段內
- **月曆表**：逐日月出沒／方位／過中天／月相％／銀心資訊／可拍時段
- **天氣疊加**（選用）：中央氣象署 CWA 近 3 天夜間天氣、降雨機率、風向
- **PWA**：可加到手機主畫面，銀河計算離線可用

## 演算法

以 [astronomy-engine](https://github.com/cosinekitty/astronomy) 計算，銀心以
`DefineStar(RA 17h45m40s, Dec −29°00′28″)` 定義，由引擎處理歲差／章動；
觀測點帶入經緯度**與海拔**（地平視差）。

判定門檻：

| 參數 | 值 | 說明 |
|---|---|---|
| `GC_MIN_ALT` | 5.4° | 銀心可拍最低仰角，由參考表反推校準 |
| `SUN_DARK_ALT` | −18° | 天文暮光（天全黑） |
| `MIN_WINDOW_MIN` | 20 分 | 短於此的碎片時段視為不可拍 |

門檻 5.4° 是對照一份既有的月亮/銀河時刻表反推校正而得；逐格比對結果為月亮事件誤差 ≤4 分、時段結束誤差 ≤3 分。

## 開發

需求：Node.js 22.12 以上（Cloudflare 的 wrangler 需要；只跑 `dev`／`build` 的話 Node 20 也可以）。**不需要 Cloudflare 帳號**，也不需要任何金鑰：

```bash
npm install
npm run dev        # http://localhost:3000（predev 會自動同步景點資料）
npm run build      # 一般的 next build，可直接部署到 Vercel 或其他支援 Next.js 的平台
npm run typecheck
npm run preview    # 以 Cloudflare Workers 執行環境在本機預覽（http://localhost:8787），不需登入 Cloudflare
```

天氣功能是選用的：在 `.env` 填 `CWA_API_KEY`（`cp .env.example .env`）就會出現，沒填時天氣區塊自動隱藏。

景點資料的單一真實來源是 `data/milkyway-spots.json`；
`scripts/sync-data.mjs` 會在 dev/build 前複製到 `lib/spots-data.json` 供 bundler import。
**新增景點請改 `data/`**，不要直接改 `lib/spots-data.json`。

## 資料儲存

出發地與自訂景點都存在瀏覽器的 `localStorage`，**不會上傳到任何伺服器**，也不會在裝置之間同步：

| 鍵 | 內容 |
|---|---|
| `starscape:base` | 使用者設定的出發地 |
| `starscape:custom-spots` | 使用者新增的自訂景點 |

清除瀏覽器資料或更換裝置後這些設定會消失。自訂景點因伺服器不知其存在，
詳細頁走用戶端渲染（`/my/[id]`），天文計算完全正常，但沒有 CWA 天氣資料。

## 環境變數

| 變數 | 放在哪 | 必要 | 用途 |
|---|---|---|---|
| `CWA_API_KEY` | 線上：Worker secret；本機：`.env` | 選用 | 中央氣象署開放資料授權碼；未設定時天氣區塊自動隱藏，其餘功能不受影響 |
| `CLOUDFLARE_ACCOUNT_ID` | `.env`（不 commit） | 部署到 Cloudflare 才需要 | 個人 Cloudflare 帳號 ID。repo 是 public，ID 不寫進程式碼；`scripts/deploy.sh` 部署前會用 `wrangler whoami` 確認目前登入的身分能存取這個帳號，否則拒絕部署 |
| `CLOUDFLARE_API_TOKEN` | `.env`（不 commit） | 選用 | 部署用；留空則使用 `npx wrangler login` 的登入 |

範本見 `.env.example`；`.env` 已列在 `.gitignore`，不會被 commit。CWA 授權碼申請：[opendata.cwa.gov.tw](https://opendata.cwa.gov.tw) 註冊後於會員專區取得。

## 部署（Cloudflare Workers）

以 [OpenNext](https://opennext.js.org/cloudflare)（`@opennextjs/cloudflare`）把 Next.js 部署到 Cloudflare Workers，
網域由 `wrangler.jsonc` 的 `custom_domain` 自動綁定。

> **fork 的人請注意**：`wrangler.jsonc` 裡的網域與 KV namespace id 是本站（原作者）自己的設定。
> 要部署到你自己的帳號，請照下方「[自己部署（fork）](#自己部署fork)」修改；不改就執行部署，
> `scripts/deploy.sh` 會因為 KV id 不屬於你的帳號而拒絕部署。不想用 Cloudflare 的話見「[其他平台](#其他平台vercel-等)」。

本站的部署：

| 環境 | 網址 | 指令 |
|---|---|---|
| 測試 | https://staging.milkyway.weizard.tw | `npm run deploy:staging` |
| 正式 | https://milkyway.weizard.tw | `npm run deploy:production` |

兩個指令都會先跑 `typecheck`，再 `opennextjs-cloudflare build` → `opennextjs-cloudflare deploy`
（deploy 會把建置時預先產生的頁面寫進該環境的 KV 快取，再上傳 Worker）。
不要直接執行 `wrangler deploy`，否則會略過帳號檢查與快取寫入。
部署前 `scripts/deploy.sh` 會檢查：`.env` 有 `CLOUDFLARE_ACCOUNT_ID`、`wrangler whoami` 列出的帳號包含這個 ID、
`wrangler.jsonc` 的 KV id 已填入**且屬於這個帳號**；任一不符就停止。
`deploy.sh` 只需要 bash（macOS 內建的 3.2 或 Linux 的 4/5 皆可）、Node.js 與 `npx`。

本機以 Workers 執行環境預覽：`npm run preview`（http://localhost:8787）。

### 第一次設定（本站）

1. `cp .env.example .env`，填入 `CLOUDFLARE_ACCOUNT_ID`；`npx wrangler login`（或填 `CLOUDFLARE_API_TOKEN`）。
2. 建立 ISR 快取用的 KV namespace（正式與測試各一），把 id 填進 `wrangler.jsonc` 的 `kv_namespaces`：
   ```bash
   npx wrangler kv namespace create starscape-forecast-cache
   npx wrangler kv namespace create starscape-forecast-staging-cache
   ```
3. （選用）天氣功能：`npx wrangler secret put CWA_API_KEY --env staging`；正式站不加 `--env`。

### 自己部署（fork）

需要自己的 Cloudflare 帳號（免費方案即可）。以下步驟只要做一次：

1. 設定帳號：`cp .env.example .env`，填入你的 `CLOUDFLARE_ACCOUNT_ID`；執行 `npx wrangler login`（或在 `.env` 填 `CLOUDFLARE_API_TOKEN`）。
2. 建立 KV namespace（ISR 快取用；只要正式環境的話建一個就好）：
   ```bash
   npx wrangler kv namespace create my-milkyway-cache
   npx wrangler kv namespace create my-milkyway-staging-cache   # 需要 staging 才建
   ```
3. 修改 `wrangler.jsonc`（正式環境在最外層、測試環境在 `env.staging`）：
   - `kv_namespaces[0].id`：換成步驟 2 輸出的 id。
   - 網址二選一：
     - **沒有自己的網域**：刪掉 `routes`，把 `workers_dev` 改成 `true`，部署後網址是 `https://<name>.<你的子網域>.workers.dev`。
     - **有自己的網域**（已加入同一個 Cloudflare 帳號）：把 `routes` 的 `pattern` 換成你的網域。
   - （選用）`name` 改成你想要的 Worker 名稱；**`services[0].service` 必須跟著改成同一個名稱**（ISR 背景重新產生用）。
   - 不需要 staging 的話，整段 `env.staging` 刪掉即可（之後只用 `npm run deploy:production`）。
4. （選用）天氣：`npx wrangler secret put CWA_API_KEY`（staging 加 `--env staging`）。
5. `npm run deploy:production`（或 `npm run deploy:staging`）。

注意：PWA 安裝與使用者的本機資料（出發地、自訂景點）綁在網域上，決定網域後盡量不要再換。

### 其他平台（Vercel 等）

`npm run build` 是標準的 `next build`，不依賴 Cloudflare，可以直接匯入 Vercel（框架選 Next.js，其餘用預設值）
或部署到任何支援 Next.js 的平台。天氣功能就在該平台設定環境變數 `CWA_API_KEY`。
`wrangler.jsonc`、`open-next.config.ts`、`scripts/deploy.sh` 只供 Cloudflare 部署使用，在其他平台會被忽略。

### 快取（ISR）

景點頁 `/spots/[id]` 每小時重新產生一次（`export const revalidate = 3600`），CWA 的 `fetch` 也快取 1 小時。
在 Workers 上這些快取存在 KV（`NEXT_INC_CACHE_KV`），過期後第一個請求先拿到舊頁，同時透過
`WORKER_SELF_REFERENCE` service binding 在背景重新產生（設定見 `open-next.config.ts`）。
只用到時間型 revalidate，所以沒有設定 tag cache；若日後用到 `revalidateTag` / `revalidatePath`，需另外加上 tag cache。

### 舊站（Vercel）

https://starscape-forecast.vercel.app 是舊的部署，暫時保留、不再更新。
注意 PWA 安裝與本機資料（出發地、自訂景點）綁在網域上，從舊站換到新網域需要重新安裝、重新設定。

## 結構

```
app/          Next.js App Router（首頁景點列表、景點詳細頁、manifest）
components/   SpotDetail（月曆/精華卡）、SpotsMap、CoreCompass（指北針）等
lib/          astro（天文核心）、weather（CWA）、spots、lunar、types
data/         milkyway-spots.json — 景點資料（單一真實來源）
astro/        天文計算 PoC（獨立腳本，app 不依賴）
public/       PWA 圖示與 service worker
scripts/      sync-data（景點資料同步）、deploy.sh（Cloudflare 部署）
```

## 已知粗糙處

- 景點座標／Bortle 為粗估，需逐一實地校正
- 距離為直線距離，非實際車程（山路差異可能很大）
- 部分園區（如阿里山、東眼山）有夜間管制，實際可拍點位需再確認
- CWA 預報僅到未來 3 天，較遠的最佳夜不會有天氣標示

## 第三方服務與授權

| 項目 | 授權／政策 | 注意事項 |
|---|---|---|
| [astronomy-engine](https://github.com/cosinekitty/astronomy) | MIT | 天文計算核心 |
| [lunar-javascript](https://github.com/6tail/lunar-javascript) | MIT | 農曆換算 |
| [Leaflet](https://leafletjs.com/) | BSD-2-Clause | 地圖引擎 |
| [react-leaflet](https://react-leaflet.js.org/) | **Hippocratic 2.1** | 非 OSI 認可的開源授權，含人權相關使用限制。僅用於 `components/SpotsMap.tsx` 的 4 個元件；若需完全 OSI 相容的相依樹，可改用原生 Leaflet 重寫該檔案 |
| 地圖圖磚 | [OSM Tile Usage Policy](https://operations.osmfoundation.org/policies/tiles/) | 目前直接使用 `tile.openstreetmap.org`。該伺服器由 OSM 基金會以捐款營運，**不允許高流量的正式使用**；流量成長後應改接 MapTiler／Stadia／Protomaps 或自架。被限流時地圖會空白，但天文計算不受影響 |
| 天氣資料 | 中央氣象署開放資料 | 使用前請確認並遵循其開放資料授權條款的標示要求 |

地圖圖磚版權：© OpenStreetMap contributors

## 授權

MIT License — 見 [LICENSE](LICENSE)。歡迎自由使用、修改與散布。
