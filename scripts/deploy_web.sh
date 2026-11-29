#!/usr/bin/env bash
# 部署 Flutter Web 到 GitHub Pages（gh-pages 分支）。
#
# 執行：./scripts/deploy_web.sh
# 部署後網址：https://hung214.github.io/camara_QR/
#
# 注意：倉庫第一次部署後，需到 GitHub → Settings → Pages →
#       Source 選「Deploy from a branch」→ Branch 選 gh-pages / (root)。
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/hung214/camara_QR.git}"
BASE_HREF="${BASE_HREF:-/camara_QR/}"
PAGES_URL="https://hung214.github.io${BASE_HREF}"

echo "▸ flutter build web (release, base-href=${BASE_HREF})"
flutter build web --release --base-href "${BASE_HREF}" --pwa-strategy=offline-first

DEPLOY_DIR="$(mktemp -d)/site"
cp -R build/web/ "${DEPLOY_DIR}"

echo "▸ 推送 build/web → ${REPO_URL} (gh-pages)"
cd "${DEPLOY_DIR}"
git init -q -b gh-pages
git add -A
git -c user.name="deploy-bot" -c user.email="deploy@localhost" \
  commit -qm "deploy: $(date '+%Y-%m-%d %H:%M:%S')"
git remote add origin "${REPO_URL}"
git push -f -q origin gh-pages

echo ""
echo "✅ 部署完成 → ${PAGES_URL}"
echo "   （第一次部署需先在 GitHub Settings → Pages 啟用 gh-pages 分支）"
