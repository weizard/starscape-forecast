#!/usr/bin/env bash
# 部署到 Cloudflare Workers（OpenNext adapter）。不要直接呼叫：
#   npm run deploy:staging      → https://staging.milkyway.weizard.tw
#   npm run deploy:production   → https://milkyway.weizard.tw
# 必須在 .env 指定 CLOUDFLARE_ACCOUNT_ID（個人帳號），避免部署到其他（例如公司）帳號。
set -euo pipefail
cd "$(dirname "$0")/.."

TARGET="${1:?用法：deploy.sh staging|production}"

# 不沿用 shell 裡既有的 Cloudflare 設定（可能是公司帳號），一律以 .env 為準
unset CLOUDFLARE_ACCOUNT_ID CLOUDFLARE_API_TOKEN CF_ACCOUNT_ID CF_API_TOKEN
[[ -f .env ]] || { echo "✗ 找不到 .env，拒絕部署" >&2; exit 1; }
set -a; source .env; set +a
: "${CLOUDFLARE_ACCOUNT_ID:?請在 .env 設定 CLOUDFLARE_ACCOUNT_ID（個人 Cloudflare 帳號）}"
export CLOUDFLARE_ACCOUNT_ID
# 有設定 API Token 就用 token；否則沿用 `wrangler login` 的登入
if [[ -n "${CLOUDFLARE_API_TOKEN:-}" ]]; then export CLOUDFLARE_API_TOKEN; else unset CLOUDFLARE_API_TOKEN; fi

# 帳號 ID 不寫在 repo 裡（public repo）：改為確認目前登入的身分確實能存取 .env 指定的帳號，
# 避免 .env 填錯或登入成其他（例如公司）帳號時部署到錯的地方。
WHOAMI_JSON=$(npx wrangler whoami --json 2>/dev/null) || { echo "✗ wrangler 尚未登入（請執行 npx wrangler login），拒絕部署" >&2; exit 1; }
if ! WHOAMI_JSON="$WHOAMI_JSON" node -e '
  const w = JSON.parse(process.env.WHOAMI_JSON);
  process.exit((w.accounts || []).some((a) => a.id === process.env.CLOUDFLARE_ACCOUNT_ID) ? 0 : 1);
'; then
  echo "✗ 目前登入的 Cloudflare 身分無法存取 .env 的 CLOUDFLARE_ACCOUNT_ID，拒絕部署" >&2
  exit 1
fi

if grep -q '__[A-Z]*_KV_ID__' wrangler.jsonc; then
  echo "✗ wrangler.jsonc 的 KV namespace id 還是佔位字串，請先建立 KV（見 README「部署」）" >&2
  exit 1
fi

case "$TARGET" in
  staging)    WRANGLER_ENV=(--env staging) ;;
  production) WRANGLER_ENV=() ;;
  *) echo "未知的部署目標：$TARGET" >&2; exit 1 ;;
esac

npx opennextjs-cloudflare build
# deploy 會先把建置時預先產生的頁面寫進該環境的 KV 快取，再上傳 Worker
# macOS 內建 bash 3.2 在 set -u 下展開空陣列會報 unbound variable，所以用 ${arr[@]+...} 寫法
npx opennextjs-cloudflare deploy ${WRANGLER_ENV[@]+"${WRANGLER_ENV[@]}"}
