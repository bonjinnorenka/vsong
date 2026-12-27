# old-vsing-search worker

`old.vsing.info/cgi-bin/search.cgi` (C++ CGI) の Cloudflare Workers 移植。

## 検証済みの同等性

本番CGIと17クエリの差分テストで完全一致(2026-12-27、実データrcsv使用)。
完全一致/部分一致/50件キャップ/空クエリ/0件ヒットの全パターンをカバー。
クエリの正規化(小仮名変換等)はクライアント側 `jslibrary/main.js` が行う設計なので、
このworkerはデコードとscanだけを再現している。

## 仕組み

- `INDEX_URL` から `search_index_a.rcsv` を取得し、isolate内メモリにキャッシュ
  (`INDEX_CACHE_SECONDS` 既定3600秒)。再取得失敗時は古いキャッシュで継続
- scanは63,290トリプルを線形走査。V8実測 約2ms/クエリ
- isolate初回のみfetch+splitコスト(数十ms)が乗る。Workers Free CPU 10ms制限との
  関係で初回リクエストが制限超過する可能性があるため、必要ならPaid化か
  パイプライン側のフォーマット最適化を検討

## deploy前にやること

1. `wrangler.jsonc` の `INDEX_URL` を実際のB2バケットURLに書き換える
   (`f000` 部分はバケット作成時に確定する `f0xx.backblazeb2.com`)
2. `npm ci && npx wrangler deploy`
3. route 設定: `old.vsing.info/cgi-bin/search.cgi*` をこのworkerに割当
   (workers.dev直接運用でも検証可能)
