import assert from "node:assert/strict";
import test from "node:test";

import { hashKey } from "../src/account/firebase_deletion_store.js";

test("uses the same normalized SHA-256 key shape as registration storage", () => {
  assert.equal(
    hashKey("user@example.com"),
    "b4c9a289323b21a01c3e940f150eb9b8c542587f1abfd8f0e1cc1ffc5e475514",
  );
  assert.notEqual(hashKey("email:user@example.com"), hashKey("user@example.com"));
});
