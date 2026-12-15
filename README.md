<p align="center">
  <img src="https://raw.githubusercontent.com/zhaomaota97/focus-infra/main/docs/assets/banner-focus-db.png" alt="focus-db" width="100%" />
</p>

# focus-db · 共享 PostgreSQL 数据层

<p align="center">
  <b>一个 PostgreSQL 实例，每个应用一个库一个账号</b><br/>
  <sub>PostgreSQL 16 · Docker Compose · Shell init 脚本 · 内网 only</sub>
</p>

<p align="center">
  <a href="https://github.com/zhaomaota97/focus-db/actions/workflows/deploy.yml"><img alt="ci" src="https://github.com/zhaomaota97/focus-db/actions/workflows/deploy.yml/badge.svg?branch=main" /></a>
  <a href="https://github.com/zhaomaota97/focus-db/commits/main"><img alt="last commit" src="https://img.shields.io/github/last-commit/zhaomaota97/focus-db?color=3da639" /></a>
  <img alt="stack" src="https://img.shields.io/badge/stack-PostgreSQL-1f3a5f" />
  <img alt="license" src="https://img.shields.io/badge/license-MIT-3da639" />
  <img alt="deploy" src="https://img.shields.io/badge/deploy-compose-2496ed" />
  <a href="https://github.com/zhaomaota97/focus-infra/blob/main/docs/ECOSYSTEM.md"><img alt="ecosystem" src="https://img.shields.io/badge/eco-Focus%20Suite-6f42c1" /></a>
  <a href="https://github.com/zhaomaota97/focus-db/stargazers"><img alt="stars" src="https://img.shields.io/github/stars/zhaomaota97/focus-db?style=social" /></a>
</p>

> **本仓库是 [Focus 生态](https://github.com/zhaomaota97/focus-infra/blob/main/docs/ECOSYSTEM.md) 的一部分**：
> 统一账号（focus-auth）· 统一部署（focus-infra）· 统一分发（OSS + CDN）· 统一 AI 能力（focus-llm）。
>
> 📚 生态总览 → [ECOSYSTEM.md](https://github.com/zhaomaota97/focus-infra/blob/main/docs/ECOSYSTEM.md)

> **文档约定**：文中域名、容器 IP、口令均为占位符（`<db-password>`、`platform-postgres` 是容器名）。
> 真实口令只存在于服务器 `/srv/stack/focus-db/.env`（600），不进仓库。

---

## ✨ 特性

- **一实例多库**：一个 `platform-postgres` 容器承载多个应用的库，成本与运维面收敛到一份。
- **一库一账号**：每个应用独立 `ROLE` + 独立库，`OWNER` 就是应用账号，**应用之间不跨库直连**。
- **不暴露公网**：只挂 `data`（external）网络，不建任何 Traefik 路由，端口不出宿主机。
- **声明式建库**：`init/10-apps.sh` 用 `create_app_db <db> <user> <password>` 一行一个应用，幂等（`IF NOT EXISTS`）。
- **最小内存占用**：容器 `mem_limit: 512m`，`shared_buffers` 用默认值，适配 3.5 GB 的小机器。
- **健康检查内置**：`pg_isready` 探活，compose 依赖它的 `service_healthy` 再启动业务。
- **可复制的扩容路径**：新增应用库 = 改 init 脚本 + 传密码变量 + 手工执行一次脚本，三步。
- **备份可校验**：`pg_dump -Fc` 自定义格式 + `pg_restore --list` 校验 + sha256，恢复有据可依。

## 🧭 生态位

整套系统长这样（本仓库用 **粗体** 标出）：

```mermaid
flowchart LR
    T["Traefik<br/>focus-infra"] --> A["focus-auth<br/>Logto"]
    T --> U["focus-updates<br/>OTA"]
    T --> L["<b>focus-llm</b><br/>LLM 网关"]
    T --> W["caixin-web<br/>recall-api<br/>voucherledger"]
    A --> AP[("logto-postgres<br/>独立实例")]
    L --> S[("<b>focus-db</b><br/>llm 库 · 记账")]
    W --> S2[("<b>focus-db</b><br/>caixin 等业务库")]
    W -. 验签 JWT .-> A
```

| 仓库 | 职责 | 与本仓库的关系 |
|---|---|---|
| [focus-auth](https://github.com/zhaomaota97/focus-auth) | 统一账号（Logto + 短信桥） | 无直接依赖：Logto 自带 `logto-postgres`；如需收敛实例可把它迁到本仓库的 `logto` 库 |
| [focus-db](https://github.com/zhaomaota97/focus-db) | 共享 PostgreSQL | **本仓库**：提供实例、库模板与备份 |
| [focus-infra](https://github.com/zhaomaota97/focus-infra) | Traefik 边缘 + 可复用部署流水线 | 本仓库由它的 `deploy-app.yml`（`type: compose`，`domain` 留空）部署；`data` 网络由它创建 |
| [focus-updates](https://github.com/zhaomaota97/focus-updates) | 自建 OTA 更新服务 | 无直接依赖：manifest 与资源都在文件系统 / CDN，不落库 |
| [focus-llm](https://github.com/zhaomaota97/focus-llm) | 统一 LLM 网关 + 积分计费 | **本仓库为其提供 `llm` 库**：`llm.account / ledger / usage / api_key / price` 五张表 |
| [caixin-app](https://github.com/zhaomaota97/caixin-app) | 看财新 App 阅读器 | 不直连数据库：只经业务 API 读写 |
| [caixin-web](https://github.com/zhaomaota97/caixin-web) | 看财新 Web 阅读器 + API | **本仓库为其提供 `caixin` 库**（init 脚本默认创建） |
| [recall-api](https://github.com/zhaomaota97/recall-api) | Recall 后端 | 按同一模板开独立库（当前 init 脚本未包含） |
| [recall-web](https://github.com/zhaomaota97/recall-web) | Recall 网页端 | 无直接依赖：只调 recall-api |
| [recall-app](https://github.com/zhaomaota97/recall-app) | Recall App | 无直接依赖：只调 recall-api |
| [voucherledger](https://github.com/zhaomaota97/voucherledger) | 账账包（代账工作台） | 按同一模板开独立库（当前 init 脚本未包含） |
| [focus-website](https://github.com/zhaomaota97/focus-website) | 官网 / 导航 / 下载页 | 无直接依赖：纯静态站 |

> 完整架构图、四条主线（账号 / 部署 / 分发 / AI）见 [ECOSYSTEM.md](https://github.com/zhaomaota97/focus-infra/blob/main/docs/ECOSYSTEM.md)。

## 🏗 架构

```mermaid
flowchart TB
    subgraph Edge["Traefik / 公网"]
        USER["用户与业务流量"]
    end

    subgraph Net["docker network: data (external)"]
        subgraph PG["platform-postgres（postgres:16-alpine，mem 512m）"]
            SYS["平台库 platform<br/>超级用户 platform"]
            DB1[("caixin<br/>owner: caixin")]
            DB2[("llm<br/>owner: llm")]
            DB3[("新应用库<br/>owner: 同名账号")]
        end
        APP1["caixin-web 容器"]
        APP2["focus-llm 容器"]
        APP3["future 业务容器"]
    end

    USER --> APP1
    USER --> APP2
    APP1 -- "DATABASE_URL" --> DB1
    APP2 -- "DATABASE_URL" --> DB2
    APP3 -- "DATABASE_URL" --> DB3
    SYS -. "仅用于建库/运维" .-> DB1
    subgraph Vol["持久化"]
        V[("volume pg-data<br/>/var/lib/postgresql/data")]
    end
    PG --- V
```

要点：

| 约束 | 原因 |
|---|---|
| 只挂 `data` 网络 | 数据库永远不经过 Traefik，公网无法触达 |
| 应用容器必须声明 `data_network: true` | 否则解析不到 `platform-postgres` 这个容器名 |
| 应用账号 = 库 owner | 应用需要自己跑 migration / 建表，不依赖 DBA 手工授权 |
| 平台账号 `platform` 日常不用 | 只用于建库、备份、排障；业务连接串里不应出现它 |

## 🧱 技术栈

| 层 | 选型 | 说明 |
|---|---|---|
| 数据库 | `postgres:16-alpine` | 镜像小、启动快，够用 |
| 容器编排 | Docker Compose | 单容器 + 一个卷 + 一个网络 |
| 初始化 | `docker-entrypoint-initdb.d` 中的 `10-apps.sh` | 只在数据卷为空时执行 |
| 部署 | GitHub Actions → `deploy-app.yml@v2` | `type: compose`、`domain: ''`（内网服务） |

## 📁 目录结构

```text
focus-db/
├─ docker-compose.yml          # platform-postgres：单容器 + pg-data 卷 + data 网络
├─ init/
│  └─ 10-apps.sh               # 建库/建账号模板，首次初始化时执行
└─ .github/workflows/deploy.yml # 调用 focus-infra 流水线（domain 留空）
```

## 🚀 快速开始

### 1. 准备网络与环境变量

```bash
git clone https://github.com/zhaomaota97/focus-db.git && cd focus-db

# compose 依赖外部 data 网络（生产环境由 focus-infra 创建）
docker network create data 2>/dev/null || true

cat > .env <<'EOF'
POSTGRES_SUPERUSER_PASSWORD=<平台超级用户强口令>
CAIXIN_DB_PASSWORD=<caixin 应用账号口令>
EOF
chmod 600 .env
```

### 2. 启动

```bash
docker compose up -d
docker compose ps                       # 等 health 变成 healthy
docker compose logs -f platform-postgres
```

首次启动会依次执行：初始化 `PGDATA` → 建 `platform` 库与用户 → 跑 `init/10-apps.sh` → 建 `caixin` 库与账号。

### 3. 验证库与账号

```bash
# 列库（应看到 platform / caixin / template*）
docker exec platform-postgres psql -U platform -d platform -c '\l'

# 用应用账号连自己的库
docker exec -e PGPASSWORD="$CAIXIN_DB_PASSWORD" platform-postgres \
  psql -U caixin -d caixin -c 'select current_user, current_database(), version();'
```

### 4. 让应用连上来

业务仓库的 `deploy.yml` 加 `data_network: true`，连接串写：

```ini
DATABASE_URL=postgresql://<app>:<app-password>@platform-postgres:5432/<app>
```

> 主机名是**容器名** `platform-postgres`，不是 `localhost`，也不是宿主机 IP。
> 应用不在 `data` 网络上时会报 `could not translate host name`。

## 🗃 一实例多库多账号

设计口径：**共享实例、隔离库、隔离账号**。应用之间不能跨库查询（PostgreSQL 本身也不支持跨库 JOIN，
需要时用 `postgres_fdw` 或走 API）。

| 库 | 账号（owner） | 使用者 | 状态 |
|---|---|---|---|
| `platform` | `platform`（超级用户） | 运维 / 建库 / 备份 | 镜像初始化时创建 |
| `caixin` | `caixin` | caixin-web 的 API 数据 | init 脚本已创建 |
| `llm` | `llm` | focus-llm 的 `llm` schema（账本 + 价目） | 按下面步骤手工创建 |
| `<新应用>` | 同名 | 任何新业务服务 | 按模板创建 |

每个库的 `public` schema 会被 `ALTER SCHEMA public OWNER TO <user>`，因此：

- 应用账号可以自由建表 / 建索引 / 跑 migration；
- 应用账号**不能**访问别的库（没有 `CONNECT` 权限，也没有 `CREATEDB`）；
- 备份恢复时库 owner 保持不变，直接 `pg_restore -d <db>` 即可。

## 🧩 init 脚本

`init/10-apps.sh` 的核心就是一个函数（幂等）：

```bash
create_app_db() {
  db="$1"; user="$2"; password="$3"
  if [ -z "$password" ]; then
    echo "[init] 跳过 $db：没有提供密码"
    return
  fi
  # 1) 建角色（存在则跳过）
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-SQL
    DO \$\$
    BEGIN
      IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '${user}') THEN
        CREATE ROLE ${user} LOGIN PASSWORD '${password}';
      END IF;
    END
    \$\$;
SQL
  # 2) 建库（存在则跳过），owner 是应用账号
  if ! psql -tAc "SELECT 1 FROM pg_database WHERE datname='${db}'" \
       --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" | grep -q 1; then
    createdb --username "$POSTGRES_USER" --owner "${user}" "${db}"
  fi
  # 3) public schema 交给应用账号
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "${db}" <<-SQL
    GRANT ALL ON SCHEMA public TO ${user};
    ALTER SCHEMA public OWNER TO ${user};
SQL
}

# 现有应用
create_app_db "caixin" "caixin" "$CAIXIN_DB_PASSWORD"
```

三个必须知道的执行语义：

1. **只在数据卷首次初始化时跑**（`PGDATA` 为空）。已有数据的卷重启不会重跑，删库也不会。
2. **密码为空就跳过**（`[init] 跳过 ...`），所以变量没传进去不会半途建出半成品。
3. **顺序由文件名决定**（`10-` 前缀），要加业务表结构就放 `20-schema-<app>.sql`。

## ➕ 新增一个应用的库

以给 focus-llm 建 `llm` 库为例（四条改动 + 一次执行）：

```bash
# 1) 本仓库 init/10-apps.sh 末尾加一行
echo 'create_app_db "llm" "llm" "$LLM_DB_PASSWORD"' >> init/10-apps.sh

# 2) docker-compose.yml 的 environment 里把密码传进容器
#    LLM_DB_PASSWORD: ${LLM_DB_PASSWORD}

# 3) 服务器 /srv/stack/focus-db/.env 增加
#    LLM_DB_PASSWORD=<强口令>

# 4) 推 main 让流水线上传最新脚本，然后在服务器上手工执行一次
docker exec platform-postgres sh /docker-entrypoint-initdb.d/10-apps.sh
```

该函数是幂等的，重复执行只会打印 `[init] 创建库 ...` 并跳过已存在的角色/库。
执行完把 `postgresql://llm:<口令>@platform-postgres:5432/llm` 写进 focus-llm 的 `.env`。

> 只想手工建一次、不留脚本也可以：
> ```sql
> CREATE ROLE myapp LOGIN PASSWORD '<强口令>';
> CREATE DATABASE myapp OWNER myapp;
> \c myapp
> GRANT ALL ON SCHEMA public TO myapp;
> ALTER SCHEMA public OWNER TO myapp;
> ```
> 但这样就失去了「新机器一条命令重建全部环境」的能力，不推荐。

## ⚙️ 环境变量

服务器 `/srv/stack/focus-db/.env`：

| 变量 | 必填 | 说明 |
|---|---|---|
| `POSTGRES_SUPERUSER_PASSWORD` | ✅ | `platform` 超级用户口令（compose 里 `POSTGRES_PASSWORD`） |
| `CAIXIN_DB_PASSWORD` | ✅ | `caixin` 应用账号口令，传给 init 脚本 |
| `LLM_DB_PASSWORD` | ⬜ | 若按上文新增 `llm` 库时需要 |
| `TZ` | 内置 | 镜像内固定 `Asia/Shanghai` |

## 🔐 连接与权限

| 场景 | 命令 / 连接串 |
|---|---|
| 应用连库 | `postgresql://<app>:<pwd>@platform-postgres:5432/<app>` |
| 容器内运维 | `docker exec -it platform-postgres psql -U platform -d platform` |
| 以应用身份连 | `docker exec -e PGPASSWORD=... platform-postgres psql -U caixin -d caixin` |
| 查看当前连接 | `select usename, datname, state from pg_stat_activity;` |
| 查看库大小 | `select datname, pg_size_pretty(pg_database_size(datname)) from pg_database;` |

权限边界（默认 `postgres` 镜像的设置）：

- 只有 `platform` 是超级用户，业务账号是普通 `LOGIN`；
- 业务账号没有 `CREATEDB` / `CREATEROLE`，不能建库或提权；
- 库级隔离由「不在同一个库」保证，跨库访问会直接报 `cross-database references are not implemented`。

## 💾 备份与恢复

**格式统一用 `-Fc`（custom）**：比纯 SQL 小、支持并行恢复、支持只恢复某张表。

```bash
# 备份单个库（在服务器上，用应用账号或 platform 均可）
docker exec platform-postgres pg_dump -U platform -Fc -d caixin \
  > /root/backup/caixin-$(date +%F).dump

# 校验：能列出内容 = 文件没截断、格式正确
docker exec -i platform-postgres pg_restore --list - < /root/backup/caixin-$(date +%F).dump | head

# 记录指纹，防止备份文件被静默损坏
sha256sum /root/backup/caixin-$(date +%F).dump > /root/backup/caixin-$(date +%F).dump.sha256

# 全实例备份（含所有库与角色）
docker exec platform-postgres pg_dumpall -U platform | gzip > /root/backup/all-$(date +%F).sql.gz
```

恢复：

```bash
# 1) 先建同名库与 owner（或用 pg_restore --create）
docker exec platform-postgres createdb -U platform -O caixin caixin_restore

# 2) 并行恢复（-j 与库数量/CPU 有关，小机器 2 就够）
docker exec -i platform-postgres pg_restore -U platform -d caixin_restore \
  --no-owner --no-privileges -j 2 < /root/backup/caixin-2026-12-15.dump

# 3) 验证行数 / 关键表
docker exec platform-postgres psql -U platform -d caixin_restore -c '\dt'
```

推荐策略（当前**手工执行**，未接定时任务）：

| 维度 | 建议 |
|---|---|
| 频率 | 每日一次全实例 `pg_dumpall` + 每库 `-Fc` |
| 保留 | 近 7 天日备 + 近 4 周周备 + 近 12 月月备 |
| 位置 | 服务器本地目录 + 异机（OSS 或另一台机器），**不要只留一份** |
| 校验 | 每次备份后 `pg_restore --list` + `sha256sum`，并每周做一次真实恢复演练 |
| 停机窗口 | `pg_dump` 是逻辑备份，业务可不停机；但大库会持续占用 IO，建议低峰执行 |

> ⚠️ 现状：备份没有定时任务，靠人工执行。恢复演练也没固化，属已知缺口。

## 🚢 部署

```yaml
jobs:
  deploy:
    uses: zhaomaota97/focus-infra/.github/workflows/deploy-app.yml@v2
    with:
      app: focus-db
      type: compose
      compose_file: docker-compose.yml
      extra_files: init/10-apps.sh   # 必须一起上传，否则服务器侧没有脚本
      domain: ''                     # 留空 = 内网服务：不建路由、跳过 HTTP 健康检查
    secrets: inherit
```

| 注意点 | 说明 |
|---|---|
| `domain` 必须留空 | 否则流水线会尝试给数据库建 HTTP 路由 |
| `extra_files` 必须包含 init 脚本 | compose 里的 `./init` 挂载依赖它存在 |
| `data` 网络必须已存在 | 由 focus-infra 在服务器上创建为 external 网络 |
| 数据卷 `pg-data` | `docker compose down` 不删数据；**`down -v` 会删** |
| 改 `.env` 后 | 重跑 workflow 让容器重建生效 |

## 🧯 排障 FAQ

<details>
<summary><b>应用报 <code>could not translate host name "platform-postgres"</code></b></summary>

应用容器没接 `data` 网络。两个检查：

1. 该仓库 `deploy.yml` 里是否有 `data_network: true`；
2. 服务器上 `docker inspect <app 容器> -f '{{json .NetworkSettings.Networks}}'` 是否包含 `data`。

容器名是唯一的，但**只有同网络才能解析**；换成宿主机 IP 是不推荐的（会绕过隔离）。
</details>

<details>
<summary><b>新加的库重启后又不见了 / init 脚本没执行</b></summary>

`docker-entrypoint-initdb.d` 只在 **PGDATA 为空**时执行。数据卷已存在时不会重跑。
手工补执行：`docker exec platform-postgres sh /docker-entrypoint-initdb.d/10-apps.sh`（幂等）。
</details>

<details>
<summary><b>应用账号建表报 <code>permission denied for schema public</code></b></summary>

PostgreSQL 15+ 收紧了 `public` schema 的默认权限。init 脚本里已经做了
`GRANT ALL ON SCHEMA public` + `ALTER SCHEMA public OWNER`；若是老库或手工建的库，
按这两句补一次即可。
</details>

<details>
<summary><b>容器频繁 OOM 重启</b></summary>

`mem_limit: 512m` 对 PostgreSQL 16 偏紧。先看真实占用：
`docker stats --no-stream platform-postgres`，再查 `show shared_buffers;`。
调大内存前先评估整机（3.5 GB，还跑着 Logto / LLM / 业务服务）。
</details>

## 🚧 边界与路线图

- 没有定时备份，没有 PITR（未开 WAL 归档），最坏情况会丢一天数据。
- 没有连接池（PgBouncer）；每个应用自管连接，量大时要加。
- 备份文件没有自动上传到对象存储，异机保存靠人工。
- 未做「每应用独立数据库实例」的物理隔离——共享实例的隔离是逻辑级的。

## 📄 许可

本仓库代码与脚本遵循 MIT；PostgreSQL 采用 [PostgreSQL License](https://www.postgresql.org/about/licence/)。
仓库内不含任何真实口令与服务器地址；示例连接串中的主机名是容器名。

---

## 🔗 生态导航

<table>
  <tr>
    <td align="center" width="25%"><b>账号</b><br/><a href="https://github.com/zhaomaota97/focus-auth">focus-auth</a></td>
    <td align="center" width="25%"><b>数据</b><br/><a href="https://github.com/zhaomaota97/focus-db">focus-db</a></td>
    <td align="center" width="25%"><b>部署</b><br/><a href="https://github.com/zhaomaota97/focus-infra">focus-infra</a></td>
    <td align="center" width="25%"><b>OTA</b><br/><a href="https://github.com/zhaomaota97/focus-updates">focus-updates</a></td>
  </tr>
  <tr>
    <td align="center"><b>AI 网关</b><br/><a href="https://github.com/zhaomaota97/focus-llm">focus-llm</a></td>
    <td align="center"><b>阅读器 App</b><br/><a href="https://github.com/zhaomaota97/caixin-app">caixin-app</a></td>
    <td align="center"><b>阅读器 Web</b><br/><a href="https://github.com/zhaomaota97/caixin-web">caixin-web</a></td>
    <td align="center"><b>官网</b><br/><a href="https://github.com/zhaomaota97/focus-website">focus-website</a></td>
  </tr>
  <tr>
    <td align="center"><b>Recall API</b><br/><a href="https://github.com/zhaomaota97/recall-api">recall-api</a></td>
    <td align="center"><b>Recall Web</b><br/><a href="https://github.com/zhaomaota97/recall-web">recall-web</a></td>
    <td align="center"><b>Recall App</b><br/><a href="https://github.com/zhaomaota97/recall-app">recall-app</a></td>
    <td align="center"><b>账账包</b><br/><a href="https://github.com/zhaomaota97/voucherledger">voucherledger</a></td>
  </tr>
</table>

<p align="center"><sub>Focus Suite · 自托管 · 统一账号 · 统一部署</sub></p>
