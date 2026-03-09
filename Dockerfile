# 生产环境 Dockerfile
# 多阶段构建，优化镜像大小

# 阶段1: 构建依赖
FROM node:18-alpine AS builder

WORKDIR /app

# 复制依赖文件
COPY package*.json ./

# 安装所有依赖（包括 devDependencies）
RUN npm ci

# 复制源代码
COPY . .

# 阶段2: 生产环境
FROM node:18-alpine AS production

# 安装安全更新和必要工具
RUN apk add --no-cache dumb-init curl \
    && apk upgrade --no-cache

# 创建非root用户
RUN addgroup -g 1001 -S nodejs \
    && adduser -S nodejs -u 1001

WORKDIR /app

# 复制依赖文件
COPY package*.json ./

# 只安装生产依赖
RUN npm ci --only=production && npm cache clean --force

# 从构建阶段复制应用代码
COPY --from=builder /app/app.js ./
COPY --from=builder /app/db.js ./
COPY --from=builder /app/config ./config/
COPY --from=builder /app/middleware ./middleware/
COPY --from=builder /app/models ./models/
COPY --from=builder /app/routes ./routes/
COPY --from=builder /app/utils ./utils/
COPY --from=builder /app/database_schema.sql ./

# 创建日志目录
RUN mkdir -p /app/logs && chown -R nodejs:nodejs /app

# 切换到非root用户
USER nodejs

# 暴露端口
EXPOSE 5000

# 健康检查
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:5000/health || exit 1

# 使用 dumb-init 处理信号
ENTRYPOINT ["dumb-init", "--"]

# 启动命令
CMD ["node", "app.js"]
