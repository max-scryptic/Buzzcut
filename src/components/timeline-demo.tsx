"use client"

import { useState } from "react"
import { cn } from "cn"

import { Bee } from "@/components/brand-logo"

/*
 * An illustration of what the app does to a synced project: the same moments
 * leave every layer at once. Widths are tenths of a second.
 */
type Kind = "talk" | "silence" | "breath" | "filler"

const SEGMENTS: { kind: Kind; length: number }[] = [
  { kind: "talk", length: 38 },
  { kind: "filler", length: 5 },
  { kind: "silence", length: 12 },
  { kind: "talk", length: 52 },
  { kind: "breath", length: 4 },
  { kind: "silence", length: 8 },
  { kind: "talk", length: 30 },
  { kind: "filler", length: 4 },
  { kind: "talk", length: 44 },
  { kind: "silence", length: 14 },
  { kind: "breath", length: 4 },
  { kind: "filler", length: 3 },
  { kind: "talk", length: 54 },
  { kind: "silence", length: 4 },
]

const TOTAL = SEGMENTS.reduce((sum, s) => sum + s.length, 0)
const KEPT = SEGMENTS.reduce((sum, s) => sum + (s.kind === "talk" ? s.length : 0), 0)
const count = (kind: Kind) => SEGMENTS.filter((s) => s.kind === kind).length
const clock = (tenths: number) =>
  `0:${String(Math.round(tenths / 10)).padStart(2, "0")}`

const LOUDNESS: Record<Kind, [number, number]> = {
  talk: [30, 66],
  silence: [4, 3],
  breath: [12, 14],
  filler: [34, 16],
}

// Whole-number arithmetic, so the server and the browser draw the same bars.
function waveform(kind: Kind, length: number, seed: number) {
  const [floor, range] = LOUDNESS[kind]
  let n = seed * 7919 + 17
  return Array.from({ length }, () => {
    n = (n * 1103 + 12345) % 65536
    return floor + (n % (range + 1))
  })
}

const FILL: Record<Exclude<Kind, "talk">, string> = {
  silence: "bg-cut-silence",
  breath: "bg-cut-breath",
  filler: "bg-cut-filler",
}

const TRACKS = [
  { name: "Face", talk: "bg-[#6b5cff]" },
  { name: "Screen", talk: "bg-[#2f7d6b]" },
  { name: "Mic", talk: "bg-white/10" },
] as const

const LEGEND = [
  { kind: "silence", label: "pauses" },
  { kind: "breath", label: "breaths" },
  { kind: "filler", label: "ums" },
] as const

export function TimelineDemo() {
  const [cut, setCut] = useState(false)

  return (
    <div className="rounded-3xl bg-ink p-4 text-white sm:p-7">
      <div className="flex flex-wrap items-center justify-between gap-x-6 gap-y-4">
        <p className="font-mono text-2xl tabular-nums sm:text-3xl" aria-live="polite">
          {cut ? (
            <>
              <span className="text-white/45 line-through decoration-2">{clock(TOTAL)}</span>{" "}
              <span className="text-bee">{clock(KEPT)}</span>
            </>
          ) : (
            clock(TOTAL)
          )}
        </p>
        <button
          type="button"
          onClick={() => setCut((was) => !was)}
          className="h-11 min-w-36 cursor-pointer rounded-full bg-bee px-6 font-semibold text-ink transition-transform outline-none hover:brightness-105 focus-visible:ring-3 focus-visible:ring-white active:scale-97 motion-reduce:transition-none"
        >
          {cut ? "Put it back" : "Buzz it"}
        </button>
      </div>

      <div className="relative mt-6 overflow-hidden">
        <div className="space-y-1.5">
          {TRACKS.map((track) => (
            <div key={track.name} className="flex items-stretch gap-3">
              <span className="flex w-12 shrink-0 items-center text-xs text-white/65 sm:w-16 sm:text-sm">
                {track.name}
              </span>
              <div className={cn("flex min-w-0 flex-1", track.name === "Mic" ? "h-20 sm:h-28" : "h-9 sm:h-12")}>
                {SEGMENTS.map((segment, i) => {
                  const removed = segment.kind !== "talk"
                  return (
                    <div
                      key={i}
                      style={{
                        width: cut && removed ? "0%" : `${((segment.length / TOTAL) * 100).toFixed(3)}%`,
                        transitionDelay: `${i * 55}ms`,
                      }}
                      className={cn(
                        "h-full shrink-0 overflow-hidden transition-[width] duration-300 ease-in motion-reduce:transition-none",
                        removed ? "" : "border-r border-ink"
                      )}
                    >
                      <div
                        className={cn(
                          "flex h-full w-full items-center",
                          track.name === "Mic" && "gap-px",
                          segment.kind === "talk"
                            ? cn("rounded-[5px]", track.talk)
                            : track.name === "Mic"
                              ? "bg-white/5"
                              : FILL[segment.kind]
                        )}
                      >
                        {track.name === "Mic" &&
                          waveform(segment.kind, Math.ceil(segment.length / 2) + 1, i + 1).map((height, bar) => (
                            <span
                              key={bar}
                              style={{ height: `${height}%` }}
                              className={cn(
                                "min-w-0 flex-1 rounded-full",
                                segment.kind === "talk" ? "bg-bee" : FILL[segment.kind]
                              )}
                            />
                          ))}
                      </div>
                    </div>
                  )
                })}
              </div>
            </div>
          ))}
        </div>
        {cut && (
          <div
            aria-hidden="true"
            className="pointer-events-none absolute inset-y-0 left-0 flex w-full animate-[bee-pass_1.1s_ease-in_forwards] items-start pt-2.5 motion-reduce:hidden"
          >
            <Bee ink="#ffc800" eye="#141210" className="w-20 sm:w-28" />
          </div>
        )}
      </div>

      <ul className="mt-5 flex flex-wrap gap-x-5 gap-y-2 text-sm text-white/75">
        {LEGEND.map(({ kind, label }) => (
          <li key={kind} className="flex items-center gap-2">
            <span className={cn("size-3 rounded-[3px]", FILL[kind])} />
            {count(kind)} {label}
          </li>
        ))}
        <li className="ml-auto text-white/55">Example project</li>
      </ul>
    </div>
  )
}
