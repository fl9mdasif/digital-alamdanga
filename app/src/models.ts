export interface Category {
  id: number;
  sector: "govt" | "private";
  name_bn: string;
  name_en: string;
  icon: string | null;
  color: string | null;
  show_on_home: boolean;
}

export interface Subcategory {
  id: number;
  category_id: number;
  name_bn: string;
  name_en: string;
}

export interface Area {
  id: number;
  type: "municipality" | "union";
  name_bn: string;
  name_en: string;
}

export interface Listing {
  id: string;
  name_bn: string | null;
  name_en: string | null;
  mobile: string;
  whatsapp: string | null;
  full_address: string | null;
  maps_link: string | null;
  opening_hours: string | null;
  description: string | null;
  status: string | null;
  rejection_reason: string | null;
  category_id: number | null;
}

export interface Rental {
  id: string;
  type: string;
  title: string;
  rent: number | null;
  address: string | null;
  contact: string;
  description: string | null;
  photos: string[];
  status: string | null;
}

export const displayName = (x: { name_bn: string | null; name_en: string | null }) =>
  x.name_bn && x.name_bn.length > 0 ? x.name_bn : x.name_en ?? "";

export const categoryName = (c: Category) => (c.name_bn?.length ? c.name_bn : c.name_en);
