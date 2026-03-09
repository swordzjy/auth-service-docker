#!/bin/bash
# 快速启动脚本 - 开发环境一键启动

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

# 颜色
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}================================${NC}"
echo -e "${GREEN}  旺祖 Auth Service 快速启动${NC}"
echo -e "${BLUE}================================${NC}"
echo ""

# 检查环境变量文件
if [ ! -f ".env.docker" ]; then
    echo "首次运行，创建环境变量文件..."
    cp .env.docker.example .env.docker
    echo "请编辑 .env.docker 文件，然后再次运行此脚本"
    exit 1
fi

# 启动开发环境
echo "启动开发环境..."
docker-compose up -d

echo ""
echo -e "${GREEN}✓ 服务启动成功！${NC}"
echo ""
echo "API 地址:     http://localhost:5000"
echo "API 文档:     http://localhost:5000/api/docs"
echo "测试页面:     http://localhost:5000/test-web-client.html"
echo "健康检查:     http://localhost:5000/health"
echo ""
echo "查看日志:     docker-compose logs -f"
echo "停止服务:     docker-compose down"
echo ""
echo -e "${BLUE}Happy Coding! 🚀${NC}"
