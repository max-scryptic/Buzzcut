import { Bee } from "@/components/brand-logo"
import { siteConfig } from "@/lib/site"

/*
 * The brand tile for next/og ImageResponse (favicon, app icons, Open Graph
 * image). Satori only understands inline styles and flexbox, so this mirrors
 * BrandLogo without Tailwind.
 */
export function BrandTile({
  size,
  radius = size * 0.22,
}: {
  size: number
  radius?: number
}) {
  const width = Math.round(size * 0.76)

  return (
    <div
      style={{
        width: size,
        height: size,
        borderRadius: radius,
        background: siteConfig.colors.brand,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
      }}
    >
      <Bee width={width} height={Math.round((width * 350) / 420)} />
    </div>
  )
}
