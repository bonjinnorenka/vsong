#!/usr/bin/env bash
# sync_to_b2.sh — vsong 生成物を Backblaze B2 (old-vsing-info bucket) へ rclone 同期
# old.vsing.info の本番配信経路: Cloudflare CDN → B2 public bucket。
# cgi-bin の CGI 機能は Cloudflare Worker (old-vsing-search) 側が担うため、
# ここでは search_index 等のデータファイルの配置だけが目的。
#
# ・/srv/vsong/wwwroot/vsong.info → B2 バケットルート
# ・/srv/vsong/apache/cgi-bin    → バケットの cgi-bin/ (search_index_a.rcsv 等)
# ・固定ページ(basic_page)とライブラリ(jslibrary)の配置は sync_to_colorfulbox.sh と同じ
#
# 既定 DRY-RUN。--apply で実行。
#
# 接続設定は ~/vsong/b2-sync.env:
#   B2_KEY_ID / B2_APP_KEY / B2_ENDPOINT (例: https://s3.us-west-004.backblazeb2.com)
#   B2_REGION (例: us-west-004) / B2_BUCKET (例: old-vsing-info)
#
# 重要な実装メモ:
# ・--no-unicode-normalization は必須。曲名に NFC/NFD 両形のファイルが存在し
#   (2026-12時点で api/v4/music に52組)、正規化有効だと片方が欠損する。
# ・--checksum で未変更ファイルの再アップロードを避ける
#   (日次で全ファイル再生成されるが、内容が変わるのは一部)。
# ・--s3-no-head で HEAD (Class B) を削減。B2 の transaction cap 対策。
set -euo pipefail
cd "$(dirname "$0")/.."

DRYRUN=1
[ "${1:-}" = "--apply" ] && DRYRUN=0

if [ ! -f b2-sync.env ]; then
  echo "b2-sync.env がありません。b2-sync.env.example を参照して作成してください" >&2
  exit 1
fi
# shellcheck disable=SC1091
. ./b2-sync.env

# systemd 等の最小PATH環境でもユーザー領域のrcloneを見つける
if ! command -v rclone >/dev/null 2>&1; then
  if [ -x "$HOME/.local/bin/rclone" ]; then
    PATH="$HOME/.local/bin:$PATH"
  else
    echo "rclone がありません。scripts/setup_rclone.sh 等で導入してください" >&2
    exit 1
  fi
fi

SRCBASE=/srv/vsong/wwwroot/vsong.info
SRC="$SRCBASE/"
CGIBIN=/srv/vsong/apache/cgi-bin

# --- 固定ページ・ライブラリの配置 (sync_to_colorfulbox.sh と同一) ---
mkdir -p "$SRCBASE/watch" "$SRCBASE/search" "$SRCBASE/today" "$SRCBASE/music" "$SRCBASE/library" "$CGIBIN"
cp -f basic_page/watch-index.html   "$SRCBASE/watch/index.html"
cp -f basic_page/search-index.html  "$SRCBASE/search/index.html"
cp -f basic_page/today-index.html   "$SRCBASE/today/index.html"
cp -f basic_page/toppage-index.html "$SRCBASE/index.html"
cp -f basic_page/musictop-index.html "$SRCBASE/music/index.html"
cp -f jslibrary/main.js             "$SRCBASE/library/main.js"
cp -f jslibrary/main.css            "$SRCBASE/library/main.css"
cp -f jslibrary/search.cpp jslibrary/vdata.cpp jslibrary/vdata_query_post.cpp "$CGIBIN/" 2>/dev/null || true

# --- 静的アセット ---
if [ -d static ]; then
  mkdir -p "$SRCBASE/util"
  cp -rf static/util/. "$SRCBASE/util/"
  cp -f static/404.html static/robots.txt "$SRCBASE/" 2>/dev/null || true
fi

# --- rclone 共通設定 (S3互換API, bucket-scoped key 用に no-check-bucket) ---
export RCLONE_S3_PROVIDER=Other
export RCLONE_S3_ACCESS_KEY_ID="${B2_KEY_ID}"
export RCLONE_S3_SECRET_ACCESS_KEY="${B2_APP_KEY}"
export RCLONE_S3_ENDPOINT="${B2_ENDPOINT}"
export RCLONE_S3_REGION="${B2_REGION:-us-west-004}"
export RCLONE_S3_NO_CHECK_BUCKET=true
export RCLONE_S3_NO_HEAD=true

RARGS=(
  --checksum
  --no-unicode-normalization
  --transfers 16
  --checkers 8
  --stats-one-line --stats 60s
  -v
)
[ $DRYRUN -eq 1 ] && RARGS+=(--dry-run)

echo "rclone sync ${SRC} + cgi-bin -> B2 ${B2_BUCKET} (dry_run=${DRYRUN})"

# --- cgi-bin (search_index 等。バケット内パスは本番URL構造と同一の cgi-bin/) ---
rclone sync "$CGIBIN/" ":s3:${B2_BUCKET}/cgi-bin/" "${RARGS[@]}"

# --- docroot 本体 (cgi-bin は別系統で同期するので除外) ---
exec rclone sync "$SRC" ":s3:${B2_BUCKET}/" \
  --exclude='__pycache__/**' --exclude='.git/**' --exclude='cgi-bin/**' \
  "${RARGS[@]}"
