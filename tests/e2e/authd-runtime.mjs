#!/usr/bin/env node
/**
 * Zero-secret runtime E2E test for ghcr.io/23step/23pass-authd:latest configured
 * from the rendered Terraform ECS Fargate `authd_container_definition_json` output.
 *
 * Environment variables:
 *   AUTHD_CONTAINER_DEF_FILE - Path to JSON file rendered by `terraform output -raw authd_container_definition_json`
 *   PASS23_SECRET_KEY        - Secret key fetched from LocalStack Secrets Manager (defaults to test value)
 *   AUTHD_IMAGE              - Container image override (defaults to definition's image)
 *   DOCKER_NETWORK_MODE      - Docker network mode (defaults to "host" on Linux CI)
 */
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';

const APP_HOSTNAME = 'app.example.com.au';
const containerDefFile = process.env.AUTHD_CONTAINER_DEF_FILE;
assert.ok(containerDefFile, 'AUTHD_CONTAINER_DEF_FILE env var is required');

const def = JSON.parse(fs.readFileSync(containerDefFile, 'utf8'));

// 1. Validate rendered ECS container definition hardening before launching container
assert.equal(def.name, 'pass23-authd', 'Container name must be pass23-authd');
assert.equal(def.readonlyRootFilesystem, true, 'readonlyRootFilesystem must be true');
assert.equal(def.essential, true, 'essential must be true');

const envMap = Object.fromEntries((def.environment || []).map((e) => [e.name, String(e.value)]));
assert.equal(envMap.PASS23_TRUSTED_GEO_PROVIDER, 'cloudfront', 'Expected cloudfront trusted geo provider');
assert.equal(envMap.PASS23_LOCK_PROXY_MODE, 'true', 'Expected PASS23_LOCK_PROXY_MODE=true');
assert.equal(envMap.PASS23_AUTH_ORIGIN, 'https://auth.23pass.com', 'Expected https://auth.23pass.com in TF output');
assert.equal(envMap.PASS23_SECRET_KEY, undefined, 'PASS23_SECRET_KEY must NEVER be in plaintext environment');

const secretEntry = (def.secrets || []).find((s) => s.name === 'PASS23_SECRET_KEY');
assert.ok(secretEntry?.valueFrom, 'PASS23_SECRET_KEY must be wired via Secrets Manager valueFrom');

const siteKey = envMap.PASS23_SITE_KEY;
assert.ok(siteKey, 'PASS23_SITE_KEY must be set in container environment');
const secretKey = process.env.PASS23_SECRET_KEY || 'sk_test_e2e_aws_localstack_secret';
const authdPort = Number(envMap.PORT || 2323);
const authdImage = process.env.AUTHD_IMAGE || def.image || 'ghcr.io/23step/23pass-authd:latest';

let policyFetchCount = 0;

function startPolicyServer() {
  return new Promise((resolve, reject) => {
    const server = http.createServer((req, res) => {
      if (req.method === 'GET' && req.url === '/api/v1/policy') {
        if (req.headers.authorization !== `Bearer ${secretKey}`) {
          res.writeHead(401, { 'Content-Type': 'application/json' });
          res.end(JSON.stringify({ error: 'unauthorized' }));
          return;
        }
        policyFetchCount += 1;
        const snapshot = {
          version: 1,
          site_key: siteKey,
          hostname: APP_HOSTNAME,
          display_name: 'AWS ECS Site Guard E2E',
          status: 'active',
          mode: 'enforce',
          route_strategy: 'protect_listed',
          protected_routes: [
            {
              pattern: '/admin/*',
              gate_policy: 'all_traffic',
              min_identity_strength: 'strong',
            },
          ],
          gate_policy: 'foreign_only',
          min_identity_strength: 'lite',
          session_ttl_days: 30,
          block_au_vpns: true,
          allow_verified_bots: true,
          fail_open: false,
          allowed_bot_categories: ['Search Engine Crawler'],
          bypass_paths: ['/healthz'],
          ip_allowlist: [],
          auth_origin: 'https://auth.23pass.com',
          jwks: { keys: [] },
          au_vpn_asns: [],
          updated_at: new Date().toISOString(),
        };
        res.writeHead(200, {
          'Content-Type': 'application/json',
          ETag: '"aws-e2e-v1"',
        });
        res.end(JSON.stringify(snapshot));
        return;
      }
      if (req.method === 'POST' && req.url === '/api/v1/metrics') {
        res.writeHead(204);
        res.end();
        return;
      }
      res.writeHead(404, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'not_found' }));
    });
    server.on('error', reject);
    server.listen(0, '127.0.0.1', () => {
      const addr = server.address();
      resolve({ server, port: addr.port });
    });
  });
}

async function waitForReady(baseUrl, timeoutMs = 20000) {
  const deadline = Date.now() + timeoutMs;
  let lastStatus = 'unreachable';
  while (Date.now() < deadline) {
    try {
      const res = await fetch(`${baseUrl}/readyz`);
      lastStatus = `${res.status}`;
      if (res.status === 200) return;
    } catch (err) {
      lastStatus = err.message;
    }
    await new Promise((r) => setTimeout(r, 300));
  }
  throw new Error(`23pass-authd did not become ready at ${baseUrl}/readyz (last: ${lastStatus})`);
}

const { server: policyServer, port: policyPort } = await startPolicyServer();
const containerName = `e2e-aws-authd-${Date.now()}`;
const baseUrl = `http://127.0.0.1:${authdPort}`;

const dockerArgs = [
  'run',
  '-d',
  '--rm',
  '--name',
  containerName,
  '--read-only',
  '--network',
  process.env.DOCKER_NETWORK_MODE || 'host',
];

// Pass every rendered Terraform env var, overriding only PASS23_AUTH_ORIGIN to the local mock policy server
for (const [k, v] of Object.entries(envMap)) {
  const val = k === 'PASS23_AUTH_ORIGIN' ? `http://127.0.0.1:${policyPort}` : v;
  dockerArgs.push('-e', `${k}=${val}`);
}
dockerArgs.push('-e', `PASS23_SECRET_KEY=${secretKey}`);
dockerArgs.push(authdImage);

let containerStarted = false;
try {
  execFileSync('docker', dockerArgs, { stdio: 'pipe' });
  containerStarted = true;

  await waitForReady(baseUrl);
  assert.ok(policyFetchCount >= 1, '23pass-authd must have synced policy from local mock server');

  // Test 1: /healthz returns 200
  {
    const res = await fetch(`${baseUrl}/healthz`);
    assert.equal(res.status, 200, '/healthz must return 200');
    const body = await res.json();
    assert.equal(body.ok, true, '/healthz body.ok must be true');
    assert.equal(body.policy_synced, true, '/healthz body.policy_synced must be true');
    console.log('PASS [1/6] /healthz returns 200 with policy_synced=true');
  }

  // Test 2: /readyz returns 200
  {
    const res = await fetch(`${baseUrl}/readyz`);
    assert.equal(res.status, 200, '/readyz must return 200');
    const body = await res.json();
    assert.equal(body.ready, true, '/readyz body.ready must be true');
    console.log('PASS [2/6] /readyz returns 200 with ready=true');
  }

  // Test 3: Public route /public passes through and overwrites spoofed X-23Pass-* headers
  {
    const res = await fetch(`${baseUrl}/check`, {
      method: 'GET',
      headers: {
        'X-Original-Method': 'GET',
        'X-Original-URI': '/public',
        'X-Forwarded-Host': APP_HOSTNAME,
        'X-Forwarded-Proto': 'https',
        'CloudFront-Viewer-Country': 'US',
        'X-23Pass-Verified': '1',
        'X-23Pass-User-Id': 'spoofed-admin',
      },
      redirect: 'manual',
    });
    assert.equal(res.status, 200, 'Public route /public must allow with 200');
    assert.equal(
      res.headers.get('X-23Pass-Verified'),
      '0',
      'Spoofed X-23Pass-Verified: 1 must be overwritten with 0',
    );
    assert.equal(
      res.headers.get('X-23Pass-User-Id') || '',
      '',
      'Spoofed X-23Pass-User-Id must be cleared',
    );
    assert.equal(res.headers.get('X-23Pass-Decision'), 'unmatched_passthrough');
    console.log('PASS [3/6] /check allows /public and strips spoofed X-23Pass-* headers');
  }

  // Test 4: Protected /admin/dashboard on /check?mode=nginx is locked by PASS23_LOCK_PROXY_MODE=true (returns 302)
  {
    const res = await fetch(`${baseUrl}/check?mode=nginx`, {
      method: 'GET',
      headers: {
        'X-Original-Method': 'GET',
        'X-Original-URI': '/admin/dashboard',
        'X-Forwarded-Host': APP_HOSTNAME,
        'X-Forwarded-Proto': 'https',
        'CloudFront-Viewer-Country': 'US',
        Accept: 'text/html,application/xhtml+xml',
        'X-23Pass-Verified': '1',
      },
      redirect: 'manual',
    });
    assert.equal(
      res.status,
      302,
      'Protected /admin/dashboard on /check?mode=nginx must return 302 (PASS23_LOCK_PROXY_MODE=true ignores ?mode=nginx)',
    );
    const location = res.headers.get('Location') || '';
    const parsedLocation = new URL(location);
    assert.ok(
      parsedLocation.origin === 'https://auth.23pass.com' ||
        parsedLocation.origin === `http://127.0.0.1:${policyPort}`,
      `Unexpected redirect origin in Location: ${location}`,
    );
    assert.equal(parsedLocation.pathname, '/verify', `Expected /verify redirect path, got: ${location}`);
    assert.equal(parsedLocation.searchParams.get('site_key'), siteKey);
    console.log('PASS [4/6] /check blocks /admin/dashboard with 302 and enforces PASS23_LOCK_PROXY_MODE=true');
  }

  // Test 5: Protected API route on /check returns 401 JSON
  {
    const res = await fetch(`${baseUrl}/check`, {
      method: 'GET',
      headers: {
        'X-Original-Method': 'GET',
        'X-Original-URI': '/admin/api/secrets',
        'X-Forwarded-Host': APP_HOSTNAME,
        'X-Forwarded-Proto': 'https',
        'CloudFront-Viewer-Country': 'US',
        Accept: 'application/json',
      },
      redirect: 'manual',
    });
    assert.equal(res.status, 401, 'Unauthenticated API request to /admin/api/secrets must return 401');
    console.log('PASS [5/6] /check blocks API request to /admin/api/secrets with 401');
  }

  // Test 6: /_23pass_auth_nginx returns 401 + X-23Pass-Redirect header for NGINX auth_request
  {
    const res = await fetch(`${baseUrl}/_23pass_auth_nginx`, {
      method: 'GET',
      headers: {
        'X-Original-Method': 'GET',
        'X-Original-URI': '/admin/dashboard',
        'X-Forwarded-Host': APP_HOSTNAME,
        'X-Forwarded-Proto': 'https',
        'CloudFront-Viewer-Country': 'US',
        Accept: 'text/html,application/xhtml+xml',
      },
      redirect: 'manual',
    });
    assert.equal(res.status, 401, '/_23pass_auth_nginx must return 401 for NGINX auth_request');
    assert.equal(res.headers.get('X-23Pass-Action'), 'redirect');
    const redirectHdr = res.headers.get('X-23Pass-Redirect') || '';
    const parsedRedirect = new URL(redirectHdr);
    assert.ok(
      parsedRedirect.origin === 'https://auth.23pass.com' ||
        parsedRedirect.origin === `http://127.0.0.1:${policyPort}`,
      `Unexpected redirect origin in X-23Pass-Redirect: ${redirectHdr}`,
    );
    assert.equal(parsedRedirect.pathname, '/verify', `Expected /verify redirect path, got: ${redirectHdr}`);
    assert.equal(parsedRedirect.searchParams.get('site_key'), siteKey);
    console.log('PASS [6/6] /_23pass_auth_nginx returns 401 + X-23Pass-Redirect');
  }

  console.log('ALL 6 AWS ECS 23PASS-AUTHD RUNTIME E2E ASSERTIONS PASSED');
} catch (err) {
  if (containerStarted) {
    const logs = spawnSync('docker', ['logs', containerName], { encoding: 'utf8' });
    console.error('--- 23pass-authd container logs ---\n', logs.stdout, logs.stderr);
  }
  throw err;
} finally {
  if (containerStarted) {
    spawnSync('docker', ['rm', '-f', containerName], { stdio: 'ignore' });
  }
  await new Promise((resolve) => policyServer.close(() => resolve()));
}
