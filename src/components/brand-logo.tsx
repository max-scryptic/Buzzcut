import { cn } from "cn"

import { BEE_ANTENNAE, BEE_BARS, BEE_VIEWBOX, BEE_WINGS } from "@/lib/bee"

type BeeProps = {
  /** Body, head and antennae. */
  ink?: string
  wing?: string
  eye?: string
  className?: string
  width?: number
  height?: number
}

/** The bee on its own. Plain SVG attributes, so next/og can render it too. */
export function Bee({
  ink = "#141210",
  wing = "#ffffff",
  eye = "#ffc800",
  ...size
}: BeeProps) {
  return (
    <svg viewBox={BEE_VIEWBOX} fill="none" aria-hidden="true" {...size}>
      {BEE_WINGS.map(({ rotate, ...wingShape }) => (
        <ellipse
          key={wingShape.cx}
          {...wingShape}
          transform={`rotate(${rotate} ${wingShape.cx} ${wingShape.cy})`}
          fill={wing}
        />
      ))}
      {BEE_BARS.map((bar) => (
        <rect
          key={bar.x}
          x={bar.x}
          y={304 - bar.height / 2}
          width={40}
          height={bar.height}
          rx={20}
          fill={ink}
        />
      ))}
      <circle cx={430} cy={292} r={43} fill={ink} />
      <circle cx={444} cy={281} r={8.5} fill={eye} />
      <path d={BEE_ANTENNAE} stroke={ink} strokeWidth={13} strokeLinecap="round" />
    </svg>
  )
}

/** The app icon: the bee on its yellow tile. */
export function BrandLogo({ className }: { className?: string }) {
  return (
    <div
      className={cn(
        "flex aspect-square shrink-0 items-center justify-center rounded-[22%] bg-bee",
        className
      )}
    >
      <Bee className="w-[76%]" />
    </div>
  )
}
