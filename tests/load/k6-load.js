/**
 * k6 load test: simulates many frontends (virtual users) calling the backend.
 * Run: k6 run k6-load.js
 * Target backend URL via env: BASE_URL=http://localhost:8080 k6 run k6-load.js
 * For GKE: port-forward backend or use Ingress URL, then BASE_URL=... k6 run k6-load.js
 */
import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';

export const options = {
  stages: [
    { duration: '30s', target: 20 },   // Ramp up to 20 concurrent users
    { duration: '1m', target: 20 },    // Stay at 20 users
    { duration: '30s', target: 50 },   // Ramp up to 50 (many frontends)
    { duration: '1m', target: 50 },
    { duration: '20s', target: 0 },    // Ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<500'],  // 95% of requests under 500ms
    http_req_failed: ['rate<0.01'],    // Error rate under 1%
  },
};

export default function () {
  // Simulate C -> F and F -> C calls (like frontend buttons)
  const c = Math.round((Math.random() * 100 - 20) * 10) / 10;
  const f = Math.round((Math.random() * 200 - 20) * 10) / 10;

  const resC2F = http.get(`${BASE_URL}/convert/c-to-f?c=${c}`);
  check(resC2F, { 'c-to-f status 200': (r) => r.status === 200 });
  check(resC2F, { 'c-to-f has fahrenheit': (r) => {
    try {
      const body = JSON.parse(r.body);
      return typeof body.fahrenheit === 'number';
    } catch (_) { return false; }
  }});

  const resF2C = http.get(`${BASE_URL}/convert/f-to-c?f=${f}`);
  check(resF2C, { 'f-to-c status 200': (r) => r.status === 200 });
  check(resF2C, { 'f-to-c has celsius': (r) => {
    try {
      const body = JSON.parse(r.body);
      return typeof body.celsius === 'number';
    } catch (_) { return false; }
  }});

  sleep(0.5 + Math.random()); // Think time between 0.5–1.5s
}
