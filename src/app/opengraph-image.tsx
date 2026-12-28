import { ImageResponse } from "next/og"

import { BrandMascot } from "@/lib/brand-image"
import { shareImage } from "@/lib/seo"
import { siteConfig } from "@/lib/site"

/*
 * Default share image for every route. A route that deserves its own (a blog
 * post, a product) gets an opengraph-image.tsx in its folder, which wins over
 * this one. 1200x630 is the size every major network crops to.
 */
export const alt = shareImage.alt
export const size = { width: shareImage.width, height: shareImage.height }
export const contentType = "image/png"

export default function OpengraphImage() {
  const { colors } = siteConfig

  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          flexDirection: "column",
          justifyContent: "space-between",
          padding: 80,
          background: colors.brand,
          color: colors.primary,
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: 40, marginTop: -24 }}>
          <BrandMascot width={360} />
          <div style={{ fontSize: 150, lineHeight: 1, letterSpacing: -7 }}>
            {siteConfig.name}
          </div>
        </div>
        <div style={{ display: "flex" }}>
          <div
            style={{
              fontSize: 40,
              lineHeight: 1.35,
              color: colors.primary,
              maxWidth: 1000,
            }}
          >
            {siteConfig.description}
          </div>
        </div>
      </div>
    ),
    size,
  )
}
