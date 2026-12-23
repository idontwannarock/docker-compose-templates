# opensearch-3

本機的 OpenSearch 3.2.0 叢集，給開發環境用。

叢集有 6 個節點：3 個 cluster manager（`os-manager-1` 到 `os-manager-3`）與 3 個 data（`os-data-1` 到 `os-data-3`）。
另有 OpenSearch Dashboards 與 nginx。
nginx 收 `9200` 的 HTTP 請求，再以 HTTPS 轉給 manager 節點。

## 啟動

宿主的 `vm.max_map_count` 必須至少是 `262144`：

```bash
sudo sysctl -w vm.max_map_count=262144
```

`sysctl -w` 在重開機後失效。要永久生效，把 `vm.max_map_count=262144` 寫進 `/etc/sysctl.d/` 下的檔案。

```bash
docker compose up -d
```

每個節點的 heap 寫在 env 檔的 `OPENSEARCH_JAVA_OPTS`：

| 節點 | 數量 | `-Xmx` | 檔案 |
|---|---|---|---|
| cluster manager | 3 | 512 MB | `os-manager.env` |
| data | 3 | 1 GB | `os-data.env` |

6 個節點的 heap 合計 4.5 GB。這個數字不含 Dashboards 與 nginx。

## 連線

```
API:       http://127.0.0.1:9200
Dashboards: http://127.0.0.1:5601
user:      admin
password:  DevLocal-Only-Pass!42
```

- 密碼只供本機開發用，不得用在對外的環境。
- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- `9200` 是 HTTP，`curl` 不需要 `-k`。
- 指令中的密碼必須用單引號包住，因為密碼含 `!`。

確認叢集：等 6 個節點都加入後，`status` 會是 `green`，`number_of_nodes` 會是 `6`。

```bash
curl -s -u admin:'DevLocal-Only-Pass!42' \
  'http://127.0.0.1:9200/_cluster/health?wait_for_nodes=6&wait_for_status=green&timeout=60s&pretty'
```

確認 Dashboards：下面的指令必須回 `200`。

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:5601/app/login
```

## 外掛

這份 template 不含 plugin 檔案。加裝時，用 `opensearch-plugin` 安裝。

- 外掛安裝在容器內，不在 volume 內。`docker compose down` 或 `docker compose up -d --force-recreate` 之後，必須重新安裝。
- 6 個節點都必須安裝，而且外掛版本必須與 OpenSearch 3.2.0 相同。
- 安裝後必須重啟，外掛才會載入。

Prometheus exporter（上游：`https://github.com/opensearch-project/opensearch-prometheus-exporter`）：

```bash
for n in os-manager-1 os-manager-2 os-manager-3 os-data-1 os-data-2 os-data-3; do
  docker exec "$n" /usr/share/opensearch/bin/opensearch-plugin install --batch \
    https://github.com/opensearch-project/opensearch-prometheus-exporter/releases/download/3.2.0.0/prometheus-exporter-3.2.0.0.zip
done
docker compose restart
```

IK 中文分詞（上游：`https://github.com/infinilabs/analysis-ik`）：

```bash
for n in os-manager-1 os-manager-2 os-manager-3 os-data-1 os-data-2 os-data-3; do
  docker exec "$n" /usr/share/opensearch/bin/opensearch-plugin install --batch \
    https://get.infini.cloud/opensearch/analysis-ik/3.2.0
done
docker compose restart
```

## 重置

```bash
docker compose down -v
```

`-v` 會刪掉 6 個 data volume（`opensearch-3_os-*-data`）。要留的索引必須先備份。

## 設定說明

| 檔案 | 內容 |
|---|---|
| `compose.yml` | 服務、port、volume |
| `os-manager.env` | manager 節點的設定與 heap |
| `os-data.env` | data 節點的設定與 heap |
| `os-dashboard.env` | Dashboards 連線 OpenSearch 用的帳密 |
| `nginx/nginx.conf` | 9200 的反向代理，以 HTTPS 轉給 manager 節點 |

## 踩過的坑

### 改密碼時必須改三個檔案

`os-manager.env` 與 `os-data.env` 的 `OPENSEARCH_INITIAL_ADMIN_PASSWORD`，以及 `os-dashboard.env` 的 `OPENSEARCH_PASSWORD`，三者必須相同。
只改 env 檔後，已建立的 volume 是否會更新 admin 密碼，未確認。
最直接的做法是 `docker compose down -v` 之後重新啟動。
