#!/bin/bash
# 一键部署脚本 - Auth Service
# 支持开发环境和生产环境部署

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 脚本目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# 默认配置
ENV=${1:-dev}
COMPOSE_FILE="docker-compose.yml"

# 显示帮助
show_help() {
    echo -e "${BLUE}Auth Service 部署脚本${NC}"
    echo ""
    echo "用法: $0 [环境] [命令]"
    echo ""
    echo "环境:"
    echo "  dev     - 开发环境 (默认)"
    echo "  prod    - 生产环境"
    echo ""
    echo "命令:"
    echo "  up      - 启动服务 (默认)"
    echo "  down    - 停止服务"
    echo "  restart - 重启服务"
    echo "  logs    - 查看日志"
    echo "  status  - 查看状态"
    echo "  migrate - 执行数据库迁移"
    echo "  backup  - 备份数据库"
    echo "  update  - 更新并重启服务"
    echo "  clean   - 清理所有数据和镜像"
    echo ""
    echo "示例:"
    echo "  $0 dev up          # 启动开发环境"
    echo "  $0 prod up         # 启动生产环境"
    echo "  $0 prod logs       # 查看生产环境日志"
    echo "  $0 prod backup     # 备份生产数据库"
}

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查 Docker
check_docker() {
    if ! command -v docker &> /dev/null; then
        log_error "Docker 未安装，请先安装 Docker"
        exit 1
    fi

    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose 未安装，请先安装 Docker Compose"
        exit 1
    fi

    # 检查 Docker 是否运行
    if ! docker info > /dev/null 2>&1; then
        log_error "Docker 服务未运行，请启动 Docker"
        exit 1
    fi
}

# 检查环境变量文件
check_env_file() {
    local env_file=".env.docker"
    
    if [ "$ENV" = "prod" ]; then
        env_file=".env.docker"
    fi

    if [ ! -f "$PROJECT_DIR/$env_file" ]; then
        log_warning "环境变量文件 $env_file 不存在"
        log_info "正在从示例文件创建..."
        
        if [ -f "$PROJECT_DIR/.env.docker.example" ]; then
            cp "$PROJECT_DIR/.env.docker.example" "$PROJECT_DIR/$env_file"
            log_warning "请编辑 $env_file 文件，填写正确的配置值"
            log_warning "特别注意：修改默认的数据库密码和 JWT 密钥！"
            exit 1
        else
            log_error "示例文件 .env.docker.example 不存在"
            exit 1
        fi
    fi
}

# 设置环境
setup_environment() {
    cd "$PROJECT_DIR"
    
    if [ "$ENV" = "prod" ]; then
        COMPOSE_FILE="docker-compose.prod.yml"
        export COMPOSE_PROJECT_NAME="auth-prod"
        log_info "使用生产环境配置"
    else
        COMPOSE_FILE="docker-compose.yml"
        export COMPOSE_PROJECT_NAME="auth-dev"
        log_info "使用开发环境配置"
    fi

    # 加载环境变量
    if [ -f ".env.docker" ]; then
        export $(grep -v '^#' .env.docker | xargs)
    fi
}

# 启动服务
start_services() {
    log_info "启动 $ENV 环境服务..."
    
    # 构建镜像
    log_info "构建 Docker 镜像..."
    docker-compose -f $COMPOSE_FILE build

    # 启动服务
    log_info "启动服务..."
    docker-compose -f $COMPOSE_FILE up -d

    # 等待服务就绪
    log_info "等待服务就绪..."
    sleep 5

    # 检查健康状态
    if docker-compose -f $COMPOSE_FILE ps | grep -q "healthy"; then
        log_success "服务启动成功！"
        show_status
    else
        log_warning "服务启动中，请稍后再检查状态"
        docker-compose -f $COMPOSE_FILE ps
    fi

    if [ "$ENV" = "dev" ]; then
        echo ""
        log_info "API 地址: http://localhost:5000"
        log_info "测试页面: http://localhost:5000/test-web-client.html"
    fi
}

# 停止服务
stop_services() {
    log_info "停止 $ENV 环境服务..."
    docker-compose -f $COMPOSE_FILE down
    log_success "服务已停止"
}

# 重启服务
restart_services() {
    log_info "重启 $ENV 环境服务..."
    docker-compose -f $COMPOSE_FILE restart
    log_success "服务已重启"
}

# 查看日志
show_logs() {
    local service=$1
    if [ -n "$service" ]; then
        docker-compose -f $COMPOSE_FILE logs -f "$service"
    else
        docker-compose -f $COMPOSE_FILE logs -f
    fi
}

# 查看状态
show_status() {
    echo ""
    echo -e "${BLUE}=== 服务状态 ===${NC}"
    docker-compose -f $COMPOSE_FILE ps
    echo ""
    
    # 检查 API 健康状态
    if curl -s http://localhost:5000/health > /dev/null 2>&1; then
        log_success "API 服务健康"
    else
        log_warning "API 服务可能未就绪"
    fi
}

# 执行数据库迁移
run_migration() {
    log_info "执行数据库迁移..."
    docker-compose -f $COMPOSE_FILE exec app npm run migrate
    log_success "迁移完成"
}

# 备份数据库
backup_database() {
    local backup_dir="$PROJECT_DIR/backups"
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local backup_file="$backup_dir/auth_db_$timestamp.sql"

    mkdir -p "$backup_dir"

    log_info "备份数据库..."
    
    # 获取数据库容器名称
    local db_container=$(docker-compose -f $COMPOSE_FILE ps -q postgres)
    
    if [ -z "$db_container" ]; then
        log_error "数据库容器未运行"
        exit 1
    fi

    docker exec "$db_container" pg_dump -U "${POSTGRES_USER:-aifeisu}" -d "${POSTGRES_DB:-aifeisu}" > "$backup_file"
    
    log_success "数据库已备份到: $backup_file"
}

# 更新服务
update_services() {
    log_info "更新 $ENV 环境服务..."
    
    # 拉取最新代码
    if [ -d "$PROJECT_DIR/.git" ]; then
        log_info "拉取最新代码..."
        git -C "$PROJECT_DIR" pull
    fi

    # 重新构建并启动
    docker-compose -f $COMPOSE_FILE down
    docker-compose -f $COMPOSE_FILE build --no-cache
    docker-compose -f $COMPOSE_FILE up -d

    log_success "服务已更新并重启"
}

# 清理环境
clean_environment() {
    log_warning "这将删除所有数据、容器和镜像！"
    read -p "确定要继续吗？输入 'yes' 确认: " confirm
    
    if [ "$confirm" = "yes" ]; then
        log_info "清理环境..."
        docker-compose -f $COMPOSE_FILE down -v --rmi all
        log_success "环境已清理"
    else
        log_info "操作已取消"
    fi
}

# 主函数
main() {
    # 检查 Docker
    check_docker

    # 解析参数
    case ${1:-dev} in
        dev|prod)
            ENV=$1
            shift
            ;;
        -h|--help|help)
            show_help
            exit 0
            ;;
        *)
            log_error "未知环境: $1"
            show_help
            exit 1
            ;;
    esac

    # 设置环境
    setup_environment

    # 解析命令
    CMD=${1:-up}
    shift || true

    case $CMD in
        up|start)
            check_env_file
            start_services
            ;;
        down|stop)
            stop_services
            ;;
        restart)
            restart_services
            ;;
        logs)
            show_logs "$@"
            ;;
        status|ps)
            show_status
            ;;
        migrate)
            run_migration
            ;;
        backup)
            backup_database
            ;;
        update|upgrade)
            update_services
            ;;
        clean)
            clean_environment
            ;;
        *)
            log_error "未知命令: $CMD"
            show_help
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"
