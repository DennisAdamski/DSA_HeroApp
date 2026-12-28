import assert from "node:assert/strict";
import test from "node:test";

import {
  AccountDeletionService,
  type AccountDeletionStore,
} from "../src/account/deletion_service.js";

test("deletes every account-owned data class before deleting Auth", async () => {
  const calls: string[] = [];
  const store = recordingStore(calls);
  const service = new AccountDeletionService(store);

  await service.deleteAccount({ uid: "account-a", email: "user@example.com" });

  assert.deepEqual(calls, [
    "user:account-a",
    "groups:account-a",
    "feedback:account-a",
    "registration:user@example.com",
    "avatars:account-a",
    "auth:account-a",
  ]);
});

test("never deletes Auth when an earlier cleanup step fails", async () => {
  const calls: string[] = [];
  const store = recordingStore(calls, "feedback");
  const service = new AccountDeletionService(store);

  await assert.rejects(
    service.deleteAccount({ uid: "account-a", email: "user@example.com" }),
    /feedback failed/,
  );
  assert.equal(calls.includes("auth:account-a"), false);
});

test("is repeatable when all store deletes are idempotent", async () => {
  const calls: string[] = [];
  const service = new AccountDeletionService(recordingStore(calls));
  const account = { uid: "account-a", email: null };

  await service.deleteAccount(account);
  await service.deleteAccount(account);

  assert.equal(calls.filter((call) => call === "auth:account-a").length, 2);
  assert.equal(calls.some((call) => call.startsWith("registration:")), false);
});

function recordingStore(
  calls: string[],
  failingStep?: "feedback",
): AccountDeletionStore {
  return {
    deleteUserTree: async (uid) => { calls.push(`user:${uid}`); },
    deleteGroupData: async (uid) => { calls.push(`groups:${uid}`); },
    deleteFeedbackMetadata: async (uid) => {
      calls.push(`feedback:${uid}`);
      if (failingStep === "feedback") throw new Error("feedback failed");
    },
    deleteRegistrationMetadata: async (email) => {
      calls.push(`registration:${email}`);
    },
    deleteAvatars: async (uid) => { calls.push(`avatars:${uid}`); },
    deleteAuthUser: async (uid) => { calls.push(`auth:${uid}`); },
  };
}
