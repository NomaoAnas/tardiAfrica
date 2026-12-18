// Pont entre l'application mobile Flutter (version web de démonstration) et le
// serveur de démonstration du site. L'application Flutter appelle
// `window.TardiDemo.call(...)` à la place de l'API Node : mêmes routes, mêmes
// règles, mêmes données que l'application web /app, sans aucun serveur.

import { DEMO_EMAIL, DEMO_OTP, DEMO_PASSWORD, DemoTransport } from './app/api/demo-server';
import type { Method } from './app/api/transport';
import { ApiError } from './app/api/types';

type Reply = { status: number; body: unknown };

const transport = new DemoTransport();
const internal = transport as unknown as { token: string | null };

// Le jeton est posé sur le transport le temps d'un appel : les appels passent
// donc un par un, sinon deux requêtes simultanées se volent leur session.
let queue: Promise<unknown> = Promise.resolve();

const TOKEN_KEY = 'tardiafrica-mobile-token';
const LOG_KEY = 'tardiafrica-mobile-log';

// Journal des derniers appels, lisible sur /mobile-journal.html (diagnostic).
function log(line: string): void {
  try {
    const lines = JSON.parse(localStorage.getItem(LOG_KEY) ?? '[]') as string[];
    lines.push(`${new Date().toISOString().slice(11, 23)} ${line}`);
    localStorage.setItem(LOG_KEY, JSON.stringify(lines.slice(-80)));
  } catch {
    /* journal facultatif */
  }
}

function call(method: Method, path: string, bearer: string | null, query: string | null, body: string | null): Promise<string> {
  log(`→ ${method} ${path} ${bearer ? 'avec jeton' : 'sans jeton'}`);
  const run = queue.then(() => callNow(method, path, bearer, query, body));
  run.then((r) => log(`← ${method} ${path} ${r.slice(0, 70)}`)).catch(() => undefined);
  queue = run.catch(() => undefined);
  return run;
}

async function callNow(method: Method, path: string, bearer: string | null, query: string | null, body: string | null): Promise<string> {
  // Le jeton vient de l'application Flutter : on ne touche pas à celui du site.
  internal.token = bearer || null;
  let reply: Reply;
  try {
    const out = await transport.call<unknown>(method, path, {
      query: query ? (JSON.parse(query) as Record<string, string>) : undefined,
      body: body ? JSON.parse(body) : undefined,
    });
    reply = { status: 200, body: out };
  } catch (error) {
    const status = error instanceof ApiError && error.status ? error.status : 500;
    const message = error instanceof Error ? error.message : 'Erreur de la démo';
    reply = { status, body: { error: { message } } };
  }
  return JSON.stringify(reply);
}

function on(event: string, cb: (json: string) => void): void {
  transport.on(event, (payload) => cb(JSON.stringify(payload)));
}

(window as unknown as { TardiDemo: unknown }).TardiDemo = {
  request: call,
  on,
  emit: (event: string, json: string) => transport.emit(event, JSON.parse(json)),
  getToken: () => {
    const t = localStorage.getItem(TOKEN_KEY);
    log(`jeton lu : ${t ? 'oui' : 'non'}`);
    return t;
  },
  setToken: (token: string | null) => {
    log(`jeton écrit : ${token ? 'oui' : 'effacé'}`);
    if (token) localStorage.setItem(TOKEN_KEY, token);
    else localStorage.removeItem(TOKEN_KEY);
  },
  log: (line: string) => log(`dart ${line}`),
  email: DEMO_EMAIL,
  password: DEMO_PASSWORD,
  otp: DEMO_OTP,
};
