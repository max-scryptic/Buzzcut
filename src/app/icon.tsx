import { ImageResponse } from "next/og"

import { BrandBee } from "@/lib/brand-image"
import { siteConfig } from "@/lib/site"

// Google shows a site's favicon next to its search results and wants a
// square that is a multiple of 48px; 192 also covers the web manifest.
// /favicon.ico is rewritten here in next.config.ts.
export const size = { width: 192, height: 192 }
export const contentType = "image/png"

export default function Icon() {
  // A bigger bee than the app icon has, so it still reads at 16px in a tab.
  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          background: siteConfig.colors.brand,
          borderRadius: 42,
        }}
      >
        <BrandBee width={132} />
      </div>
    ),
    size,
  )
}
