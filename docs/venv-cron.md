# vsong venv / cron 手順

## 前提

- 実行 Python: `/usr/bin/python3` (`Python 3.12.3`)
- Oracle Instant Client: `/opt/oracle/instantclient_21_9`
- Oracle Wallet: `/opt/oracle/instantclient_21_9/network/admin/Wallet_DB202202232053`
- repo: `/home/ubuntu/vsong`

旧 cron 例の `ORACLE_HOME=/opt/oracle/instantclient_21_9` はこのホストでは使いません。
Ubuntu 24.04 + Instant Client 21.9 では `cx_Oracle` が誤った `.../lib/libclntsh.so` を見に行くため、`TNS_ADMIN` と `LD_LIBRARY_PATH` のみを設定します。

## 1. OS 依存を入れる

```bash
sudo apt-get update
sudo apt-get install -y python3.12-venv default-libmysqlclient-dev
sudo ln -s /usr/lib/aarch64-linux-gnu/libaio.so.1t64 /usr/lib/aarch64-linux-gnu/libaio.so.1
```

## 2. venv を作り直す

```bash
cd /home/ubuntu/vsong
./scripts/setup_venv.sh
```

このスクリプトは次を行います。

- `.venv` の作成
- `pip` / `wheel` の更新
- `setuptools<81` の固定
- `requirements.txt` を `--no-build-isolation` で導入

`cx_Oracle` が `pkg_resources` に依存するため、この順序で固定しています。

## 3. 手動確認

### Python と主要 import

```bash
cd /home/ubuntu/vsong
.venv/bin/python --version
.venv/bin/python -c "import cx_Oracle, MySQLdb, requests, librosa; print('imports ok')"
```

### 軽量ヘルスチェック

```bash
cd /home/ubuntu/vsong
./scripts/run_control.sh manual-check healthcheck
```

期待値:

- Oracle に接続できる
- `healthcheck ok` が出る
- 最後に `接続を切りました` が出る
- ログ用 MySQL が停止中なら `エラー記録用データベース(mysql)に接続できませんでした` が出ても継続する

## 4. 通常実行

例:

```bash
cd /home/ubuntu/vsong
./scripts/run_control.sh daily-vlist update_vlist
```

このラッパー内で以下を設定します。

- `TNS_ADMIN`
- `LD_LIBRARY_PATH`
- `.venv/bin/python`

そのため cron 側で Python パスや Oracle 環境変数を毎回書く必要はありません。

## 5. cron へ手動反映

`crontab -e` に次のように書きます。

```cron
PATH=/usr/bin:/bin

0 * * * * /home/ubuntu/vsong/scripts/run_control.sh daily-vlist update_vlist >> /home/ubuntu/vsong/logs/update_vlist.log 2>&1
```

別ジョブも同じ形式で追加します。

```cron
30 2 * * * /home/ubuntu/vsong/scripts/run_control.sh nightly healthcheck >> /home/ubuntu/vsong/logs/healthcheck.log 2>&1
```

## 6. cron 相当の動作確認

cron は最小環境で動くので、反映前に次で確認します。

```bash
env -i HOME=/home/ubuntu PATH=/usr/bin:/bin /bin/bash -lc '/home/ubuntu/vsong/scripts/run_control.sh cron-check healthcheck'
```

これが通れば、cron からも同じ経路で起動できます。

## 7. トラブルシュート

### `ensurepip is not available`

```bash
sudo apt-get install -y python3.12-venv
```

### `Can not find valid pkg-config name`

```bash
sudo apt-get install -y default-libmysqlclient-dev
```

### `ModuleNotFoundError: No module named pkg_resources`

`cx_Oracle` が新しい `setuptools` と相性が悪いです。`./scripts/setup_venv.sh` を使って venv を作り直してください。

### `DPI-1047: ... libaio.so.1`

Ubuntu 24.04 では `libaio.so.1t64` しか入らないため、互換リンクを作成してください。

```bash
sudo ln -s /usr/lib/aarch64-linux-gnu/libaio.so.1t64 /usr/lib/aarch64-linux-gnu/libaio.so.1
```
