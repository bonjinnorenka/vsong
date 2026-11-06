# vsong

VTuberの歌動画（歌ってみた・オリジナル曲）を収集・整理し、検索・ランキング・視聴できるWebサイトを構築するプロジェクトです。

## サンプルサイト

運用中の旧版サイトをサンプルとして公開しています。

**[https://old.vsing.info/](https://old.vsing.info/)**

トップページではおすすめ曲・VTuberのランダム表示、最新の音楽、運営おすすめなどを閲覧できます。プレイリスト・視聴履歴・設定などのクライアント機能も利用可能です。

> 本リポジトリは製作途中です。上記は現時点での動作イメージの参考としてご覧ください。

## 技術構成

### アーキテクチャ概要

```
[外部API] YouTube Data API v3 / YouTube Music
       ↓
[バックエンド] Python ──→ Oracle Database (C19)  … メインデータ
       │                      ↑
       │                 MySQL … エラーログ・並列処理用一時テーブル
       ↓
[公開データ] 静的JSONファイル群（/api/v4/, /ajax/ 等）+ 静的HTML
       ↓
[フロントエンド] JavaScript (Chart.js, Dexie, YouTube IFrame API)
       ↑
[検索のみ] C++ CGI (search.cgi)
```

- **データ収集・更新**: PythonスクリプトがYouTube等からメタデータを取得し、Oracle DBへ格納
- **ページ・データ出力**: PythonがHTMLテンプレート（`basic_page/`）とJSONファイルを事前生成し、Webサーバーから静的配信
- **データ取得の基本方針**: APIサーバーは持たず、フロントエンドが静的JSONを直接取得（例: `/api/v4/videoid/{id}.json`, `/api/latest.json`, `/ajax/music/mr-*.json`）
- **検索のみ動的処理**: インデックスを用いた全文検索はC++ CGI（`jslibrary/search.cpp` → `search.cgi`）が担当
- **クライアント**: ブラウザ上でDexie（IndexedDB）によるプレイリスト・視聴履歴を管理

### バックエンド

| 区分 | 技術 |
|------|------|
| 言語 | Python 3 |
| メインDB | Oracle Database 19c (`cx_Oracle`) |
| 補助DB | MySQL（エラーログ記録・並列処理の一時データ） |
| 外部API | YouTube Data API v3, YouTube Music (`ytmusicapi`) |
| 動画・音楽取得 | `pytube`, `youtube-dl` / `yt-dlp` |
| 音楽メタデータ | `ytmusicapi` |
| 音声解析 | `librosa`, `numpy`, `ruptures`, `resampy`, Spleeter（キー推定・区間検出など） |
| 日本語処理 | `pykakasi`, `jaconv` |

主なスクリプト:

| ファイル | 役割 |
|----------|------|
| `oracle_vsong.py` | DB操作・ページ生成・データ更新の中核 |
| `control-oracle-vsong.py` | 管理用CLI（`update_vdata`, `make_page` 等） |
| `get_youtube_data.py` | YouTube API経由の動画情報取得（並列処理対応） |
| `music_data.py` | YouTube Music による楽曲検索 |
| `youtube_music_analyze.py` | 音声解析による楽曲情報の補完 |

### 静的JSON（データ配信の主体）

Python（`oracle_vsong.py`）がDBの内容をもとにJSONを書き出し、フロントエンドはそれをHTTPで取得します。

| パス | 内容 |
|------|------|
| `/api/v4/videoid/{id}.json` | 動画ごとのメタデータ |
| `/api/v4/music/{name}.json` | 楽曲ページ用データ |
| `/api/v4/ch/{name}.json` | チャンネルページ用データ |
| `/api/latest.json` | 最新動画一覧 |
| `/api/recommend.json` | 運営おすすめ |
| `/api/today/` | 今日の人気ランキング |
| `/ajax/music/`, `/ajax/ch/` | トップページのランダム表示用 |

### 検索（C++ CGI）

リアルタイム検索だけが動的処理です。Pythonが生成した検索インデックス（`search_index_a.rcsv`）を、C++ CGIが読み込んで結果を返します。

| ファイル | 役割 |
|----------|------|
| `jslibrary/search.cpp` | 検索CGI（`search.cgi`）のソース |

JSONのシリアライズには `nlohmann/json` を使用しています。

### フロントエンド

| 区分 | 技術 |
|------|------|
| マークアップ | HTML5（`basic_page/` のテンプレートから生成） |
| スタイル | CSS（`jslibrary/main.css`） |
| スクリプト | バニラJavaScript（`jslibrary/main.js`） |
| グラフ | [Chart.js](https://www.chartjs.org/) 3.x |
| ローカルストレージ | [Dexie.js](https://dexie.org/)（IndexedDB） |
| 動画再生 | YouTube IFrame Player API |
| その他 | `instant.page`（プリフェッチ）, `ismobilejs`（端末判定） |

### 主な機能

- VTuberチャンネル・歌動画の一覧・検索・ランキング
- おすすめ曲・VTuberのランダム表示
- クライアントサイドのプレイリスト・視聴履歴
- 再生数などの統計グラフ（Chart.js）
- サイトマップ・各種静的ページの自動生成

## 利用モジュール一覧

### Python

```
cx_Oracle
pytube
ytmusicapi
requests
MySQLdb
librosa
numpy
ruptures
resampy
pykakasi
jaconv
isodate
```

## Python 依存ライブラリ
`requirements.txt` にまとめています。

### インストールコマンド
```bash
pip install -r requirements.txt
```

### 外部サービス

- Oracle Database 19c
- YouTube Data API v3
- YT Music(ytmusicapi)
