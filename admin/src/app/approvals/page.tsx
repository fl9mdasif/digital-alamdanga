import { requireAdmin } from "@/lib/auth";
import { createClient } from "@/lib/supabase/server";
import { Shell } from "@/components/Shell";

export const dynamic = "force-dynamic";

export default async function Approvals() {
  const admin = await requireAdmin();
  const supabase = await createClient();
  const { data: listings } = await supabase
    .from("listings")
    .select("id, name_bn, name_en, mobile, created_at")
    .eq("status", "pending")
    .order("created_at", { ascending: true })
    .limit(50);

  return (
    <Shell title="Approval queue" email={admin.email ?? undefined}>
      {!listings?.length ? (
        <p className="text-sm text-[#6B7A72]">No pending submissions.</p>
      ) : (
        <div className="overflow-hidden rounded-2xl bg-white shadow-sm">
          <table className="w-full text-sm">
            <thead className="bg-black/[0.03] text-left text-xs text-[#6B7A72]">
              <tr>
                <th className="p-3">Name</th>
                <th className="p-3">Mobile</th>
                <th className="p-3">Submitted</th>
              </tr>
            </thead>
            <tbody>
              {listings.map((l) => (
                <tr key={l.id} className="border-t border-black/5">
                  <td className="p-3">{l.name_bn || l.name_en}</td>
                  <td className="p-3">{l.mobile}</td>
                  <td className="p-3 text-[#6B7A72]">
                    {new Date(l.created_at).toLocaleDateString()}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      <p className="mt-4 text-xs text-[#6B7A72]">
        Approve / reject actions land in Phase 1.
      </p>
    </Shell>
  );
}
