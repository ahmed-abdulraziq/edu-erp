# بوابة الموظفين ولوحة التشغيل: تُبنى بـ Vite وتُخدم بـ nginx مع تمرير /api إلى الخدمتين. السياق جذر المستودع.
FROM node:22-alpine AS build
WORKDIR /src
COPY apps/web/package.json apps/web/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY apps/web/ ./
RUN npm run build

# صورة nginx الرسمية بلا root (تستمع على 8080)، لتعمل تحت معيار «restricted» في Kubernetes.
FROM nginxinc/nginx-unprivileged:1.29-alpine
# حزم النظام بآخر إصلاحاتها عند كل بناء: الصورة الرسمية قد تتأخر عن إصلاح حرج (فحص الصور يُفشل البناء عليه)
USER root
RUN apk upgrade --no-cache
USER 101
# عناوين الخدمات داخل الشبكة؛ تُغيَّر بمتغيرات البيئة عند النشر (infra/k8s). القوالب تُولَّد إلى conf.d عند الإقلاع،
# والمرشّح يقصر الاستبدال على هذه الأسماء فلا يمس متغيرات nginx مثل $uri.
ENV NGINX_ENTRYPOINT_LOCAL_RESOLVERS=1 \
    NGINX_ENVSUBST_FILTER="^(NGINX_LOCAL_RESOLVERS|TRUSTED_PROXY_CIDR|CORE_API_ADDRESS|SIS_API_ADDRESS|OTEL_COLLECTOR_ADDRESS)\$" \
    TRUSTED_PROXY_CIDR=127.0.0.1/32 \
    CORE_API_ADDRESS=core-api:8080 \
    SIS_API_ADDRESS=sis-api:8080 \
    OTEL_COLLECTOR_ADDRESS=otel-collector:4318
COPY infra/nginx/api-upstreams.conf.template /etc/nginx/templates/
COPY infra/nginx/web.conf /etc/nginx/templates/default.conf.template
COPY infra/nginx/api-proxy.conf infra/nginx/security-headers.conf /etc/nginx/edu/
COPY --from=build /src/dist /usr/share/nginx/html
