-- Digital Alamdanga — areas seed (municipality + 15 unions). Safe to re-run.
-- Spellings verified 2026-12-09; two flagged for local confirmation (editable from admin):
--   চিৎলা (Banglapedia: চৈথালা), খাসকররা (Banglapedia: খাসকড়া)

insert into areas (type, name_bn, name_en, sort_order) values
  ('municipality', 'আলমডাঙ্গা পৌরসভা', 'Alamdanga Municipality', 0),
  ('union', 'আইলহাঁস',      'Ailhash',     1),
  ('union', 'বেলগাছি',       'Belgachi',    2),
  ('union', 'বরাদি',         'Baradi',      3),
  ('union', 'ভাঙ্গাবাড়ীয়া', 'Bhangbaria',  4),
  ('union', 'চিৎলা',         'Chitla',      5),
  ('union', 'ডাউকি',         'Dauki',       6),
  ('union', 'গাংনী',         'Gangni',      7),
  ('union', 'হারদি',         'Hardi',       8),
  ('union', 'জামজামি',       'Jamjami',     9),
  ('union', 'জেহালা',        'Jehala',      10),
  ('union', 'কালিদাসপুর',    'Kalidashpur', 11),
  ('union', 'খাদিমপুর',      'Khadimpur',   12),
  ('union', 'খাসকররা',       'Khashkorara', 13),
  ('union', 'কুমারী',        'Kumari',      14),
  ('union', 'নাগদহ',         'Nagdah',      15)
on conflict (type, name_en) do nothing;
