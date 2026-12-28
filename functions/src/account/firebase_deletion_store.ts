import { createHash } from "node:crypto";

import type { Auth } from "firebase-admin/auth";
import {
  FieldPath,
  type Firestore,
  type Query,
} from "firebase-admin/firestore";
import type { Storage } from "firebase-admin/storage";

import type { AccountDeletionStore } from "./deletion_service.js";

/** Firebase-backed implementation of every idempotent account cleanup step. */
export class FirebaseAccountDeletionStore implements AccountDeletionStore {
  constructor(
    private readonly firestore: Firestore,
    private readonly storage: Storage,
    private readonly auth: Auth,
  ) {}

  /** Removes the complete private user document including all subcollections. */
  async deleteUserTree(uid: string): Promise<void> {
    const user = this.firestore.collection("users").doc(uid);
    await this.firestore.recursiveDelete(user);
  }

  /** Removes owned groups and this UID's membership and snapshot elsewhere. */
  async deleteGroupData(uid: string): Promise<void> {
    const groups = await this.firestore.collection("groups_v2").get();
    for (const group of groups.docs) {
      if (group.get("ownerUid") === uid) {
        await this.firestore.recursiveDelete(group.ref);
        continue;
      }
      await Promise.all([
        deleteIfPresent(group.ref.collection("members").doc(uid)),
        deleteIfPresent(group.ref.collection("hero_snapshots").doc(uid)),
      ]);
    }
  }

  /** Removes private delivery and quota metadata, not the public GitHub issue. */
  async deleteFeedbackMetadata(uid: string): Promise<void> {
    await Promise.all([
      this.deleteQuery(this.firestore.collection("feedbackSubmissions").where("uid", "==", uid)),
      this.deleteQuery(this.firestore.collection("feedbackRateLimits").where("uid", "==", uid)),
    ]);
  }

  /** Removes email-bound registration artifacts that can still identify the user. */
  async deleteRegistrationMetadata(email: string): Promise<void> {
    const normalized = email.trim().toLowerCase();
    await Promise.all([
      deleteIfPresent(
        this.firestore.collection("registration_invites").doc(hashKey(normalized)),
      ),
      deleteIfPresent(
        this.firestore
          .collection("registration_invite_limits")
          .doc(hashKey(`email:${normalized}`)),
      ),
    ]);
  }

  /** Removes all objects below the account's fixed avatar prefix. */
  async deleteAvatars(uid: string): Promise<void> {
    await this.storage.bucket().deleteFiles({ prefix: `avatars/${uid}/` });
  }

  /** Removes the sign-in identity; an already missing user is a successful retry. */
  async deleteAuthUser(uid: string): Promise<void> {
    try {
      await this.auth.deleteUser(uid);
    } catch (caught) {
      const code = (caught as { code?: string }).code;
      if (code !== "auth/user-not-found") throw caught;
    }
  }

  private async deleteQuery(query: Query): Promise<void> {
    const snapshot = await query.select(FieldPath.documentId()).get();
    if (snapshot.empty) return;
    const writer = this.firestore.bulkWriter();
    for (const document of snapshot.docs) writer.delete(document.ref);
    await writer.close();
  }
}

async function deleteIfPresent(
  reference: { delete(): Promise<unknown> },
): Promise<void> {
  await reference.delete();
}

/** Stable SHA-256 document key shared with registration persistence. */
export function hashKey(value: string): string {
  return createHash("sha256").update(value, "utf8").digest("hex");
}
