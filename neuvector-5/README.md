# neuvector-5

本機的 NeuVector controller 與 scanner，給映像檔的 CVE 掃描用。
不含 enforcer 與 manager。

Controller 釘在 5.7.0，scanner 追 `latest`。
理由見下面「踩過的坑」。

## 啟動

啟動前必須先執行 `init-secrets.sh`，宿主必須安裝 `openssl`。

```bash
./init-secrets.sh
docker compose up -d
```

`init-secrets.sh` 會在 `secrets/` 產生 store passphrase 與內部 CA 憑證。
`secrets/` 不進 git。
Scanner 約 3 分鐘後才會註冊到 controller。第一次啟動還要加上拉 image 的時間，實測共約 7 分鐘。確認方式見下一節。

## 連線

- Controller 的 REST API：`https://127.0.0.1:10443`
- 帳號：`admin`
- 密碼：`admin`，只供本機開發用。

API 的憑證不受系統信任，`curl` 必須加 `-k`。
Port 只綁 `127.0.0.1`。密碼是固定的 `admin`，不得改綁到 `127.0.0.1` 以外的位址。

## 確認 scanner 已註冊

登入取得 token，再列出 scanner：

```bash
TOKEN=$(curl -sk -X POST https://127.0.0.1:10443/v1/auth \
  -H 'Content-Type: application/json' \
  -d '{"password":{"username":"admin","password":"admin"}}' \
  | grep -o '"token":"[^"]*"' | head -1 | cut -d'"' -f4)
curl -sk -H "X-Auth-Token: $TOKEN" https://127.0.0.1:10443/v1/scan/scanner
```

註冊成功時，回應的 `scanners` 會有一筆，且含 `cvedb_version`。
剛啟動時，等約 3 分鐘再查。

## 更新 CVE 資料庫

CVE 資料庫在 scanner 映像檔內。執行中的 scanner 保留啟動時的資料庫。
只重建 scanner，controller 不動：

```bash
docker compose pull scanner && docker compose up -d --force-recreate --no-deps scanner
```

實測（5.7.0）約 1 分鐘完成。
查看版本：

```bash
docker exec neuvector-scanner scanner -v -d /etc/neuvector/db/
```

## 重置

停止：

```bash
docker compose down
```

Controller 的資料 volume `neuvector-5_nv-data` 會保留。
連 volume 一起刪除：

```bash
docker compose down -v
```

`-v` 會刪掉 `neuvector-5_nv-data`。要留的設定必須先備份。

## 踩過的坑

### Scanner 無法註冊：`V3 register failed - error=EOF`

Controller 太舊，接受不了目前的 CVE 資料庫。
Controller 5.6.4 與 5.6.5 在 cvedb 4.332（約 348,000 筆）時拒絕 scanner 註冊。
5.7.0 可以註冊（2026-11-24 實測）。
Controller 版本必須釘住，不得用 `latest`。
要換版本時，改 `compose.yml` 的 image 版本，然後執行：

```bash
docker compose down && docker compose up -d
```

### 不得只重啟 controller

只重啟 controller 會留下舊的 `lock/scanner_db_upload`。
之後 scanner 無法註冊。
重啟時必須執行 `docker compose down && docker compose up -d`，把整個 stack 一起重啟。

### Docker socket 的權限

Controller 與 scanner 都掛載宿主的 `/var/run/docker.sock`。
容器取得宿主 Docker 的讀取權限。
`:ro` 不會擋住 Docker API 的呼叫。
