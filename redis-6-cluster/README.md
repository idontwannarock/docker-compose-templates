# redis-6-cluster

Redis 6.0.1 的 3 主 3 從 cluster，給開發環境用。
附 redis-commander 網頁介面。
cluster 映像為 `phuongdm1987/docker-redis-cluster:1.0.0`，Redis 版本取自該映像的 `REDIS_VERSION` 環境變數。
Redis 6.0.1 是舊版本，映像未更新。

## 啟動

```bash
docker compose up -d
```

## 連線

```
cluster:         127.0.0.1:26379 - 26384（任一 port 都可以當入口）
password:        root
redis-commander: http://127.0.0.1:16500（帳號 default，密碼 root）
```

用 `redis-cli` 連到 cluster：

```bash
redis-cli -c -p 26379 -a root
```

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- 密碼只適合本機開發，不得用在對外的環境。

## 重置

本 compose 沒有 volume。停止並刪除容器：

```bash
docker compose down
```

cluster 的資料會一起消失。

## 注意

- redis-commander 設定為 cluster 模式（`IS_CLUSTER=true`）。
- cluster 節點對外宣告的 IP 是 `127.0.0.1`。
- redis-commander 容器內連到的 `127.0.0.1` 是它自己。
- cluster 模式未確認可以正常運作。
- redis-commander 映像使用 `latest` tag，未固定版本。
