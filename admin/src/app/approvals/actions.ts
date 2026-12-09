"use server";

import { createClient } from "@/lib/supabase/server";
import { requireAdmin } from "@/lib/auth";
import { revalidatePath } from "next/cache";

// Admin runs these with their own session -> RLS is_admin() allows the update,
// and the listings/rentals guard trigger leaves admin changes untouched.

export async function approveListing(id: string) {
  await requireAdmin();
  const supabase = await createClient();
  const { error } = await supabase
    .from("listings")
    .update({ status: "approved", rejection_reason: null })
    .eq("id", id);
  if (error) return { error: error.message };
  revalidatePath("/approvals");
  revalidatePath("/listings");
  return { ok: true };
}

export async function rejectListing(id: string, reason: string) {
  await requireAdmin();
  const supabase = await createClient();
  const { error } = await supabase
    .from("listings")
    .update({ status: "rejected", rejection_reason: reason || "Not approved" })
    .eq("id", id);
  if (error) return { error: error.message };
  revalidatePath("/approvals");
  revalidatePath("/listings");
  return { ok: true };
}
