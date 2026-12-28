import type { DeletableAccount } from "./deletion_service.js";

const defaultRecentAuthenticationMs = 5 * 60 * 1000;

export interface AccountDeletionIdentity extends DeletableAccount {
  emailVerified: boolean;
  authenticatedAt: Date;
}

export interface AccountDeletionHttpRequest {
  method: string;
  path: string;
  headers: Record<string, string | string[] | undefined>;
}

export interface AccountDeletionHttpResponse {
  status(code: number): AccountDeletionHttpResponse;
  set(name: string, value: string): AccountDeletionHttpResponse;
  json(value: unknown): unknown;
  send(value?: unknown): unknown;
}

export interface AccountDeletionApiDependencies {
  allowedOrigins: Array<string | RegExp>;
  verifyToken(token: string): Promise<AccountDeletionIdentity | null>;
  verifyAppCheck(token: string): Promise<boolean>;
  deleteAccount(identity: AccountDeletionIdentity): Promise<void>;
  now?: () => Date;
  recentAuthenticationMs?: number;
}

/** Creates the authenticated account-deletion endpoint. */
export function createAccountDeletionApi(
  dependencies: AccountDeletionApiDependencies,
) {
  return async (
    request: AccountDeletionHttpRequest,
    response: AccountDeletionHttpResponse,
  ): Promise<unknown> => {
    const origin = header(request, "origin");
    if (origin != null) {
      if (!originAllowed(origin, dependencies.allowedOrigins)) {
        return error(response, 403, "ORIGIN_NOT_ALLOWED");
      }
      response.set("Access-Control-Allow-Origin", origin);
      response.set("Vary", "Origin");
    }
    if (request.method === "OPTIONS") {
      response.set("Access-Control-Allow-Methods", "POST, OPTIONS");
      response.set(
        "Access-Control-Allow-Headers",
        "Authorization, Content-Type, X-Firebase-AppCheck",
      );
      return response.status(204).send();
    }
    if (request.method !== "POST" || request.path !== "/account") {
      return error(response, 404, "NOT_FOUND");
    }

    const bearer = bearerToken(header(request, "authorization"));
    if (bearer == null) {
      return error(response, 401, "AUTH_REQUIRED");
    }
    let identity: AccountDeletionIdentity | null;
    try {
      identity = await dependencies.verifyToken(bearer);
    } catch {
      identity = null;
    }
    if (identity == null) {
      return error(response, 401, "AUTH_INVALID");
    }
    if (!identity.emailVerified) {
      return error(response, 403, "EMAIL_NOT_VERIFIED");
    }

    const now = dependencies.now?.() ?? new Date();
    const maximumAge = dependencies.recentAuthenticationMs
      ?? defaultRecentAuthenticationMs;
    const authenticationAge = now.getTime() - identity.authenticatedAt.getTime();
    if (authenticationAge < 0 || authenticationAge > maximumAge) {
      return error(response, 401, "REAUTH_REQUIRED");
    }

    const appCheck = header(request, "x-firebase-appcheck")?.trim();
    if (appCheck != null && appCheck.length > 0) {
      try {
        if (!await dependencies.verifyAppCheck(appCheck)) {
          return error(response, 401, "APP_CHECK_INVALID");
        }
      } catch {
        return error(response, 401, "APP_CHECK_INVALID");
      }
    }

    try {
      await dependencies.deleteAccount(identity);
      return response.status(204).send();
    } catch (caught) {
      // Code only: messages can contain document paths with the UID.
      console.error(
        "Account deletion failed",
        (caught as { code?: unknown } | null)?.code ?? "unknown",
      );
      return error(response, 503, "DELETE_FAILED");
    }
  };
}

function bearerToken(raw: string | undefined): string | null {
  const match = /^Bearer\s+(.+)$/i.exec(raw?.trim() ?? "");
  const token = match?.[1]?.trim() ?? "";
  return token.length === 0 ? null : token;
}

function header(
  request: AccountDeletionHttpRequest,
  name: string,
): string | undefined {
  const raw = request.headers[name] ?? request.headers[name.toLowerCase()];
  return Array.isArray(raw) ? raw[0] : raw;
}

function originAllowed(origin: string, allowed: Array<string | RegExp>): boolean {
  return allowed.some((candidate) => candidate instanceof RegExp
    ? candidate.test(origin)
    : candidate === origin);
}

function error(
  response: AccountDeletionHttpResponse,
  status: number,
  code: string,
): unknown {
  return response.status(status).json({ code });
}
