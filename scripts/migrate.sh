#!/bin/bash
# 数据库迁移脚本
# 用于在 Docker 环境中执行数据库迁移

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 检查容器
ENV=${1:-dev}
if [ "$ENV" = "prod" ]; then
    COMPOSE_FILE="docker-compose.prod.yml"
    CONTAINER_NAME="auth-api-prod"
else
    COMPOSE_FILE="docker-compose.yml"
    CONTAINER_NAME="auth-api-dev"
fi

cd "$PROJECT_DIR"

# 检查容器是否运行
if ! docker-compose -f "$COMPOSE_FILE" ps | grep -q "$CONTAINER_NAME"; then
    log_error "API 容器未运行，请先启动服务"
    log_info "运行: ./scripts/deploy.sh $ENV up"
    exit 1
fi

log_info "执行数据库迁移..."
docker-compose -f "$COMPOSE_FILE" exec app npm run migrate
log_success "迁移完成"
