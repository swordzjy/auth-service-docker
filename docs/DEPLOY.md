# 部署文档

_旺祖 Auth Service Docker 部署指南_

---

## 快速开始

### 1. 克隆代码

```bash
git clone https://github.com/swordzjy11-dot11/user-auth.git
cd user-auth
```

### 2. 配置环境变量

```bash
# 复制示例配置文件
cp .env.docker.example .env.docker

# 编辑配置文件
nano .env.docker
```

**必须修改的配置项**:
- `POSTGRES_PASSWORD` - 数据库密码（生产环境务必修改）
- `JWT_SECRET` - JWT密钥（生产环境务必修改为长随机字符串）
- `GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` - Google OAuth（如需）
- `WECHAT_APP_ID` / `WECHAT_APP_SECRET` - 微信OAuth（如需）

### 3. 一键启动

```bash
# 开发环境
./scripts/quickstart.sh

# 或生产环境
./scripts/deploy.sh prod up
```

---

## 部署脚本详解

### 开发环境

```bash
# 启动开发环境
./scripts/deploy.sh dev up

# 查看日志
./scripts/deploy.sh dev logs

# 停止服务
./scripts/deploy.sh dev down

# 重启服务
./scripts/deploy.sh dev restart
```

### 生产环境

```bash
# 启动生产环境
./scripts/deploy.sh prod up

# 查看状态
./scripts/deploy.sh prod status

# 查看日志
./scripts/deploy.sh prod logs

# 查看应用日志（仅app服务）
./scripts/deploy.sh prod logs app

# 数据库备份
./scripts/deploy.sh prod backup

# 数据库迁移
./scripts/deploy.sh prod migrate

# 更新服务（拉取最新代码并重启）
./scripts/deploy.sh prod update

# 停止服务
./scripts/deploy.sh prod down
```

---

## 文件说明

| 文件 | 说明 |
|------|------|
| `Dockerfile` | 生产环境多阶段构建 |
| `Dockerfile.dev` | 开发环境配置 |
| `docker-compose.yml` | 开发环境编排 |
| `docker-compose.prod.yml` | 生产环境编排 |
| `.env.docker` | 环境变量配置 |
| `scripts/deploy.sh` | 主部署脚本 |
| `scripts/backup.sh` | 数据库备份脚本 |
| `scripts/migrate.sh` | 数据库迁移脚本 |
| `scripts/quickstart.sh` | 快速启动脚本 |

---

## 环境变量配置

### 数据库配置

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| `POSTGRES_USER` | 数据库用户名 | aifeisu |
| `POSTGRES_PASSWORD` | 数据库密码 | **必须修改** |
| `POSTGRES_DB` | 数据库名称 | aifeisu |

### JWT 配置

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| `JWT_SECRET` | JWT签名密钥 | **必须修改** |
| `JWT_EXPIRE` | Token有效期 | 7d |

### OAuth 配置

| 变量名 | 说明 |
|--------|------|
| `GOOGLE_CLIENT_ID` | Google OAuth Client ID |
| `GOOGLE_CLIENT_SECRET` | Google OAuth Client Secret |
| `WECHAT_APP_ID` | 微信开放平台 App ID |
| `WECHAT_APP_SECRET` | 微信开放平台 App Secret |

---

## 备份与恢复

### 手动备份

```bash
./scripts/backup.sh
```

备份文件保存在 `./backups/` 目录。

### 定时备份（Crontab）

```bash
# 编辑 crontab
crontab -e

# 每天凌晨2点自动备份
0 2 * * * /path/to/user-auth/scripts/backup.sh daily

# 每周日凌晨3点备份
0 3 * * 0 /path/to/user-auth/scripts/backup.sh weekly
```

### 恢复备份

```bash
# 列出所有备份
./scripts/backup.sh list

# 恢复指定备份
./scripts/backup.sh restore auth_aifeisu_manual_20260101_120000.sql.gz

# 恢复最新备份
./scripts/backup.sh restore latest.sql.gz
```

---

## 生产环境部署检查清单

### 部署前

- [ ] 修改默认数据库密码
- [ ] 设置强 JWT_SECRET（至少32位随机字符）
- [ ] 配置正确的 OAuth 凭证
- [ ] 检查服务器防火墙设置
- [ ] 确保服务器有足够的磁盘空间

### 部署时

- [ ] 使用 `./scripts/deploy.sh prod up` 启动
- [ ] 检查服务健康状态
- [ ] 验证 API 接口可访问
- [ ] 测试登录功能

### 部署后

- [ ] 配置反向代理（Nginx/Traefik）
- [ ] 配置 SSL 证书
- [ ] 设置监控告警
- [ ] 配置日志收集
- [ ] 设置自动备份

---

## 常见问题

### Q: 端口被占用怎么办？

修改 `docker-compose.yml` 或 `docker-compose.prod.yml` 中的端口映射：

```yaml
ports:
  - "5001:5000"  # 将主机5001映射到容器5000
```

### Q: 如何查看数据库？

```bash
# 进入数据库容器
docker exec -it auth-postgres-prod psql -U aifeisu -d aifeisu

# 或从主机连接（如果暴露了5432端口）
psql -h localhost -p 5432 -U aifeisu -d aifeisu
```

### Q: 如何更新服务？

```bash
# 拉取最新代码并重启
./scripts/deploy.sh prod update
```

### Q: 数据存储在哪里？

数据存储在 Docker Volume 中：
- 开发环境: `auth-dev_postgres_dev_data`
- 生产环境: `auth-prod_postgres_prod_data`

### Q: 如何完全重置环境？

```bash
# ⚠️ 这将删除所有数据！
./scripts/deploy.sh prod clean
```

---

## 安全建议

1. **修改默认密码** - 生产环境务必修改所有默认密码
2. **使用 HTTPS** - 生产环境必须配置 SSL
3. **限制访问** - 使用防火墙限制数据库端口访问
4. **定期备份** - 设置自动备份策略
5. **监控日志** - 配置日志收集和分析
6. **更新镜像** - 定期更新基础镜像获取安全补丁

---

## 技术支持

如有问题，请查看：
- 项目 README.md
- GitHub Issues
- 日志文件: `docker-compose logs`

---

_文档版本: v1.0_  
_更新日期: 2026-03-09_
