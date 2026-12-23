# portainer

Portainer CE 的網頁介面，用來管理本機的 Docker。
可以管理的範圍包含容器、映像、volume 與 network。

映像 tag `2.33.3-linux-amd64` 限定 amd64 架構，arm64 主機上未確認能否運作。

## 啟動

```bash
docker compose up -d
```

第一次開啟網頁時，必須建立 admin 帳號。

## 連線

- Web 介面：https://127.0.0.1:9443
- Edge Agent 通道：`127.0.0.1:8000`

Port 只綁 `127.0.0.1`，同網段其他機器連不到。

## 重置

```bash
docker compose down -v
```

`-v` 會刪掉 named volume `data`，也就是 Portainer 的資料。

## 注意

- `/var/run/docker.sock` 掛進了容器。
- Portainer 因此取得宿主 Docker 的完整控制權。
- 能控制 Docker 的程式，等同能取得宿主的 root 權限。
- 不得把這個服務開放到外部網路。
