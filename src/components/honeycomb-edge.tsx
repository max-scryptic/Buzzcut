"use client"

// A client component only so the drawing is not sent twice in the page.
import { cn } from "cn"

import { seededRandom } from "@/lib/random"

// Drawing units. Wide enough that no screen sees the ends.
const WIDTH = 5200
const HEIGHT = 132
const SIDE = 32
const HALF = 28
const GAP = 3

const cell = (x: number, y: number) =>
  `M${x} ${y - SIDE + GAP}l${HALF - GAP} ${SIDE / 2 - GAP / 2}v${SIDE - GAP}l${GAP - HALF} ${SIDE / 2 - GAP / 2}l${GAP - HALF} ${GAP / 2 - SIDE / 2}v${GAP - SIDE}z`

/** Cells piled to an uneven height, with a few left empty and a few full of honey. */
function build(seed: number, honey: boolean) {
  const random = seededRandom(seed)
  const paths = { wax: "", empty: "", honey: "" }
  const columns = Math.ceil(WIDTH / (HALF * 2))
  let height = 1

  // The bottom row is whole, so the section starts with a comb edge, never a flat one.
  let edge = `M${-WIDTH / 2} ${HEIGHT + 2}V${HEIGHT - SIDE / 2 + GAP}`
  for (let i = 0; i < columns; i++) edge += `l${HALF} ${-SIDE / 2}l${HALF} ${SIDE / 2}`
  edge += `V${HEIGHT + 2}z`

  for (let i = 0; i < columns; i++) {
    const step = random()
    height = Math.min(Math.max(height + (step < 0.36 ? -1 : step > 0.66 ? 1 : 0), 0), 2)
    for (let row = 1; row <= 2; row++) {
      const x = -WIDTH / 2 + HALF + i * HALF * 2 + (row % 2) * HALF
      const y = HEIGHT - row * SIDE * 1.5
      const chance = random()
      if (row <= height) {
        if (honey && chance < 0.09) paths.honey += cell(x, y)
        else if (chance > 0.88) paths.empty += cell(x, y)
        else paths.wax += cell(x, y)
      } else if (row === height + 1 && chance < 0.13) {
        paths.empty += cell(x, y)
      }
    }
  }
  return { edge, ...paths }
}

/**
 * A beehive edge along the top of a section, in place of a straight cut. Give
 * it the section's own colour as a text colour. The section needs `relative`,
 * and the one above needs room at the bottom.
 */
export function HoneycombEdge({
  seed,
  honey = false,
  className,
}: {
  seed: number
  honey?: boolean
  className: string
}) {
  const comb = build(seed, honey)
  return (
    <div aria-hidden="true" className="pointer-events-none absolute inset-x-0 bottom-full -mb-px h-20 overflow-hidden sm:h-28">
      <svg
        viewBox={`${-WIDTH / 2} 0 ${WIDTH} ${HEIGHT}`}
        strokeWidth="3"
        strokeLinejoin="round"
        className={cn("absolute left-1/2 h-full w-auto max-w-none -translate-x-1/2 fill-current stroke-current", className)}
      >
        <path d={comb.edge} />
        <path d={comb.wax} />
        <path d={comb.empty} className="fill-none" />
        {honey && <path d={comb.honey} className="fill-bee stroke-bee" />}
      </svg>
    </div>
  )
}
