"use client";

import { useState, useTransition } from "react";
import { approveListing, rejectListing } from "./actions";

type Listing = {
  id: string;
  name_bn: string | null;
  name_en: string | null;
  mobile: string;
  created_at: string;
};

export function ApprovalRow({ listing }: { listing: Listing }) {
  const [pending, startTransition] = useTransition();
  const [rejecting, setRejecting] = useState(false);
  const [reason, setReason] = useState("");
  const [error, setError] = useState<string | null>(null);

  function approve() {
    setError(null);
    startTransition(async () => {
      const r = await approveListing(listing.id);
      if (r?.error) setError(r.error);
    });
  }

  function confirmReject() {
    setError(null);
    startTransition(async () => {
      const r = await rejectListing(listing.id, reason.trim());
      if (r?.error) setError(r.error);
      else setRejecting(false);
    });
  }

  return (
    <tr className="border-t border-black/5 align-top">
      <td className="p-3">{listing.name_bn || listing.name_en}</td>
      <td className="p-3">{listing.mobile}</td>
      <td className="p-3 text-[#6B7A72]">{new Date(listing.created_at).toLocaleDateString()}</td>
      <td className="p-3">
        {!rejecting ? (
          <div className="flex gap-2">
            <button
              onClick={approve}
              disabled={pending}
              className="rounded-lg bg-[#1B7A43] px-3 py-1.5 text-xs font-medium text-white hover:opacity-90 disabled:opacity-50"
            >
              Approve
            </button>
            <button
              onClick={() => setRejecting(true)}
              disabled={pending}
              className="rounded-lg border border-[#D64545] px-3 py-1.5 text-xs font-medium text-[#D64545] hover:bg-[#D64545]/5 disabled:opacity-50"
            >
              Reject
            </button>
          </div>
        ) : (
          <div className="flex items-center gap-2">
            <input
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder="Reason (shown to owner)"
              className="w-48 rounded-lg border border-black/10 px-2 py-1.5 text-xs outline-none focus:border-[#D64545]"
            />
            <button
              onClick={confirmReject}
              disabled={pending}
              className="rounded-lg bg-[#D64545] px-3 py-1.5 text-xs font-medium text-white hover:opacity-90 disabled:opacity-50"
            >
              Confirm
            </button>
            <button
              onClick={() => setRejecting(false)}
              disabled={pending}
              className="rounded-lg px-2 py-1.5 text-xs text-[#6B7A72] hover:bg-black/5"
            >
              Cancel
            </button>
          </div>
        )}
        {error && <p className="mt-1 text-xs text-[#D64545]">{error}</p>}
      </td>
    </tr>
  );
}
