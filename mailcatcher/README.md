# mailcatcher

本機用的假 SMTP 伺服器。
應用程式寄出的信會停在這裡。
信件不會送到真的收件人，可以在網頁上檢視。

映像 `stpaquet/alpinemailcatcher` 的 tag 是 `latest`，未固定版本。

## 啟動

```bash
docker compose up -d
```

## 連線

```
SMTP: 127.0.0.1:1025（不需要帳密）
Web:  http://127.0.0.1:1080
```

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- 信件時間顯示 UTC。映像不讀 `TIMEZONE`，容器內也沒有 `/etc/localtime`。

## 重置

```bash
docker compose down
```

本 compose 沒有 volume，停止容器後信件會消失。

## 設定說明

| 設定 | 目的 |
|---|---|
| `MAIL_LIMIT=70` | 保留的信件數上限，映像預設為 50 |
