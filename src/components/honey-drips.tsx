"use client"

import { useEffect, useMemo, useRef } from "react"

// Drawing units. Wide enough that no screen sees the ends or a repeat.
const WIDTH = 5200
const HEIGHT = 200

type Drip = { x: number; half: number; length: number; delay: number; base: number }

// Seeded, so the server and the browser draw the same honey.
function pour(seed: number): Drip[] {
  let n = seed
  const random = () => (n = (n * 48271) % 2147483647) / 2147483647
  const between = (low: number, high: number) => low + random() * (high - low)
  const drips: Drip[] = []
  let x = -WIDTH / 2

  while (x < WIDTH / 2) {
    const size = random()
    const half = size < 0.5 ? between(8, 15) : size < 0.82 ? between(17, 27) : between(30, 42)
    const space = random()
    const gap = space < 0.4 ? between(14, 38) : space < 0.82 ? between(48, 100) : between(120, 200)
    const run = random()
    x += gap + half
    drips.push({
      x,
      half,
      length: Math.max(half * 0.9, 14) + run * (0.3 + 0.7 * run) * 135,
      delay: between(0, 0.5),
      base: between(5, 20),
    })
    x += half
  }
  return drips
}

/** The honey's outline once it has run `progress` of the way, from 0 to 1. */
function outline(drips: Drip[], progress: number) {
  const at = (...points: number[]) => points.map((p) => p.toFixed(1)).join(" ")
  let base = 12
  let path = `M${at(-WIDTH / 2, 0)}V${base}`

  drips.forEach((drip, i) => {
    const { x, half } = drip
    const before = drips[i - 1]
    const after = drips[i + 1]
    const reachLeft = Math.min(before ? (x - half - before.x - before.half) / 2 : 20, 58)
    const reachRight = Math.min(after ? (after.x - after.half - x - half) / 2 : 20, 58)

    const t = Math.min(Math.max((progress - drip.delay) / (1 - drip.delay), 0), 1)
    const run = drip.length * (0.14 + 0.86 * t * t * (3 - 2 * t))
    const top = Math.max(base, drip.base)
    const tip = top + run
    // Short drips sag in a soft curve; longer ones grow straight sides, then a
    // narrow neck above a round tip.
    const formed = Math.min(run / (half * 2), 1)
    const pinch = 0.24 * Math.min(Math.max((run / half - 2.4) / 4, 0), 1)
    const shoulder = top + run * 0.4
    const bulb = top + run - Math.min(half, run * 0.36)
    const neck = half * (1 - pinch)
    const side = half * (0.76 + 0.24 * formed)
    const lean = (1 - formed) * half * 0.12
    const sag = (bulb - shoulder) * 0.45
    const round = (tip - bulb) * 0.55

    path +=
      `L${at(x - half - reachLeft, base)}` +
      `C${at(x - neck - reachLeft * 0.3, base, x - neck - lean, shoulder - (shoulder - base) * 0.6, x - neck, shoulder)}` +
      `C${at(x - neck + lean, shoulder + sag, x - side - lean, bulb - sag, x - side, bulb)}` +
      `C${at(x - side + lean, bulb + round, x - half * 0.55, tip, x, tip)}` +
      `C${at(x + half * 0.55, tip, x + side - lean, bulb + round, x + side, bulb)}` +
      `C${at(x + side + lean, bulb - sag, x + neck - lean, shoulder + sag, x + neck, shoulder)}`
    base = drip.base
    path += `C${at(x + neck + lean, shoulder - (shoulder - base) * 0.6, x + neck + reachRight * 0.3, base, x + half + reachRight, base)}`
  })
  return `${path}H${WIDTH / 2}V0Z`
}

/**
 * Honey running off the bottom edge of a yellow section as the page scrolls.
 * The parent needs `relative`; `seed` picks which drips it gets.
 */
export function HoneyDrips({ seed }: { seed: number }) {
  const path = useRef<SVGPathElement>(null)
  const drips = useMemo(() => pour(seed), [seed])

  useEffect(() => {
    const element = path.current
    const svg = element?.ownerSVGElement
    if (!element || !svg) return

    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      element.setAttribute("d", outline(drips, 1))
      return
    }

    let shown = 0
    let frame = 0
    let last = 0

    // Runs from when the edge comes into view until it is high on the screen,
    // or as high as the end of the page lets it get.
    function target() {
      const view = window.innerHeight
      const top = svg!.getBoundingClientRect().top
      const fromStart = top + window.scrollY
      const start = Math.min(view * 0.95, fromStart)
      const end = Math.max(view * 0.25, fromStart - (document.documentElement.scrollHeight - view))
      return { progress: Math.min(Math.max((start - top) / Math.max(start - end, 1), 0), 1), below: top > view }
    }

    function step(now: number) {
      const { progress, below } = target()
      const elapsed = Math.min(now - last, 50)
      last = now
      // Honey is slow to follow, and never climbs back up while you can see it.
      if (below) shown = 0
      else shown += (Math.max(progress, shown) - shown) * (1 - Math.exp(-elapsed / 260))
      element!.setAttribute("d", outline(drips, shown))
      frame = !below && progress - shown > 0.002 ? requestAnimationFrame(step) : 0
    }

    function wake() {
      if (frame) return
      last = performance.now()
      frame = requestAnimationFrame(step)
    }

    wake()
    window.addEventListener("scroll", wake, { passive: true })
    window.addEventListener("resize", wake)
    return () => {
      cancelAnimationFrame(frame)
      window.removeEventListener("scroll", wake)
      window.removeEventListener("resize", wake)
    }
  }, [drips])

  return (
    <div aria-hidden="true" className="pointer-events-none absolute inset-x-0 top-full -mt-px h-28 overflow-hidden sm:h-40">
      <svg
        viewBox={`${-WIDTH / 2} 0 ${WIDTH} ${HEIGHT}`}
        className="absolute left-1/2 h-full w-auto max-w-none -translate-x-1/2 fill-bee"
      >
        <path ref={path} d={outline(drips, 0)} />
      </svg>
    </div>
  )
}
