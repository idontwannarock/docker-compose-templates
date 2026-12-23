# kafka-3

本機開發用的 Confluent Platform 7.7.2 3 節點 KRaft 叢集，使用 Docker image `confluentinc/cp-kafka:7.7.2-1-ubi8.amd64`。

Confluent Platform 7.7.x 對應 Apache Kafka 3.7.x。
對照來源是 [Confluent 版本相容性表](https://docs.confluent.io/platform/7.7/installation/versions-interoperability.html)。

這個目錄只有一份 compose 檔 `cluster.yml`，附一個 kafka-ui 與 kafka-exporter（`danielqsj/kafka-exporter`）。
`cluster.yml` 的 `platform: linux/amd64` 固定使用 amd64 image。

## 啟動

```bash
docker compose -f cluster.yml up -d
```

### 確認 broker 已就緒

`docker compose ps` 只顯示 container 是否在執行，不代表 broker 已接受連線。
`--network host` 只適用於 Linux 主機。
這個指令用 `apache/kafka:4.1.1` 的 CLI 連 broker。

```bash
docker run --rm --network host apache/kafka:4.1.1 \
  /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:39092 --list
```

指令成功回傳（exit code 為 0）代表 broker 已接受連線。

## 連線

| 項目 | 位址 |
|---|---|
| Broker（宿主） | `localhost:39092`、`localhost:39093`、`localhost:39094` |
| kafka-ui | `http://127.0.0.1:9013` |

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- Exporter 沒有對宿主開 port。metrics 在 compose 網路內的 `9308` 埠。
- 宿主的 client 連 `localhost:<port>`。同一個 compose 網路內的 container 連 `kafka-3-cluster-1:9092` 等位址。

## 重置

compose 檔沒有指定 named volume。
cp-kafka image 宣告了 `VOLUME /var/lib/kafka/data`，所以資料存在 anonymous volume。
`down` 後再 `up -d` 會從空的 broker 開始。

```bash
docker compose -f cluster.yml down -v
```

`-v` 會一併刪除 anonymous volume。

## 設定說明

### CLUSTER_ID

- 三個節點的 `CLUSTER_ID` 必須相同。
- `CLUSTER_ID` 是隨機產生的 UUID，沒有其他意義，可以共用。

換新的 `CLUSTER_ID` 時，執行下面的指令產生新值：

```bash
docker run --rm apache/kafka:4.1.1 /opt/kafka/bin/kafka-storage.sh random-uuid
```

把輸出的值貼到三個節點的 `CLUSTER_ID`。
換值前必須先執行 `down -v`。
