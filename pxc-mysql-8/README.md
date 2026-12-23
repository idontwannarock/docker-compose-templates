# pxc-mysql-8

本機單節點 Percona XtraDB Cluster（PXC）8.0，給開發環境用。

PXC 是 MySQL 加上 Galera 同步複寫的版本。
這份設定開著 `pxc_strict_mode=ENFORCING`（PXC 預設）和 `lower_case_table_names=1`。
正式環境若是 PXC，本機用它會比乾淨的 `mysql:8.0` 更接近正式環境的行為。

## 啟動

```bash
docker compose up -d
docker compose ps     # 等 STATUS 變成 healthy
```

第一次啟動到 healthy 的時間依機器而定，實測 28 秒到 3 分鐘。原因見下面「啟動很慢」。

確認 `conf/custom.cnf` 有被載入（必須回 `1	1`）：

```bash
docker compose exec pxc-mysql-8 mysql -uroot -proot -N -e "SELECT @@lower_case_table_names, @@skip_name_resolve"
```

mysqld 會略過 world-writable 的設定檔。從 Windows 掛載的目錄 clone 時，`custom.cnf` 權限可能是 `0777`，設定就不會生效。

## 連線

```
host:     127.0.0.1
port:     3306
user:     root
password: root
database: app
```

- Port 只綁 `127.0.0.1`，同網段其他機器連不到。
- 時區是 `Asia/Taipei`。要改就改 `compose.yml` 的 `TZ`。
- 帳密只適合本機開發，不得用在對外的環境。

## 重置

刪掉資料重來：

```bash
docker compose down -v
```

`-v` 會連 named volume `data` 一起刪。有要留的資料，先 dump。

## 設定說明

`conf/custom.cnf` 會掛進容器的 `/etc/percona-xtradb-cluster.conf.d`。每一行的原因寫在檔案註解。

| 設定 | 目的 |
|---|---|
| `lower_case_table_names=1` | table name 不分大小寫 |
| `skip_name_resolve=ON` | 從宿主連線不再卡在反解（WSL2 上實測約 8 秒） |

## 踩過的坑

### 啟動很慢，而且中途連不上

PXC 的 entrypoint 會啟動 mysqld 兩次：

1. 第一次只開 socket，不開 TCP（log 裡是 `port: 0`），用來建帳號與初始化。
2. 第一次結束後，entrypoint 關掉 mysqld。
3. 第二次才開 TCP `port: 3306`，Galera bootstrap 後進入 `Synced`。

實測從啟動到 healthy：WSL2 上 156–183 秒，16 核的 Linux 主機上 28 秒。
所以 healthcheck 的 `start_period` 設 120 秒、`retries` 設 15。
機器較慢時若仍被標成 `unhealthy`，再加大這兩個值。

### `mysqladmin ping` 的訊息會誤導

- 切換期間 healthcheck 回 `Can't connect to MySQL server on '127.0.0.1:3306' (111)`，看起來像沒起來。
- 起來之後回 `Access denied for user 'mysql'@'127.0.0.1'`，但 exit code 是 0。

`mysqladmin ping` 只要 server 有回應就算成功。判斷 mysqld 死活必須看 exit code，不看 stderr。
healthcheck 不帶帳密，就是利用這個行為，也避免密碼出現在容器內的 `ps`。

### `lower_case_table_names` 不能事後改

MySQL 8+ 把這個值寫進 data dictionary。
datadir 建好後再改 `custom.cnf`，mysqld 會拒絕啟動。
改值的步驟：

1. dump 要留的資料。
2. 執行 `docker compose down -v`。
3. 修改 `conf/custom.cnf`。
4. 執行 `docker compose up -d`。
5. 匯回資料。

### 匯入 `mysqldump` 的檔案時報 `ERROR 1105`

`mysqldump` 預設會寫 `LOCK TABLES ... WRITE;` 與 `UNLOCK TABLES;`。
`pxc_strict_mode=ENFORCING` 拒絕 `LOCK TABLES`。
任選一種做法：

- dump 時加 `--skip-add-locks --skip-lock-tables`。
- 匯入前刪掉那兩種行：

  ```bash
  sed -E '/^(LOCK TABLES|UNLOCK TABLES)/d' dump.sql > dump.nolock.sql
  ```

`--single-transaction` 只影響 dump 時的讀取一致性，不會拿掉輸出裡的 `LOCK TABLES`。

### `skip_name_resolve` 讓 `@localhost` 帳號從 TCP 連不進來

開了 `skip_name_resolve` 之後，從 `127.0.0.1` 走 TCP 的連線算 `@127.0.0.1`，不算 `@localhost`。

- `root@'%'` 由 entrypoint 自動建立，不受影響。
- `docker compose exec pxc-mysql-8 mysql -uroot -proot` 不帶 `-h` 時走 socket，仍算 `localhost`。
- 自己建應用帳號時，必須用 `@'%'` 或 `@'127.0.0.1'`。

## 擴成多節點

這份設定只跑單節點。`compose.yml` 沒設 `CLUSTER_JOIN`，所以節點會 bootstrap 成新 cluster。
要加節點時，新節點設 `CLUSTER_JOIN=pxc-mysql-8`。
節點間 SST 加密需要另外準備 SSL 憑證，並在 `custom.cnf` 加 `[sst]` 段。這部分未驗證。
