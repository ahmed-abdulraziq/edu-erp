// تتبع الطلب من المتصفح: لكل استدعاء للواجهات امتداد باسم مسار العقد (بلا معرّفات ولا بيانات شخصية)،
// ويُرسل traceparent فيكمل الخادم الأثر نفسه حتى القاعدة. يُصدَّر إلى المجمّع عبر /otel على الأصل نفسه.
import { ROOT_CONTEXT, SpanKind, SpanStatusCode, trace, type Span } from '@opentelemetry/api';
import { W3CTraceContextPropagator } from '@opentelemetry/core';
import { OTLPTraceExporter } from '@opentelemetry/exporter-trace-otlp-http';
import { resourceFromAttributes } from '@opentelemetry/resources';
import { BatchSpanProcessor, TracerProvider } from '@opentelemetry/sdk-trace';
import type { Middleware } from 'openapi-fetch';

const enabled = typeof window !== 'undefined' && import.meta.env.MODE !== 'test';

const provider = enabled
  ? new TracerProvider({
      resource: resourceFromAttributes({ 'service.name': 'web-portal', 'service.version': '0.4.0' }),
      spanProcessors: [
        new BatchSpanProcessor({
          exporter: new OTLPTraceExporter({ url: new URL('/otel/v1/traces', window.location.origin).href }),
          scheduledDelayMillis: 1000,
        }),
      ],
    })
  : undefined;
const tracer = provider?.getTracer('edu-erp-web');
const propagator = new W3CTraceContextPropagator();
const spans = new WeakMap<Request, Span>();

export function tracingMiddleware(service: 'core' | 'sis', tenant: () => string | undefined): Middleware {
  return {
    onRequest({ request, schemaPath }) {
      if (!tracer) return undefined;
      const span = tracer.startSpan(`${request.method} ${schemaPath}`, {
        kind: SpanKind.CLIENT,
        attributes: { 'http.request.method': request.method, 'url.template': schemaPath, 'server.address': `${service}-api` },
      });
      const tenantId = tenant();
      if (tenantId) span.setAttribute('edu.tenant_id', tenantId);
      propagator.inject(trace.setSpan(ROOT_CONTEXT, span), request.headers, { set: (h, k, v) => h.set(k, v) });
      spans.set(request, span);
      return request;
    },
    onResponse({ request, response }) {
      const span = spans.get(request);
      if (span) {
        span.setAttribute('http.response.status_code', response.status);
        if (response.status >= 500) span.setStatus({ code: SpanStatusCode.ERROR });
        span.end();
      }
      return undefined;
    },
    onError({ request }) {
      const span = spans.get(request);
      span?.setStatus({ code: SpanStatusCode.ERROR });
      span?.end();
      return undefined;
    },
  };
}

export const flushTelemetry = (): Promise<void> => provider?.forceFlush() ?? Promise.resolve();
