# المجمّع بإعداد الحجب نفسه الذي يُختبر محليًا، لـ Kubernetes (infra/k8s). يُبنى من جذر المستودع.
FROM otel/opentelemetry-collector-contrib:0.167.0
COPY infra/otel/collector.yaml /etc/otel/collector.yaml
CMD ["--config=/etc/otel/collector.yaml"]
