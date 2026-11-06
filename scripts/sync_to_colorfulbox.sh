#!/usr/bin/env bash
# sync_to_colorfulbox.sh — vsong 生成物を ColorfulBox の公開領域へ rsync 同期
# ・/srv/vsong/wwwroot/vsong.info → CB_TARGET (既定 DRY-RUN, --apply で実行)
# ・固定ページ(basic_page)とライブラリ(jslibrary)は本番docroot側への配置(cp_htm/cp_lib相当)を
#   同期前に自動で行う (手動コマンド依存を解消)
# 接続設定は ~/vsong/sync.env:
#   CB_HOST / CB_USER / CB_PORT / CB_TARGET / CB_SSH_KEY
set -euo pipefail
cd "$(dirname "$0")/.."

DRYRUN=1
[ "${1:-}" = "--apply" ] && DRYRUN=0

if [ ! -f sync.env ]; then
  echo "sync.env がありません。sync.env.example を参照して作成してください" >&2
  exit 1
fi
# shellcheck disable=SC1091
. ./sync.env

SRCBASE=/srv/vsong/wwwroot/vsong.info
SRC="$SRCBASE/"
CGIBIN=/srv/vsong/apache/cgi-bin

# --- 固定ページ・ライブラリの配置 (cp_htm + cp_lib の本番向け配置と同等) ---
mkdir -p "$SRCBASE/watch" "$SRCBASE/search" "$SRCBASE/today" "$SRCBASE/music" "$SRCBASE/library" "$CGIBIN"
cp -f basic_page/watch-index.html   "$SRCBASE/watch/index.html"
cp -f basic_page/search-index.html  "$SRCBASE/search/index.html"
cp -f basic_page/today-index.html   "$SRCBASE/today/index.html"
cp -f basic_page/toppage-index.html "$SRCBASE/index.html"
cp -f basic_page/musictop-index.html "$SRCBASE/music/index.html"
cp -f jslibrary/main.js             "$SRCBASE/library/main.js"
cp -f jslibrary/main.css            "$SRCBASE/library/main.css"
cp -f jslibrary/search.cpp jslibrary/vdata.cpp jslibrary/vdata_query_post.cpp "$CGIBIN/" 2>/dev/null || true


# --- 静的アセット (旧docrootのutil/, 404.html, robots.txt をリポジトリ static/ から配置) ---
if [ -d static ]; then
  mkdir -p "$SRCBASE/util"
  cp -rf static/util/. "$SRCBASE/util/"
  cp -f static/404.html static/robots.txt "$SRCBASE/" 2>/dev/null || true
fi
# --- rsync 同期 ---
SSHOPT=(-p "${CB_PORT:-22}")
[ -n "${CB_SSH_KEY:-}" ] && SSHOPT+=(-i "$CB_SSH_KEY")

args=(-az --delete --human-readable
      --exclude='__pycache__' --exclude='.git' --exclude='cgi-bin/')
[ $DRYRUN -eq 1 ] && args+=(--dry-run)

echo "rsync ${SRC} -> ${CB_USER}@${CB_HOST}:${CB_TARGET} (dry_run=${DRYRUN})"
# --- cgi-bin インデックス同期 (.cgiバイナリはCB側でx86ビルド済みのため上書き禁止: --deleteなし, cpp/hpp除外) ---
cgi_rsync_args=(-az)
[ $DRYRUN -eq 1 ] && cgi_rsync_args+=(--dry-run)
rsync "${cgi_rsync_args[@]}" --exclude='*.cpp' --exclude='*.hpp' --exclude='*.cgi' -e "ssh ${SSHOPT[*]}" /srv/vsong/apache/cgi-bin/ "${CB_USER}@${CB_HOST}:${CB_TARGET%/}/cgi-bin/"

exec rsync "${args[@]}" -e "ssh ${SSHOPT[*]}" "$SRC" "${CB_USER}@${CB_HOST}:${CB_TARGET}"
