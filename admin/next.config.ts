import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Admin dashboard is fully dynamic (auth + live data), so cacheComponents is off.
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
