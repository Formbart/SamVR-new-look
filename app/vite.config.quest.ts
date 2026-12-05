import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { defineConfig, mergeConfig } from 'vite';
import baseConfig from './vite.config';

// Run for Meta Quest / other devices on the same network:  pnpm dev:quest
// - serves the app over https (WebXR needs a secure address) with a self-signed certificate
// - lets the app reach the backend through the same https address (/auth, /socket, /files),
//   so the Quest never needs to talk to localhost or accept more than one certificate.
// The normal `pnpm dev` is not affected.
const LAN_IP = '10.0.1.10';
const PORT = 5173;

// Override what the frontend uses to find the backend (these win over ../.env for this run only).
process.env.EXPOSED_LOCAL = 'false';
// With a tunnel (see below) set QUEST_HOST to the tunnel's address, e.g. abc-def.trycloudflare.com
const TUNNEL_HOST = process.env.QUEST_HOST;
process.env.EXPOSED_SERVER_URL = TUNNEL_HOST || `${LAN_IP}:${PORT}`;

const certDir = fileURLToPath(new URL('./certs-quest/', import.meta.url));

export default mergeConfig(baseConfig, defineConfig({
  server: {
    host: true,
    port: PORT,
    strictPort: true,
    allowedHosts: true,
    hmr: TUNNEL_HOST ? { host: TUNNEL_HOST, protocol: 'wss', clientPort: 443 } : undefined,
    https: {
      key: readFileSync(certDir + 'key.pem'),
      cert: readFileSync(certDir + 'cert.pem'),
    },
    proxy: {
      '/auth': { target: 'http://localhost:3333', rewrite: (p) => p.replace(/^\/auth/, '') },
      '/socket': { target: 'http://localhost:9001', ws: true, rewrite: (p) => p.replace(/^\/socket/, '') },
      '/files': { target: 'http://localhost:9002', rewrite: (p) => p.replace(/^\/files/, '') },
    },
  },
}));
