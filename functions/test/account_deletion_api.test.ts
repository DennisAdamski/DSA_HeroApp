import assert from "node:assert/strict";
import test from "node:test";

import {
  createAccountDeletionApi,
  type AccountDeletionIdentity,
} from "../src/account/deletion_api.js";

const now = new Date("2026-10-18T20:00:00Z");

test("requires a verified token with recent reauthentication", async () => {
  const deleted: string[] = [];
  const api = createAccountDeletionApi({
    allowedOrigins: [],
    now: () => now,
    verifyToken: async (token) => identities[token] ?? null,
    verifyAppCheck: async () => true,
    deleteAccount: async (identity) => { deleted.push(identity.uid); },
  });

  for (const [token, expectedCode] of [
    [null, "AUTH_REQUIRED"],
    ["invalid", "AUTH_INVALID"],
    ["unverified", "EMAIL_NOT_VERIFIED"],
    ["old", "REAUTH_REQUIRED"],
  ] as const) {
    const response = new FakeResponse();
    const authorization = token == null ? undefined : `Bearer ${token}`;
    await api({
      method: "POST",
      path: "/account",
      headers: { authorization },
    }, response);
    assert.equal(response.statusCode, token === "unverified" ? 403 : 401);
    assert.equal((response.jsonBody as { code: string }).code, expectedCode);
  }
  assert.deepEqual(deleted, []);
});

test("accepts recent authentication and validates App Check when supplied", async () => {
  const deleted: string[] = [];
  const api = createAccountDeletionApi({
    allowedOrigins: [],
    now: () => now,
    verifyToken: async () => identities.recent,
    verifyAppCheck: async (token) => token === "valid-app-check",
    deleteAccount: async (identity) => { deleted.push(identity.uid); },
  });

  const windows = new FakeResponse();
  await api({
    method: "POST",
    path: "/account",
    headers: { authorization: "Bearer recent" },
  }, windows);
  assert.equal(windows.statusCode, 204);

  const invalidAppCheck = new FakeResponse();
  await api({
    method: "POST",
    path: "/account",
    headers: {
      authorization: "Bearer recent",
      "x-firebase-appcheck": "invalid",
    },
  }, invalidAppCheck);
  assert.equal(invalidAppCheck.statusCode, 401);
  assert.equal(
    (invalidAppCheck.jsonBody as { code: string }).code,
    "APP_CHECK_INVALID",
  );
  assert.deepEqual(deleted, ["account-a"]);
});

test("supports allowed preflight and maps cleanup failures without details", async () => {
  const api = createAccountDeletionApi({
    allowedOrigins: ["https://heldensync-test.web.app"],
    now: () => now,
    verifyToken: async () => identities.recent,
    verifyAppCheck: async () => true,
    deleteAccount: async () => { throw new Error("private detail"); },
  });

  const preflight = new FakeResponse();
  await api({
    method: "OPTIONS",
    path: "/account",
    headers: { origin: "https://heldensync-test.web.app" },
  }, preflight);
  assert.equal(preflight.statusCode, 204);
  // Every header the web client sends; a missing one makes browsers drop the POST.
  assert.equal(
    preflight.headers["access-control-allow-headers"],
    "Authorization, Content-Type, X-Firebase-AppCheck",
  );

  const failure = new FakeResponse();
  await api({
    method: "POST",
    path: "/account",
    headers: { authorization: "Bearer recent" },
  }, failure);
  assert.equal(failure.statusCode, 503);
  assert.deepEqual(failure.jsonBody, { code: "DELETE_FAILED" });
});

const identities: Record<string, AccountDeletionIdentity> = {
  recent: {
    uid: "account-a",
    email: "user@example.com",
    emailVerified: true,
    authenticatedAt: new Date("2026-10-18T19:58:00Z"),
  },
  old: {
    uid: "account-a",
    email: "user@example.com",
    emailVerified: true,
    authenticatedAt: new Date("2026-10-18T19:54:59Z"),
  },
  unverified: {
    uid: "account-a",
    email: "user@example.com",
    emailVerified: false,
    authenticatedAt: new Date("2026-10-18T19:59:00Z"),
  },
};

class FakeResponse {
  statusCode = 200;
  headers: Record<string, string> = {};
  jsonBody: unknown;

  status(code: number) { this.statusCode = code; return this; }
  set(name: string, value: string) {
    this.headers[name.toLowerCase()] = value;
    return this;
  }
  json(value: unknown) { this.jsonBody = value; return this; }
  send() { return this; }
}
