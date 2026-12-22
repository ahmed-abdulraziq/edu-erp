# تطبيق ولي الأمر في المتصفح: يُبنى بإصدار Flutter المثبّت (بتحقق SHA-256) ويُخدم بـ nginx مع تمرير /api. السياق جذر المستودع.
FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.50.4
ARG FLUTTER_SHA256=42e2c5ae1fb14b1653570b17d5f7b30d11cc3fb412d03e695ef8150bb8abf468
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" -o /tmp/flutter.tar.xz \
 && echo "${FLUTTER_SHA256}  /tmp/flutter.tar.xz" | sha256sum -c - \
 && tar -xJf /tmp/flutter.tar.xz -C /opt \
 && rm /tmp/flutter.tar.xz
RUN useradd -m builder && chown -R builder /opt/flutter
USER builder
ENV PATH=/opt/flutter/bin:$PATH
RUN flutter config --no-analytics >/dev/null && flutter precache --web >/dev/null
WORKDIR /src
COPY --chown=builder packages/api-dart packages/api-dart
COPY --chown=builder apps/mobile apps/mobile
WORKDIR /src/apps/mobile
RUN flutter pub get && flutter build web --release --no-web-resources-cdn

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
COPY infra/nginx/guardian.conf /etc/nginx/templates/default.conf.template
COPY infra/nginx/api-proxy.conf infra/nginx/guardian-headers.conf /etc/nginx/edu/
COPY --from=build /src/apps/mobile/build/web /usr/share/nginx/html
