/** Minimal identity needed to remove one account and its private data. */
export interface DeletableAccount {
  uid: string;
  email: string | null;
}

/** Idempotent persistence operations used by the deletion orchestrator. */
export interface AccountDeletionStore {
  deleteUserTree(uid: string): Promise<void>;
  deleteGroupData(uid: string): Promise<void>;
  deleteFeedbackMetadata(uid: string): Promise<void>;
  deleteRegistrationMetadata(email: string): Promise<void>;
  deleteAvatars(uid: string): Promise<void>;
  deleteAuthUser(uid: string): Promise<void>;
}

/** Deletes recoverable data first and the Auth identity only as the final step. */
export class AccountDeletionService {
  constructor(private readonly store: AccountDeletionStore) {}

  /** Removes all account-owned cloud data in a retry-safe order. */
  async deleteAccount(account: DeletableAccount): Promise<void> {
    await this.store.deleteUserTree(account.uid);
    await this.store.deleteGroupData(account.uid);
    await this.store.deleteFeedbackMetadata(account.uid);
    if (account.email != null && account.email.trim().length > 0) {
      await this.store.deleteRegistrationMetadata(account.email);
    }
    await this.store.deleteAvatars(account.uid);
    await this.store.deleteAuthUser(account.uid);
  }
}
