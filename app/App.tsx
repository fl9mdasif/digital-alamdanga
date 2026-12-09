import React from "react";
import { View, Text, StyleSheet } from "react-native";
import { StatusBar } from "expo-status-bar";
import { SafeAreaProvider } from "react-native-safe-area-context";
import { NavigationContainer } from "@react-navigation/native";
import { createBottomTabNavigator } from "@react-navigation/bottom-tabs";
import { MaterialIcons } from "@expo/vector-icons";

import { colors } from "./src/theme";
import { isConfigured } from "./src/lib/supabase";
import HomeScreen from "./src/screens/HomeScreen";

const Tab = createBottomTabNavigator();

function Placeholder({ label }: { label: string }) {
  return (
    <View style={styles.center}>
      <Text style={{ color: colors.muted }}>{label} — শীঘ্রই আসছে</Text>
    </View>
  );
}
const SearchTab = () => <Placeholder label="সার্চ" />;
const AddTab = () => <Placeholder label="যোগ করুন" />;
const ToLetTab = () => <Placeholder label="ভাড়া" />;
const ProfileTab = () => <Placeholder label="প্রোফাইল" />;

const icons: Record<string, keyof typeof MaterialIcons.glyphMap> = {
  Home: "home",
  Search: "search",
  Add: "add-circle",
  ToLet: "apartment",
  Profile: "person",
};

export default function App() {
  if (!isConfigured) {
    return (
      <View style={styles.center}>
        <Text style={{ textAlign: "center", padding: 24 }}>
          Supabase env missing. Set EXPO_PUBLIC_SUPABASE_URL and
          EXPO_PUBLIC_SUPABASE_PUBLISHABLE_KEY in app/.env
        </Text>
      </View>
    );
  }

  return (
    <SafeAreaProvider>
      <StatusBar style="light" />
      <NavigationContainer>
        <Tab.Navigator
          screenOptions={({ route }) => ({
            headerShown: false,
            tabBarActiveTintColor: colors.primary,
            tabBarInactiveTintColor: colors.muted,
            tabBarIcon: ({ color, size }) => (
              <MaterialIcons name={icons[route.name] ?? "circle"} size={size} color={color} />
            ),
          })}
        >
          <Tab.Screen name="Home" component={HomeScreen} options={{ title: "হোম" }} />
          <Tab.Screen name="Search" component={SearchTab} options={{ title: "সার্চ" }} />
          <Tab.Screen name="Add" component={AddTab} options={{ title: "যোগ" }} />
          <Tab.Screen name="ToLet" component={ToLetTab} options={{ title: "ভাড়া" }} />
          <Tab.Screen name="Profile" component={ProfileTab} options={{ title: "প্রোফাইল" }} />
        </Tab.Navigator>
      </NavigationContainer>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  center: { flex: 1, alignItems: "center", justifyContent: "center", backgroundColor: colors.background },
});
