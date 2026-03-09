#!/bin/bash
# 数据库备份脚本
# 支持定时备份和手动备份

set -e

# 配置
BACKUP_DIR="${BACKUP_DIR:-./backups}"
RETENTION_DAYS="${RETENTION_DAYS:-30}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
DATE=$(date +%Y%m%d)

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 日志函数
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 加载环境变量
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

if [ -f "$PROJECT_DIR/.env.docker" ]; then
    export $(grep -v '^#' "$PROJECT_DIR/.env.docker" | xargs)
fi

# 数据库配置
DB_USER="${POSTGRES_USER:-aifeisu}"
DB_NAME="${POSTGRES_DB:-aifeisu}"
DB_CONTAINER="${DB_CONTAINER:-auth-postgres-prod}"

# 创建备份目录
mkdir -p "$BACKUP_DIR"

# 备份函数
backup() {
    local backup_type=${1:-manual}
    local backup_file="$BACKUP_DIR/auth_${DB_NAME}_${backup_type}_${TIMESTAMP}.sql"
    
    log_info "开始备份数据库 $DB_NAME..."
    log_info "备份类型: $backup_type"
    
    # 检查容器是否运行
    if ! docker ps | grep -q "$DB_CONTAINER"; then
        log_error "数据库容器 $DB_CONTAINER 未运行"
        exit 1
    fi
    
    # 执行备份
    if docker exec "$DB_CONTAINER" pg_dump -U "$DB_USER" -d "$DB_NAME" > "$backup_file"; then
        # 压缩备份
        gzip "$backup_file"
        local compressed_file="${backup_file}.gz"
        
        # 显示备份信息
        local size=$(du -h "$compressed_file" | cut -f1)
        log_success "备份完成: $compressed_file"
        log_info "备份大小: $size"
        
        # 创建最新备份的软链接
        ln -sf "$(basename "$compressed_file")" "$BACKUP_DIR/latest.sql.gz"
        
        return 0
    else
        log_error "备份失败"
        rm -f "$backup_file"
        return 1
    fi
}

# 清理旧备份
cleanup() {
    log_info "清理 $RETENTION_DAYS 天前的备份..."
    
    local deleted=0
    while IFS= read -r file; do
        rm -f "$file"
        ((deleted++))
    done < <(find "$BACKUP_DIR" -name "auth_*.sql.gz" -type f -mtime +$RETENTION_DAYS)
    
    log_success "已清理 $deleted 个旧备份文件"
}

# 列出备份
list_backups() {
    log_info "备份列表:"
    echo ""
    printf "%-30s %-15s %-20s\n" "文件名" "大小" "时间"
    echo "------------------------------------------------------------------"
    
    for file in $(ls -t "$BACKUP_DIR"/auth_*.sql.gz 2>/dev/null | head -20); do
        local name=$(basename "$file")
        local size=$(du -h "$file" | cut -f1)
        local time=$(stat -c %y "$file" 2>/dev/null || stat -f %Sm "$file" 2>/dev/null)
        printf "%-30s %-15s %-20s\n" "$name" "$size" "${time:0:19}"
    done
}

# 恢复备份
restore() {
    local backup_file=$1
    
    if [ -z "$backup_file" ]; then
        log_error "请指定备份文件"
        echo "用法: $0 restore <备份文件>"
        exit 1
    fi
    
    if [ ! -f "$backup_file" ]; then
        # 尝试在备份目录中查找
        backup_file="$BACKUP_DIR/$backup_file"
        if [ ! -f "$backup_file" ]; then
            log_error "备份文件不存在: $backup_file"
            exit 1
        fi
    fi
    
    log_warning "这将覆盖当前数据库！"
    read -p "确定要恢复吗？输入 'yes' 确认: " confirm
    
    if [ "$confirm" != "yes" ]; then
        log_info "操作已取消"
        exit 0
    fi
    
    log_info "恢复数据库从: $backup_file"
    
    # 解压如果是gz文件
    if [[ "$backup_file" == *.gz ]]; then
        log_info "解压备份文件..."
        gunzip -c "$backup_file" | docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME"
    else
        docker exec -i "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" < "$backup_file"
    fi
    
    log_success "数据库恢复完成"
}

# 主函数
main() {
    case ${1:-backup} in
        backup|manual)
            backup "manual"
            cleanup
            ;;
        auto)
            backup "auto"
            cleanup
            ;;
        daily)
            backup "daily"
            cleanup
            ;;
        weekly)
            backup "weekly"
            cleanup
            ;;
        list|ls)
            list_backups
            ;;
        restore)
            restore "$2"
            ;;
        cleanup)
            cleanup
            ;;
        *)
            echo "用法: $0 [命令]"
            echo ""
            echo "命令:"
            echo "  backup/manual - 手动备份 (默认)"
            echo "  auto          - 自动备份"
            echo "  daily         - 每日备份"
            echo "  weekly        - 每周备份"
            echo "  list/ls       - 列出备份"
            echo "  restore       - 恢复备份"
            echo "  cleanup       - 清理旧备份"
            echo ""
            echo "示例:"
            echo "  $0 backup              # 执行手动备份"
            echo "  $0 list                # 列出所有备份"
            echo "  $0 restore latest.sql.gz # 恢复最新备份"
            exit 1
            ;;
    esac
}

main "$@"
