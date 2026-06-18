# Stage 1: Base
FROM node:20-alpine AS base

# Stage 2: Install tất cả dependencies (bao gồm devDependencies để build)
FROM base AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci

# Stage 3: Build ứng dụng (Biên dịch TypeScript sang JavaScript)
FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN npm run build

# Stage 4: Install production dependencies
FROM base AS prod-deps
WORKDIR /app
COPY package.json package-lock.json ./
# Chỉ cài đặt thư viện cần thiết cho production (bỏ qua devDependencies) để giảm dung lượng
RUN npm ci --omit=dev

# Stage 5: Runner - Image chạy thực tế
FROM base AS runner
WORKDIR /app
ENV NODE_ENV=production

# Chép package.json
COPY package.json ./
# Chép node_modules từ stage prod-deps (rất nhẹ)
COPY --from=prod-deps /app/node_modules ./node_modules
# Chép code đã biên dịch từ stage builder
COPY --from=builder /app/dist ./dist

# Nếu bạn có thư mục public để serve file tĩnh (ảnh, css) từ backend, mở comment dòng dưới:
# COPY --from=builder /app/public ./public

EXPOSE 8080
# Theo package.json của NestJS, file chạy chính là dist/main.js chứ không phải dist/server.js
CMD ["node", "dist/main.js"]
