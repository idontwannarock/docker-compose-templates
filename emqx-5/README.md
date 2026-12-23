# emqx-5

EMQX 5.1.6 的單節點 MQTT broker，給開發環境用。
映像 `emqx:5.1.6` 是舊版本，未更新。

## 啟動

```bash
docker compose up -d
```

## 連線

| Port | 用途 |
|---|---|
| 1884 | MQTT over TCP |
| 8883 | MQTT over SSL |
| 8083 | MQTT over WebSocket |
| 8084 | MQTT over WSS |
| 18083 | Dashboard |

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- Dashboard 的帳號是 `admin`，預設密碼是 `public`。
- 第一次登入後必須改密碼。

## 重置

本 compose 沒有 volume。停止並刪除容器：

```bash
docker compose down
```

容器內的資料會一起消失。

## 注意

- Host port `1884` 對到容器內的 `1883`。MQTT listener 用 EMQX 預設的 `1883`，已實測從宿主 `127.0.0.1:1884` 收發訊息正常。
- 在容器內執行 `emqx ctl` 會回 `Node emqx@emqx-node is not running?`，原因未確認。查 listener 與連線狀態改用 dashboard。
