import { readFileSync } from "node:fs"
import { join } from "node:path"

/*
 * Brand artwork for next/og ImageResponse (favicon, app icons, Open Graph
 * image), read from the same files the pages use. These routes are prerendered,
 * so the files are only read during the build.
 */
const artwork = (file: "icon.svg" | "bee-on-yellow.svg") =>
  `data:image/svg+xml;base64,${readFileSync(
    join(process.cwd(), "public/brand", file),
  ).toString("base64")}`

export function BrandTile({
  size,
  radius = size * 0.22,
}: {
  size: number
  radius?: number
}) {
  return (
    // eslint-disable-next-line @next/next/no-img-element -- next/og needs a plain img
    <img
      src={artwork("icon.svg")}
      alt=""
      width={size}
      height={size}
      style={{ borderRadius: radius }}
    />
  )
}

export function BrandBee({ width }: { width: number }) {
  return (
    // eslint-disable-next-line @next/next/no-img-element -- next/og needs a plain img
    <img
      src={artwork("bee-on-yellow.svg")}
      alt=""
      width={width}
      height={Math.round((width * 448) / 348)}
    />
  )
}
