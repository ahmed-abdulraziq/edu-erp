# بوابة الموظفين ولوحة التشغيل: تُبنى بـ Vite وتُخدم بـ nginx مع تمرير /api إلى الخدمتين. السياق جذر المستودع.
FROM node:22-alpine AS build
WORKDIR /src
COPY apps/web/package.json apps/web/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY apps/web/ ./
RUN npm run build

FROM nginx:1.29-alpine
COPY infra/nginx/api-proxy.conf infra/nginx/security-headers.conf /etc/nginx/edu/
COPY infra/nginx/web.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/dist /usr/share/nginx/html
