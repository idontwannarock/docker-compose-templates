# rabbitmq-3

RabbitMQ 3.11.15 的單節點服務，給開發環境用。
映像 `rabbitmq:3.11.15-management` 是舊版本，未更新。

啟用的插件（見 `plugins.erl`）：

- `rabbitmq_management`：Web 管理介面
- `rabbitmq_web_mqtt`：MQTT over WebSocket
- `rabbitmq_prometheus`：Prometheus metrics 端點

## 啟動

```bash
docker compose up -d
```

## 連線

| Port | 用途 |
|---|---|
| 5671 | AMQP over TLS（沒有 listener，見「注意」） |
| 5672 | AMQP |
| 15672 | Management Web UI |
| 1883 | MQTT |
| 15674 | STOMP over WebSocket（沒有 listener，見「注意」） |
| 15675 | MQTT over WebSocket |
| 15692 | Prometheus metrics |

```
Management UI:  http://127.0.0.1:15672
AMQP:           amqp://guest:guest@127.0.0.1:5672
MQTT WebSocket: ws://127.0.0.1:15675/ws
Prometheus:     http://127.0.0.1:15692/metrics
```

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- 帳號與密碼都是 `guest`，只適合本機開發，不得用在對外的環境。

## 重置

```bash
docker compose down -v
```

`-v` 會刪掉 named volume `mqdata`，訊息與 queue 定義一起消失。

## 注意

- RabbitMQ 預設 `guest` 只允許從 loopback 登入。這個映像實測可以從宿主經 port 轉送用 `guest` 登入。
- 容器內實際的 listener：`5672`、`1883`、`15672`、`15675`、`15692`。
- `5671` 沒有設定 TLS 憑證，所以沒有 listener。要用必須自己掛憑證並設定 `ssl_options`。
- `15674` 需要 `rabbitmq_web_stomp`，`plugins.erl` 沒有啟用，所以沒有 listener。
- 這兩個 port 在宿主上仍可以建立 TCP 連線，因為 Docker 的 port 轉送會先接受連線。不得用「port 有開」判斷服務可用。
