import { requireAdmin } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { Shell } from "@/components/Shell";

export const dynamic = "force-dynamic";

async function count(table: string, filter?: (q: any) => any) {
  const supabase = await createClient();
  let q = supabase.from(table).select("*", { count: "exact", head: true });
  if (filter) q = filter(q);
  const { count } = await q;
  return count ?? 0;
}

export default async function Dashboard() {
  const admin = await requireAdmin();

  const [pendingListings, pendingRentals, approved, openCorrections] = await Promise.all([
    count("listings", (q) => q.eq("status", "pending")),
    count("rentals", (q) => q.eq("status", "pending")),
    count("listings", (q) => q.eq("status", "approved")),
    count("correction_reqs", (q) => q.eq("status", "open")),
  ]);

  const stats = [
    { label: "Pending listings", value: pendingListings, accent: "#F4A825" },
    { label: "Pending rentals", value: pendingRentals, accent: "#F4A825" },
    { label: "Approved listings", value: approved, accent: "#1B7A43" },
    { label: "Open corrections", value: openCorrections, accent: "#D64545" },
  ];

  return (
    <Shell title="Dashboard" email={admin.email ?? undefined}>
      <div className="grid grid-cols-2 gap-4 md:grid-cols-4">
        {stats.map((s) => (
          <div key={s.label} className="rounded-2xl bg-white p-5 shadow-sm">
            <div className="text-3xl font-semibold" style={{ color: s.accent }}>
              {s.value}
            </div>
            <div className="mt-1 text-sm text-[#6B7A72]">{s.label}</div>
          </div>
        ))}
      </div>
      <p className="mt-6 text-sm text-[#6B7A72]">
        Phase 0 scaffold. Full CRUD and the approval queue arrive in Phase 1.
      </p>
    </Shell>
  );
}
