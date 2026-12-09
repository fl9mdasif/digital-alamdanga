import React, { useEffect, useState } from "react";
import {
  View,
  Text,
  ScrollView,
  StyleSheet,
  TouchableOpacity,
  TextInput,
  ActivityIndicator,
  RefreshControl,
} from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";
import { MaterialIcons } from "@expo/vector-icons";
import { colors, radius, space } from "../theme";
import { Directory } from "../services/directory";
import { categoryName, type Category } from "../models";

function hexToColor(hex: string | null, fallback = colors.primary) {
  return hex && /^#[0-9a-fA-F]{6}$/.test(hex) ? hex : fallback;
}
const iconName = (s: string | null) => (s ? s.replace(/_/g, "-") : "category");

type Tile = { label: string; icon: string; color: string; onPress: () => void };

export default function HomeScreen() {
  const [cats, setCats] = useState<Category[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [refreshing, setRefreshing] = useState(false);

  const load = async () => {
    try {
      setError(null);
      setCats(await Directory.homeCategories());
    } catch (e: any) {
      setError(String(e?.message ?? e));
    }
  };

  useEffect(() => {
    load();
  }, []);

  const onRefresh = async () => {
    setRefreshing(true);
    await load();
    setRefreshing(false);
  };

  const tiles: Tile[] = [
    { label: "সরকারি সেবা", icon: "account-balance", color: colors.primary, onPress: () => {} },
    ...(cats ?? []).map((c) => ({
      label: categoryName(c),
      icon: iconName(c.icon),
      color: hexToColor(c.color),
      onPress: () => {},
    })),
  ];

  return (
    <SafeAreaView style={styles.safe} edges={["top"]}>
      <ScrollView
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} />}
      >
        {/* Header */}
        <View style={styles.header}>
          <Text style={styles.brand}>Digital Alamdanga</Text>
          <Text style={styles.tagline}>পুরো আলমডাঙ্গা, এক প্ল্যাটফর্মে।</Text>
          <View style={styles.searchBox}>
            <MaterialIcons name="search" size={20} color={colors.muted} />
            <TextInput
              placeholder="সেবা বা প্রতিষ্ঠান খুঁজুন…"
              placeholderTextColor={colors.muted}
              style={styles.searchInput}
            />
          </View>
        </View>

        <Text style={styles.sectionTitle}>সেবাসমূহ</Text>
        {error ? (
          <Text style={styles.error}>লোড করা যায়নি: {error}</Text>
        ) : !cats ? (
          <ActivityIndicator style={{ marginVertical: 40 }} color={colors.primary} />
        ) : (
          <View style={styles.grid}>
            {tiles.map((t, i) => (
              <TouchableOpacity key={i} style={styles.tile} onPress={t.onPress}>
                <View style={[styles.iconWrap, { backgroundColor: t.color + "1F" }]}>
                  <MaterialIcons name={t.icon as any} size={26} color={t.color} />
                </View>
                <Text style={styles.tileLabel} numberOfLines={2}>
                  {t.label}
                </Text>
              </TouchableOpacity>
            ))}
          </View>
        )}

        <Text style={styles.sectionTitle}>জনপ্রিয় সেবা</Text>
        <View style={styles.hint}>
          <Text style={styles.hintText}>ডেটা যুক্ত হলে এখানে দেখা যাবে।</Text>
        </View>
        <View style={{ height: 24 }} />
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: colors.background },
  header: {
    backgroundColor: colors.primary,
    padding: space.xl,
    borderBottomLeftRadius: radius.xl,
    borderBottomRightRadius: radius.xl,
  },
  brand: { color: colors.white, fontSize: 22, fontWeight: "700" },
  tagline: { color: "#FFFFFFCC", fontSize: 13, marginTop: 2 },
  searchBox: {
    flexDirection: "row",
    alignItems: "center",
    backgroundColor: colors.white,
    borderRadius: radius.md,
    paddingHorizontal: 12,
    marginTop: space.lg,
  },
  searchInput: { flex: 1, paddingVertical: 12, marginLeft: 8, color: colors.text },
  sectionTitle: {
    fontSize: 17,
    fontWeight: "600",
    color: colors.text,
    paddingHorizontal: space.xl,
    paddingTop: space.lg,
    paddingBottom: space.md,
  },
  grid: { flexDirection: "row", flexWrap: "wrap", paddingHorizontal: space.sm },
  tile: { width: "25%", alignItems: "center", paddingVertical: space.sm },
  iconWrap: {
    width: 52,
    height: 52,
    borderRadius: 14,
    alignItems: "center",
    justifyContent: "center",
  },
  tileLabel: { fontSize: 11.5, color: colors.text, textAlign: "center", marginTop: 6, paddingHorizontal: 2 },
  hint: { marginHorizontal: space.xl, backgroundColor: colors.surface, borderRadius: radius.md, padding: space.xl },
  hintText: { color: colors.muted, fontSize: 13 },
  error: { color: colors.danger, paddingHorizontal: space.xl },
});
