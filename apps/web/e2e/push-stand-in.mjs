// بديل محلي لـ Firebase Cloud Messaging بشكل واجهته (HTTP v1): يعطي رمز وصول لمن وقّع بمفتاح حساب الخدمة، ويقبل
// الرسائل ويحفظها. تُشغَّل النواة عليه بالإعدادين:
//   Notifications__Push__ServiceAccountFile=~/.edu-erp-push.json   Notifications__Push__BaseUrl=http://localhost:8099/
// والملف يُنشأ أول مرة: node e2e/push-stand-in.mjs
import { createPublicKey, generateKeyPairSync, randomUUID, verify } from 'node:crypto';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { homedir } from 'node:os';
import { join } from 'node:path';

const PORT = 8099;
const FILE = join(homedir(), '.edu-erp-push.json');

function account() {
  if (!existsSync(FILE)) {
    const { privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048, privateKeyEncoding: { type: 'pkcs8', format: 'pem' }, publicKeyEncoding: { type: 'spki', format: 'pem' } });
    writeFileSync(FILE, JSON.stringify({ project_id: 'edu-demo', client_email: 'push@edu-demo.iam.gserviceaccount.com', private_key: privateKey, token_uri: `http://localhost:${PORT}/token` }), { mode: 0o600 });
  }
  return JSON.parse(readFileSync(FILE, 'utf8'));
}

export async function pushStandIn() {
  const { private_key, project_id } = account();
  const key = createPublicKey(private_key);
  const access = randomUUID();
  const sent = [];
  const server = createServer(async (request, response) => {
    let body = '';
    for await (const chunk of request) body += chunk;
    const answer = (status, value) => response.writeHead(status, { 'Content-Type': 'application/json' }).end(JSON.stringify(value));
    if (request.url === '/token') {
      const [header, claims, signature] = new URLSearchParams(body).get('assertion').split('.');
      return verify('RSA-SHA256', Buffer.from(`${header}.${claims}`), key, Buffer.from(signature, 'base64url')) ? answer(200, { access_token: access, expires_in: 3600 }) : answer(400, { error: 'invalid_grant' });
    }
    if (request.headers.authorization !== `Bearer ${access}`) return answer(401, { error: { status: 'UNAUTHENTICATED' } });
    sent.push({ at: Date.now(), ...JSON.parse(body).message });
    return answer(200, { name: `projects/${project_id}/messages/${randomUUID()}` });
  });
  await new Promise((resolve, reject) => server.once('error', reject).listen(PORT, resolve));
  return { sent, close: () => server.close() };
}

if (process.argv[1] === import.meta.filename) console.log(`${account() && FILE}`);
