# timescaledb-pg17

TimescaleDB 搭配 PostgreSQL 17 的單機服務，給開發環境用。
映像是 `timescale/timescaledb-ha`，tag 為 `pg17.2-ts2.18.1`。

## 啟動

```bash
docker compose up -d
```

確認 TimescaleDB extension 已載入（必須回傳版本號）：

```bash
docker compose exec timescaledb psql -U user -d app -c "SELECT extversion FROM pg_extension WHERE extname='timescaledb';"
```

## 連線

```
host:     127.0.0.1
port:     5432
user:     user
password: 123456
database: app
```

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- 密碼只適合本機開發，不得用在對外的環境。

## 重置

刪掉資料重來：

```bash
docker compose down -v
```

`-v` 會連 named volume `data` 一起刪。有要留的資料，先 dump。

## 注意

- 這個映像（`timescaledb-ha`）的資料目錄是 `/home/postgres/pgdata/data`，不是官方 `postgres` 映像的 `/var/lib/postgresql/data`。
- volume 必須掛在 `/home/postgres/pgdata`。掛錯位置時資料寫在容器層，`docker compose down` 後就不見。
