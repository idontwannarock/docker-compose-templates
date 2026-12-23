# kafka-4

本機開發用的 Apache Kafka 4.1.1，使用 KRaft 模式，不依賴 ZooKeeper。

這個目錄有兩份 compose 檔：

- `standalone.yml`：單節點，broker 與 controller 跑在同一個 container。
- `cluster.yml`：3 節點叢集，每個節點同時是 broker 與 controller。

兩份檔案各自附一個 kafka-ui 與 kafka-exporter（`danielqsj/kafka-exporter`）。
兩份檔案可以同時啟動，container 名稱、網路與 port 都不重複。

## 啟動

```bash
docker compose -f standalone.yml up -d
docker compose -f cluster.yml up -d
```

### 確認 broker 已就緒

`docker compose ps` 只顯示 container 是否在執行，不代表 broker 已接受連線。
`--network host` 只適用於 Linux 主機。

```bash
docker run --rm --network host apache/kafka:4.1.1 \
  /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list
```

連 `cluster.yml` 時，把 `localhost:9092` 換成 `localhost:49092`。
指令成功回傳（exit code 為 0）代表 broker 已接受連線。

## 連線

| 檔案 | Broker（宿主） | kafka-ui |
|---|---|---|
| `standalone.yml` | `localhost:9092` | `http://127.0.0.1:9010` |
| `cluster.yml` | `localhost:49092`、`localhost:49093`、`localhost:49094` | `http://127.0.0.1:9012` |

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- Exporter 沒有對宿主開 port。metrics 在 compose 網路內的 `9308` 埠。

## 重置

compose 檔沒有指定 named volume。
image 宣告了 `VOLUME`，所以資料存在 anonymous volume。
`down` 後再 `up -d` 會從空的 broker 開始。

```bash
docker compose -f standalone.yml down -v
docker compose -f cluster.yml down -v
```

`-v` 會一併刪除 anonymous volume。

## 設定說明

### CLUSTER_ID

`CLUSTER_ID` 是 KRaft 叢集的識別碼，格式為 base64 編碼的 UUID。

- `cluster.yml` 的三個節點必須使用相同的 `CLUSTER_ID`。
- `cluster.yml` 的 `CLUSTER_ID` 是隨機產生的值，沒有其他意義，可以共用。
- `standalone.yml` 沒有設定 `CLUSTER_ID`，image 會使用預設值 `5L6g3nShT-eMCtK--X86sw`。

換新的 `CLUSTER_ID` 時，執行下面的指令產生新值：

```bash
docker run --rm apache/kafka:4.1.1 /opt/kafka/bin/kafka-storage.sh random-uuid
```

把輸出的值貼到 `cluster.yml` 三個節點的 `CLUSTER_ID`。
換值前必須先執行 `down -v`。

## 踩過的坑

### 宿主與 compose 網路內的 bootstrap 位址不同

- 宿主的 client 連 `localhost:<port>`。這個 port 對應 EXTERNAL listener，broker 回傳的位址也是 `localhost:<port>`。
- 同一個 compose 網路內的 container 連 `kafka-4-standalone:9092`，cluster 則連 `kafka-4-cluster-1:9092` 等位址。
- 其他 container 內的 `localhost:<port>` 指向該 container 自己，連不到 broker。

### standalone 的 replication factor 只能是 1

`standalone.yml` 只有一個 broker。
建立 replication factor 大於 1 的 topic 會失敗。
測試多副本時改用 `cluster.yml`。
