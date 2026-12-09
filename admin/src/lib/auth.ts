import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

// Server guard: ensures a signed-in admin, else redirects. Returns the profile.
export async function requireAdmin() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect("/login");

  const { data: profile } = await supabase
    .from("profiles")
    .select("id, name, email, role")
    .eq("id", user.id)
    .single();

  if (!profile || profile.role !== "admin") redirect("/login?error=forbidden");
  return profile;
}
