# focus-db —— 共享 PostgreSQL

给多个应用用的**一个** PostgreSQL 实例：每个应用一个库 + 一个专用账号，互相不可见。

- 容器：`platform-postgres`（`postgres:16-alpine`），数据卷 `pg-data`
- 网络：只挂 `data`（external），**不建 Traefik 路由、不暴露公网**
- 部署：推 `main` → focus-infra 流水线（`type: compose`，`domain` 留空）

## 现有库

| 库 | 账号 | 使用者 |
|---|---|---|
| `caixin` | `caixin` | [caixin-web](../caixin-web) 财新周刊数据 |

## 新增一个应用的库

`init/10-apps.sh` 只在**数据卷首次初始化**时自动执行。之后加库要手工跑：

```bash
# 1) 在本仓库 init/10-apps.sh 末尾加一行：
#    create_app_db "myapp" "myapp" "$MYAPP_DB_PASSWORD"
# 2) 推 main 让脚本上传到服务器
# 3) 在服务器上手工执行
docker exec platform-postgres sh /docker-entrypoint-initdb.d/10-apps.sh
# 4) 把 MYAPP_DB_PASSWORD 写进 /srv/stack/focus-db/.env，并给应用写 DATABASE_URL
```

应用侧在 `deploy.yml` 里加 `data_network: true`，连接串：
`postgresql://<app>:<口令>@platform-postgres:5432/<app>`

## 运维

```bash
docker exec platform-postgres psql -U platform -d platform -c '\l'        # 列库
docker exec platform-postgres psql -U platform -d caixin -c '\dt'         # 列表
docker exec platform-postgres pg_dump -U caixin caixin | gzip > /root/caixin-$(date +%F).sql.gz
```

> ⚠️ 备份目前是手工的，没有定时任务（见 需求池 R-24）。
