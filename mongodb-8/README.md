# mongodb-8

本機開發用的 MongoDB 8.2.4，提供單節點（`standalone.yml`）與 3 節點 replica set（`cluster.yml`）兩種設定。
每份 compose 檔各自附一個 mongo-express 與 Percona mongodb_exporter（`percona/mongodb_exporter:0.44.0`）。

兩份檔案可以同時啟動，container 名稱、volume 與 port 都不重複。

## 啟動

```bash
docker compose -f standalone.yml up -d
docker compose -f cluster.yml up -d
```

`cluster.yml` 的 `keyfile-init` 會在第一次啟動時產生 replica set 用的 keyfile，寫入 named volume `keyfile-data`。
keyfile 不在 repo 內，不得提交到 repo。
`.gitignore` 也列出了 `keyfile` 與 `mongo-keyfile`，防止手動建立的 keyfile 被提交。

`replica-init` 會等三個節點都回應後執行 `rs.initiate`，執行完就結束。
它的 exit code 不代表 replica set 已就緒，用下面「確認 replica set」的指令確認。

### 確認 replica set

Cluster 的確認指令：

```bash
docker compose -f cluster.yml exec mongodb-8-cluster-1 mongosh \
  "mongodb://root:mongodb@localhost:27017/?authSource=admin" --quiet \
  --eval 'print(rs.status().members.map(m => m.name + " " + m.stateStr).join("\n"))'
```

正常時輸出一個 `PRIMARY` 與兩個 `SECONDARY`。
`PRIMARY` 之外的節點不接受寫入。

Standalone 的確認指令：

```bash
docker compose -f standalone.yml exec mongodb-8-standalone mongosh \
  "mongodb://root:mongodb@localhost:27017/?authSource=admin" --quiet \
  --eval 'db.runCommand({ ping: 1 }).ok'
```

正常時輸出 `1`。

## 連線

| 檔案 | 服務 | 宿主 port |
|---|---|---|
| `standalone.yml` | mongod | `27017` |
| `standalone.yml` | mongo-express | `9011` |
| `cluster.yml` | `mongodb-8-cluster-1` | `27018` |
| `cluster.yml` | `mongodb-8-cluster-2` | `27019` |
| `cluster.yml` | `mongodb-8-cluster-3` | `27020` |
| `cluster.yml` | mongo-express | `9014` |

Web UI 網址：`http://127.0.0.1:9011`（standalone）、`http://127.0.0.1:9014`（cluster）。

standalone 的連線字串：

```
mongodb://root:mongodb@127.0.0.1:27017/?authSource=admin
```

cluster 的連線字串（直連 `mongodb-8-cluster-1`）：

```
mongodb://root:mongodb@127.0.0.1:27018/?authSource=admin&directConnection=true
```

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- 帳密只適合本機開發，不得用在對外的環境。
- mongo-express 沒有登入畫面（`ME_CONFIG_BASICAUTH` 為 `"false"`）。
- Exporter 的 metrics 在 `9216`，沒有對宿主開 port，只對 compose 網路內的 container 可達。

## 重置

```bash
docker compose -f standalone.yml down -v
docker compose -f cluster.yml down -v
```

`-v` 會刪掉資料 volume 與 keyfile volume。
下次 `up -d` 會重新產生 keyfile。
保留的資料先備份。

## 踩過的坑

### 宿主連 replica set 必須用 `directConnection=true`

Replica set 的成員名稱是 compose 網路內的服務名（`mongodb-8-cluster-1:27017`），宿主解析不到這些名稱。
用 `replicaSet=rs0` 加上多個 `localhost` 位址的連線字串，driver 會改連成員名稱，連線失敗。
實測從宿主用多主機字串連線，回 `MongoServerSelectionError: getaddrinfo EAI_AGAIN mongodb-8-cluster-1`。

本 README 的連線字串用 `directConnection=true` 直連單一節點。
寫入只能送到 PRIMARY，所以 port 必須是 PRIMARY 所在節點的 port。
PRIMARY 是哪個節點，以「確認 replica set」的輸出為準。

### `rs.status()` 不是一個 PRIMARY 與兩個 SECONDARY

先看 `replica-init` 的 log：

```bash
docker compose -f cluster.yml logs replica-init
```
