import { cn } from "cn"

// Drawing units. Wide enough that no screen sees the ends.
const WIDTH = 5264
const HALF = 28
const RISE = 16

const line = `M${-WIDTH / 2} ${RISE + 2}v-2${`l${HALF} ${-RISE}l${HALF} ${RISE}`.repeat(WIDTH / (HALF * 2))}v2z`

/**
 * The top edge of a row of honeycomb, in place of a straight cut. Give it the
 * section's own colour as a text colour. The section needs `relative`.
 */
export function HoneycombEdge({ className }: { className: string }) {
  return (
    <div
      aria-hidden="true"
      className={cn("pointer-events-none absolute inset-x-0 bottom-full -mb-px h-3 overflow-hidden sm:h-4", className)}
    >
      <svg
        viewBox={`${-WIDTH / 2} 0 ${WIDTH} ${RISE + 2}`}
        className="absolute left-1/2 h-full w-auto max-w-none -translate-x-1/2 fill-current"
      >
        <path d={line} />
      </svg>
    </div>
  )
}
