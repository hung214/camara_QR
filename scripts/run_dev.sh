#!/usr/bin/env bash
# 本機開發伺服器（區網內其他裝置可連線）。
#
# 執行：./scripts/run_dev.sh
#
# ⚠️ iOS/Android 的相機功能必須在 HTTPS 或 localhost 環境下才能使用。
#    區網 HTTP 測試只能看 UI，無法開相機；要跨裝置測相機請用：
#    1) ./scripts/deploy_web.sh 部署到 GitHub Pages（推薦），或
#    2) ngrok：ngrok http 8080 產生臨時 HTTPS 網址。
set -euo pipefail

PORT="${PORT:-8080}"
IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "127.0.0.1")

echo "▸ 本機網址：http://localhost:${PORT}"
echo "▸ 區網網址：http://${IP}:${PORT}（僅供非相機功能測試）"
echo "▸ 相機測試請使用 GitHub Pages 或 ngrok HTTPS 網址"
echo ""
flutter run -d web-server --web-hostname 0.0.0.0 --web-port "${PORT}"
