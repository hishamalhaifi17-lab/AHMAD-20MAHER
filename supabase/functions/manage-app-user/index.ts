type JsonRecord = Record<string, unknown>;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const roles = new Set(["admin", "gm", "accountant", "employee"]);
const authEmailDomain = "accounts.ahmadmaher.invalid";

class HttpError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status: number, code = "") {
    super(message);
    this.status = status;
    this.code = code;
  }
}

function asRecord(value: unknown): JsonRecord {
  return value && typeof value === "object" && !Array.isArray(value)
    ? value as JsonRecord
    : {};
}

function response(body: JsonRecord, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

async function apiRequest(
  url: string,
  apiKey: string,
  bearerToken: string,
  path: string,
  init: RequestInit = {},
) {
  const headers = new Headers(init.headers);
  headers.set("apikey", apiKey);
  headers.set("Authorization", `Bearer ${bearerToken}`);
  if (init.body) headers.set("Content-Type", "application/json");

  const result = await fetch(`${url}${path}`, { ...init, headers });
  const text = await result.text();
  let data: unknown = null;
  if (text) {
    try {
      data = JSON.parse(text);
    } catch {
      data = { message: text };
    }
  }
  if (!result.ok) {
    const body = asRecord(data);
    throw new HttpError(
      String(body.msg || body.message || body.error_description || body.error || `Supabase returned HTTP ${result.status}`),
      result.status,
      String(body.code || ""),
    );
  }
  return { data, response: result };
}

function profileFields(profile: JsonRecord, email: string) {
  return {
    email,
    full_name: String(profile.full_name || "").trim(),
    phone: String(profile.phone || "").trim(),
    username: String(profile.username || "").trim().toLowerCase(),
    role: String(profile.role || ""),
    is_active: profile.is_active !== false,
  };
}

function isValidProfile(profile: ReturnType<typeof profileFields>) {
  return Boolean(
    profile.full_name &&
      profile.full_name.length <= 120 &&
      profile.phone.length <= 40 &&
      profile.username.length >= 2 &&
      profile.username.length <= 60 &&
      /^[a-z0-9]+(?:[._-][a-z0-9]+)*$/.test(profile.username) &&
      roles.has(profile.role),
  );
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (request.method !== "POST") return response({ error: "Method not allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")
    || Deno.env.get("SUPABASE_SECRET_KEY")
    || Deno.env.get("SB_SECRET_KEY");
  const authorization = request.headers.get("Authorization");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return response({ error: "Function environment is not configured" }, 500);
  }
  if (!authorization?.startsWith("Bearer ")) {
    return response({ error: "Authentication required" }, 401);
  }

  try {
    const { data: authData } = await apiRequest(
      supabaseUrl,
      anonKey,
      authorization.slice("Bearer ".length),
      "/auth/v1/user",
    );
    const authUserId = String(asRecord(authData).id || "");
    if (!authUserId) return response({ error: "Invalid session" }, 401);

    const adminRequest = (path: string, init?: RequestInit) =>
      apiRequest(supabaseUrl, serviceRoleKey, serviceRoleKey, path, init);
    const actorResult = await adminRequest(
      `/rest/v1/acc_users?auth_user_id=eq.${encodeURIComponent(authUserId)}&select=role,is_active`,
    );
    const actorRows = Array.isArray(actorResult.data) ? actorResult.data : [];
    const actor = asRecord(actorRows[0]);
    if (actor.is_active !== true || actor.role !== "admin") {
      return response({ error: "Only an active administrator can manage accounts" }, 403);
    }

    let body: JsonRecord;
    try {
      body = asRecord(await request.json());
    } catch {
      return response({ error: "Request body must be valid JSON" }, 400);
    }
    const action = String(body.action || "");

    if (action === "delete") {
      const userId = String(body.userId || "");
      if (!userId || userId === authUserId) {
        return response({ error: "A different target user is required" }, 400);
      }
      const targetResult = await adminRequest(
        `/rest/v1/acc_users?auth_user_id=eq.${encodeURIComponent(userId)}&select=id,role,is_active`,
      );
      const targetRows = Array.isArray(targetResult.data) ? targetResult.data : [];
      const target = asRecord(targetRows[0]);
      if (!target.role) return response({ error: "Target account was not found" }, 404);
      if (target.role === "admin" && target.is_active === true) {
        const adminsResult = await adminRequest(
          "/rest/v1/acc_users?role=eq.admin&is_active=eq.true&select=id&limit=2",
        );
        if (Array.isArray(adminsResult.data) && adminsResult.data.length <= 1) {
          return response({ error: "At least one active administrator must remain" }, 409);
        }
      }
      await adminRequest(`/auth/v1/admin/users/${encodeURIComponent(userId)}`, { method: "DELETE" });
      return response({ ok: true });
    }

    const rawProfile = asRecord(body.profile);
    if (rawProfile.is_active !== undefined && typeof rawProfile.is_active !== "boolean") {
      return response({ error: "Account status must be true or false" }, 400);
    }
    const profile = profileFields(rawProfile, "");
    const { username, role } = profile;
    const email = `${username}@${authEmailDomain}`;
    profile.email = email;
    const password = typeof body.password === "string" ? body.password : "";

    if (!isValidProfile(profile)) {
      return response({ error: "Invalid account details" }, 400);
    }
    if (password && password.length < 8) {
      return response({ error: "Password must contain at least 8 characters" }, 400);
    }

    const duplicateResult = await adminRequest(
      `/rest/v1/acc_users?username=eq.${encodeURIComponent(username)}&select=id,auth_user_id`,
    );
    const duplicateRows = Array.isArray(duplicateResult.data) ? duplicateResult.data : [];
    const profileId = String(body.profileId || "");
    const duplicate = duplicateRows.find((row) => {
      const duplicateProfile = asRecord(row);
      if (action === "attach") return String(duplicateProfile.id) !== profileId;
      if (action === "update") {
        return String(duplicateProfile.auth_user_id || "") !== String(body.userId || "");
      }
      return true;
    });
    if (duplicate) return response({ error: "Username is already registered" }, 409);

    if (action === "create" || action === "attach") {
      if (password.length < 8) return response({ error: "Initial password is required (8+ characters)" }, 400);
      let createdData: unknown;
      try {
        ({ data: createdData } = await adminRequest("/auth/v1/admin/users", {
          method: "POST",
          body: JSON.stringify({ email, password, email_confirm: true }),
        }));
      } catch (error) {
        if (
          error instanceof HttpError &&
          (error.status === 409 || /already (?:exists|registered|been registered)|already in use/i.test(error.message))
        ) {
          return response({ error: "Username is already in use or the Auth account could not be created" }, 409);
        }
        throw error;
      }
      const createdUserId = String(asRecord(createdData).id || "");
      if (!createdUserId) throw new Error("Supabase did not return the created account ID.");

      const profileFields = {
        auth_user_id: createdUserId,
        ...profile,
      };
      const profilePath = action === "attach"
        ? `/rest/v1/acc_users?id=eq.${encodeURIComponent(String(body.profileId || ""))}&auth_user_id=is.null`
        : "/rest/v1/acc_users";
      const profileMethod = action === "attach" ? "PATCH" : "POST";
      const profileBody = action === "attach"
        ? profileFields
        : { id: crypto.randomUUID(), ...profileFields };

      try {
        const { data: savedRows } = await adminRequest(profilePath, {
          method: profileMethod,
          headers: { Prefer: "return=representation" },
          body: JSON.stringify(profileBody),
        });
        const savedProfile = Array.isArray(savedRows) ? savedRows[0] : null;
        if (!savedProfile) throw new Error("Could not save the user profile.");
        return response({ profile: asRecord(savedProfile) });
      } catch (error) {
        try {
          await adminRequest(`/auth/v1/admin/users/${encodeURIComponent(createdUserId)}`, { method: "DELETE" });
        } catch (cleanupError) {
          console.error("Could not remove Auth user after profile save failed:", cleanupError);
          throw new Error("Profile save failed and the new Auth account could not be rolled back; check Supabase Auth users.");
        }
        throw error;
      }
    }

    if (action === "update") {
      const userId = String(body.userId || "");
      if (!userId) return response({ error: "Target user is required" }, 400);
      const targetResult = await adminRequest(
        `/rest/v1/acc_users?auth_user_id=eq.${encodeURIComponent(userId)}&select=id,role,is_active,email,full_name,phone,username`,
      );
      const targetRows = Array.isArray(targetResult.data) ? targetResult.data : [];
      const target = asRecord(targetRows[0]);
      if (!target.role) return response({ error: "Target account was not found" }, 404);
      if (target.role === "admin" && target.is_active === true && (role !== "admin" || profile.is_active !== true)) {
        const adminsResult = await adminRequest(
          "/rest/v1/acc_users?role=eq.admin&is_active=eq.true&select=id&limit=2",
        );
        if (Array.isArray(adminsResult.data) && adminsResult.data.length <= 1) {
          return response({ error: "At least one active administrator must remain" }, 409);
        }
      }

      const { data: savedRows } = await adminRequest(
        `/rest/v1/acc_users?auth_user_id=eq.${encodeURIComponent(userId)}&select=*`,
        {
          method: "PATCH",
          headers: { Prefer: "return=representation" },
          body: JSON.stringify(profile),
        },
      );
      const savedProfile = Array.isArray(savedRows) ? savedRows[0] : null;
      if (!savedProfile) throw new Error("Could not update the user profile.");

      const authUpdates: JsonRecord = { email, email_confirm: true };
      if (password) authUpdates.password = password;
      try {
        await adminRequest(`/auth/v1/admin/users/${encodeURIComponent(userId)}`, {
          method: "PUT",
          body: JSON.stringify(authUpdates),
        });
      } catch (error) {
        try {
          await adminRequest(
            `/rest/v1/acc_users?auth_user_id=eq.${encodeURIComponent(userId)}`,
            {
              method: "PATCH",
              body: JSON.stringify({
                email: target.email,
                full_name: target.full_name,
                phone: target.phone,
                username: target.username,
                role: target.role,
                is_active: target.is_active,
              }),
            },
          );
        } catch (rollbackError) {
          console.error("Could not restore user profile after Auth update failed:", rollbackError);
          throw new Error("Auth update failed and profile rollback also failed; refresh the user profile and check Auth account.");
        }
        throw error;
      }
      return response({ profile: asRecord(savedProfile) });
    }

    return response({ error: "Unsupported action" }, 400);
  } catch (error) {
    console.error("manage-app-user failed:", error);
    if (error instanceof HttpError && error.code === "23505") {
      return response({ error: "Username or account email is already in use" }, 409);
    }
    const status = error instanceof HttpError ? error.status : 500;
    return response({ error: error instanceof Error ? error.message : "Account operation failed" }, status);
  }
});
