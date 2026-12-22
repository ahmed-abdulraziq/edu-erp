# بوابة الموظفين ولوحة التشغيل: تُبنى بـ Vite وتُخدم بـ nginx مع تمرير /api إلى الخدمتين. السياق جذر المستودع.
FROM node:22-alpine AS build
WORKDIR /src
COPY apps/web/package.json apps/web/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY apps/web/ ./
RUN npm run build

FROM nginx:1.29-alpine
# عناوين الخدمات داخل الشبكة؛ تُغيَّر بمتغيرات البيئة عند النشر (infra/k8s)
ENV NGINX_ENTRYPOINT_LOCAL_RESOLVERS=1 \
    CORE_API_ADDRESS=core-api:8080 \
    SIS_API_ADDRESS=sis-api:8080 \
    OTEL_COLLECTOR_ADDRESS=otel-collector:4318
COPY infra/nginx/api-upstreams.conf.template /etc/nginx/templates/
COPY infra/nginx/api-proxy.conf infra/nginx/security-headers.conf /etc/nginx/edu/
COPY infra/nginx/web.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/dist /usr/share/nginx/html
