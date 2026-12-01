#!/usr/bin/env bash
# 部署 Flutter Web 到 GitHub Pages（gh-pages 分支）。
#
# 執行：./scripts/deploy_web.sh
# 部署後網址：https://hung214.github.io/camara_QR/
#
# 注意：倉庫第一次部署後，需到 GitHub → Settings → Pages →
#       Source 選「Deploy from a branch」→ Branch 選 gh-pages / (root)。
set -euo pipefail

REPO_URL="${REPO_URL:-git@github.com:hung214/camara_QR.git}"
BASE_HREF="${BASE_HREF:-/camara_QR/}"
PAGES_URL="https://hung214.github.io${BASE_HREF}"

# 版本戳：讀取 pubspec 版本與來源 commit（要在離開 repo 目錄前取好）
APP_VERSION="$(grep -E '^version:' pubspec.yaml | awk '{print $2}')"
SOURCE_COMMIT="$(git rev-parse --short HEAD)"

echo "▸ flutter build web (release, base-href=${BASE_HREF}, v${APP_VERSION} @ ${SOURCE_COMMIT})"
flutter build web --release --base-href "${BASE_HREF}" --pwa-strategy=offline-first

DEPLOY_DIR="$(mktemp -d)/site"
cp -R build/web/ "${DEPLOY_DIR}"

# 寫入版本資訊檔：線上可直接開 version.txt 確認目前部署的版本
cat > "${DEPLOY_DIR}/version.txt" <<EOF
app_version=${APP_VERSION}
source_commit=${SOURCE_COMMIT}
built_at=$(date '+%Y-%m-%d %H:%M:%S')
pages_url=${PAGES_URL}
EOF

echo "▸ 推送 build/web → ${REPO_URL} (gh-pages)"
cd "${DEPLOY_DIR}"
git init -q -b gh-pages
git add -A
git -c user.name="deploy-bot" -c user.email="deploy@localhost" \
  commit -qm "deploy: $(date '+%Y-%m-%d %H:%M:%S') (v${APP_VERSION} @ ${SOURCE_COMMIT})"
git remote add origin "${REPO_URL}"
git push -f -q origin gh-pages

echo ""
echo "✅ 部署完成 → ${PAGES_URL}"
echo "   版本：v${APP_VERSION}（來源 commit ${SOURCE_COMMIT}）"
echo "   線上版本查詢：${PAGES_URL}version.txt"
echo "   （第一次部署需先在 GitHub Settings → Pages 啟用 gh-pages 分支）"
