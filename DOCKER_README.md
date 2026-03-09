# Auth Service Docker 部署文件

本目录包含 Auth Service 的 Docker 部署配置文件。

## 快速开始

```bash
# 1. 配置环境变量
cp .env.docker.example .env.docker
# 编辑 .env.docker 填入正确的配置

# 2. 一键启动
./scripts/quickstart.sh
```

## 文件说明

- `Dockerfile` - 生产环境构建
- `Dockerfile.dev` - 开发环境构建
- `docker-compose.yml` - 开发环境编排
- `docker-compose.prod.yml` - 生产环境编排
- `.env.docker.example` - 环境变量示例
- `.dockerignore` - Docker 忽略文件

## 详细文档

- [部署指南](./docs/DEPLOY.md)

## 脚本说明

- `scripts/deploy.sh` - 主部署脚本
- `scripts/backup.sh` - 数据库备份
- `scripts/migrate.sh` - 数据库迁移
- `scripts/quickstart.sh` - 快速启动

---

_由中行虹影开发部维护_
