#!/usr/bin/env bash
set -euo pipefail

# 备份目标目录：优先 Windows 物理 E 盘，其次本地 backups 目录
BACKUP_DIR="/mnt/e/backups/litellm"
if [ ! -d "/mnt/e" ]; then
  BACKUP_DIR="/mnt/c/Users/myu/ai-platform/backups"
fi

mkdir -p "${BACKUP_DIR}"

DATE_STR=$(date +%Y%m%d_%H%M%S)
TARGET_FILE="${BACKUP_DIR}/litellm_postgres_${DATE_STR}.sql"

# 执行 pg_dump 导出数据库
if docker ps --format '{{.Names}}' | grep -q '^litellm-postgres$'; then
  docker exec litellm-postgres pg_dump -U litellm litellm > "${TARGET_FILE}"
  echo "[$(date)] LiteLLM Postgres backup success: ${TARGET_FILE}"
else
  echo "[$(date)] litellm-postgres container not running" >&2
  exit 1
fi

# 自动清理 30 天前的旧备份文件
find "${BACKUP_DIR}" -name "litellm_postgres_*.sql" -type f -mtime +30 -delete 2>/dev/null || true
