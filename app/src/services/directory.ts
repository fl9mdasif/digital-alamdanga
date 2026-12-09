import { supabase } from "../lib/supabase";
import type { Category, Subcategory, Area, Listing, Rental } from "../models";

export const Directory = {
  async homeCategories(): Promise<Category[]> {
    const { data, error } = await supabase
      .from("categories")
      .select("*")
      .eq("show_on_home", true)
      .order("sort_order");
    if (error) throw error;
    return data as Category[];
  },

  async categoriesBySector(sector: "govt" | "private"): Promise<Category[]> {
    const { data, error } = await supabase
      .from("categories")
      .select("*")
      .eq("sector", sector)
      .order("sort_order");
    if (error) throw error;
    return data as Category[];
  },

  async subcategories(categoryId: number): Promise<Subcategory[]> {
    const { data, error } = await supabase
      .from("subcategories")
      .select("*")
      .eq("category_id", categoryId)
      .order("sort_order");
    if (error) throw error;
    return data as Subcategory[];
  },

  async areas(): Promise<Area[]> {
    const { data, error } = await supabase.from("areas").select("*").order("sort_order");
    if (error) throw error;
    return data as Area[];
  },

  async listingsByCategory(categoryId: number): Promise<Listing[]> {
    const { data, error } = await supabase
      .from("listings")
      .select("*")
      .eq("category_id", categoryId)
      .eq("status", "approved")
      .order("name_bn");
    if (error) throw error;
    return data as Listing[];
  },

  async search(query: string): Promise<Listing[]> {
    const q = query.trim();
    if (!q) return [];
    const { data, error } = await supabase
      .from("listings")
      .select("*")
      .eq("status", "approved")
      .or(`name_bn.ilike.%${q}%,name_en.ilike.%${q}%,mobile.ilike.%${q}%`)
      .limit(50);
    if (error) throw error;
    return data as Listing[];
  },

  async addListing(input: {
    category_id: number;
    subcategory_id?: number | null;
    area_id: number;
    name_bn?: string | null;
    name_en?: string | null;
    mobile: string;
    whatsapp?: string | null;
    full_address?: string | null;
    description?: string | null;
  }): Promise<void> {
    // RLS/guard forces owner_id + source='ugc' + status='pending'.
    const { error } = await supabase.from("listings").insert(input);
    if (error) throw error;
  },

  async myListings(): Promise<Listing[]> {
    const uid = (await supabase.auth.getUser()).data.user?.id;
    if (!uid) return [];
    const { data, error } = await supabase
      .from("listings")
      .select("*")
      .eq("owner_id", uid)
      .order("created_at", { ascending: false });
    if (error) throw error;
    return data as Listing[];
  },

  async rentals(): Promise<Rental[]> {
    const { data, error } = await supabase
      .from("rentals")
      .select("*")
      .eq("status", "approved")
      .order("created_at", { ascending: false });
    if (error) throw error;
    return data as Rental[];
  },

  async reportCorrection(input: {
    listing_id: string;
    reported_field?: string | null;
    message?: string | null;
    reporter_contact?: string | null;
  }): Promise<void> {
    const { error } = await supabase
      .from("correction_reqs")
      .insert({ ...input, status: "open" });
    if (error) throw error;
  },
};
