import Link from "next/link";
import { ReactNode } from "react";

// Phase 0: only built routes listed. More added as each Phase 1 page lands.
const NAV = [
  { href: "/", label: "Dashboard" },
  { href: "/approvals", label: "Approval queue" },
  { href: "/listings", label: "Listings" },
];

export function Shell({ title, email, children }: { title: string; email?: string; children: ReactNode }) {
  return (
    <div className="flex min-h-screen bg-[#F5F7F6] text-[#1A2420]">
      <aside className="w-60 shrink-0 border-r border-black/5 bg-white p-4">
        <div className="px-2 py-3">
          <div className="font-semibold">Digital Alamdanga</div>
          <div className="text-xs text-[#6B7A72]">Admin</div>
        </div>
        <nav className="mt-2 flex flex-col gap-1">
          {NAV.map((n) => (
            <Link
              key={n.href}
              href={n.href}
              className="rounded-lg px-3 py-2 text-sm hover:bg-[#1B7A43]/8"
            >
              {n.label}
            </Link>
          ))}
        </nav>
      </aside>
      <main className="flex-1 p-8">
        <header className="mb-6 flex items-center justify-between">
          <h1 className="text-lg font-semibold">{title}</h1>
          {email && <span className="text-xs text-[#6B7A72]">{email}</span>}
        </header>
        {children}
      </main>
    </div>
  );
}
