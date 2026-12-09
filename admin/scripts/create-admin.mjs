// Create (or promote) the admin user from root .env credentials.
// Run from the admin/ folder:  npm run create-admin
// Loads root ../.env via Node's --env-file (see package.json script).
import { createClient } from "@supabase/supabase-js";

const url = process.env.SUPABASE_URL;
const secret = process.env.SUPABASE_SECRET_KEY;
const email = process.env.SUPER_ADMIN_EMAIL;
const password = process.env.SUPER_ADMIN_PASSWORD;

const missing = Object.entries({
  SUPABASE_URL: url,
  SUPABASE_SECRET_KEY: secret,
  SUPER_ADMIN_EMAIL: email,
  SUPER_ADMIN_PASSWORD: password,
})
  .filter(([, v]) => !v)
  .map(([k]) => k);

if (missing.length) {
  console.error("Missing in root .env: " + missing.join(", "));
  process.exit(1);
}

const admin = createClient(url, secret, { auth: { persistSession: false } });

// 1) create the auth user (email pre-confirmed) — or find it if it exists
let userId;
const { data: created, error: createErr } = await admin.auth.admin.createUser({
  email,
  password,
  email_confirm: true,
});

if (created?.user) {
  userId = created.user.id;
  console.log("Created auth user:", email);
} else if (createErr && /already|registered|exists/i.test(createErr.message)) {
  // user exists — look it up and reset the password to the .env value
  const { data: list } = await admin.auth.admin.listUsers();
  const found = list?.users.find((u) => u.email?.toLowerCase() === email.toLowerCase());
  if (!found) {
    console.error("User exists but could not be found via listUsers.");
    process.exit(1);
  }
  userId = found.id;
  await admin.auth.admin.updateUserById(userId, { password });
  console.log("Auth user already existed; password reset:", email);
} else {
  console.error("createUser failed:", createErr?.message);
  process.exit(1);
}

// 2) ensure the profile row exists and is role=admin (handle_new_user may have made it)
const { error: upErr } = await admin
  .from("profiles")
  .upsert({ id: userId, email, role: "admin" }, { onConflict: "id" });

if (upErr) {
  console.error("Failed to set admin role:", upErr.message);
  process.exit(1);
}

console.log("✓ Admin ready. Sign in at /login with SUPER_ADMIN_EMAIL / SUPER_ADMIN_PASSWORD.");
