import { requireAdmin } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { Shell } from "@/components/Shell";

export const dynamic = "force-dynamic";

export default async function Listings() {
  const admin = await requireAdmin();
  const supabase = await createClient();
  const { data: listings } = await supabase
    .from("listings")
    .select("id, name_bn, name_en, mobile, status, source")
    .order("created_at", { ascending: false })
    .limit(50);

  const badge: Record<string, string> = {
    approved: "#1B7A43",
    pending: "#F4A825",
    rejected: "#D64545",
  };

  return (
    <Shell title="Listings" email={admin.email ?? undefined}>
      {!listings?.length ? (
        <p className="text-sm text-[#6B7A72]">No listings yet. Import seed data or wait for submissions.</p>
      ) : (
        <div className="overflow-hidden rounded-2xl bg-white shadow-sm">
          <table className="w-full text-sm">
            <thead className="bg-black/[0.03] text-left text-xs text-[#6B7A72]">
              <tr>
                <th className="p-3">Name</th>
                <th className="p-3">Mobile</th>
                <th className="p-3">Source</th>
                <th className="p-3">Status</th>
              </tr>
            </thead>
            <tbody>
              {listings.map((l) => (
                <tr key={l.id} className="border-t border-black/5">
                  <td className="p-3">{l.name_bn || l.name_en}</td>
                  <td className="p-3">{l.mobile}</td>
                  <td className="p-3 text-[#6B7A72]">{l.source}</td>
                  <td className="p-3">
                    <span
                      className="rounded-full px-2 py-0.5 text-xs text-white"
                      style={{ background: badge[l.status] ?? "#6B7A72" }}
                    >
                      {l.status}
                    </span>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      <p className="mt-4 text-xs text-[#6B7A72]">Read-only in Phase 0. Create / edit / govt entry arrive in Phase 1.</p>
    </Shell>
  );
}
