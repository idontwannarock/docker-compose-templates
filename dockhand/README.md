# dockhand

Dockhand 的網頁介面，用來管理本機的 Docker。

## 啟動

```bash
docker compose up -d
```

## 連線

- Web 介面：http://127.0.0.1:3900

Port 只綁 `127.0.0.1`，同網段其他機器連不到。

## 重置

```bash
docker compose down -v
```

`-v` 會刪掉 named volume `data`，也就是 Dockhand 的資料。

## 注意

- `/var/run/docker.sock` 掛進了容器。
- Dockhand 因此取得宿主 Docker 的完整控制權。
- 能控制 Docker 的程式，等同能取得宿主的 root 權限。
- 不得把這個服務開放到外部網路。
