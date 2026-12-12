#!/bin/sh
# 首次初始化时执行（只在数据卷为空时跑一次）。
# 每个应用一个库 + 一个专用账号，互相隔离。
set -e

create_app_db() {
  db="$1"
  user="$2"
  password="$3"
  if [ -z "$password" ]; then
    echo "[init] 跳过 $db：没有提供密码"
    return
  fi
  echo "[init] 创建库 $db / 账号 $user"
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-SQL
    DO \$\$
    BEGIN
      IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '${user}') THEN
        CREATE ROLE ${user} LOGIN PASSWORD '${password}';
      END IF;
    END
    \$\$;
SQL
  if ! psql -tAc "SELECT 1 FROM pg_database WHERE datname='${db}'" --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" | grep -q 1; then
    createdb --username "$POSTGRES_USER" --owner "${user}" "${db}"
  fi
  psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "${db}" <<-SQL
    GRANT ALL ON SCHEMA public TO ${user};
    ALTER SCHEMA public OWNER TO ${user};
SQL
}

# 财新（caixin-web）
create_app_db "caixin" "caixin" "$CAIXIN_DB_PASSWORD"
