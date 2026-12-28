import Image from "next/image"
import { cn } from "cn"

/** The bee, drawn for what it sits on. Decorative: the text beside it says it all. */
export function Bee({
  on = "yellow",
  className,
}: {
  on?: "yellow" | "black"
  className?: string
}) {
  return (
    <Image
      src={`/brand/bee-on-${on}.svg`}
      width={348}
      height={448}
      alt=""
      className={cn("h-auto", className)}
    />
  )
}

const WING = "M266 122C276 48 338 4 428 6C428 82 372 134 282 136Q268 134 266 122Z"
const BODY = [
  "M248.2 144.5Q256.0 140.0 263.8 144.5L347.7 192.9Q355.5 197.4 346.9 200.2L129.5 270.9Q120.9 273.7 120.9 264.7L120.9 227.0Q120.9 218.0 128.7 213.5Z",
  "M382.5 224.4Q391.1 221.6 391.1 230.6L391.1 273.6Q391.1 282.6 382.5 285.4L129.5 367.6Q120.9 370.4 120.9 361.4L120.9 318.4Q120.9 309.4 129.5 306.6Z",
  "M382.5 321.1Q391.1 318.3 391.1 327.3L391.1 365.0Q391.1 374.0 383.3 378.5L263.8 447.5Q256.0 452.0 248.2 447.5L164.3 399.1Q156.5 394.6 165.1 391.8Z",
]

/** bee-on-yellow.svg drawn inline, so its wings can beat while it buzzes. */
export function BuzzingBee({
  buzzing,
  className,
}: {
  buzzing: boolean
  className?: string
}) {
  const wing = (
    <path
      d={WING}
      className={cn(
        "origin-[270px_134px] fill-white",
        buzzing && "animate-[wing_70ms_linear_infinite_alternate] motion-reduce:animate-none"
      )}
    />
  )

  return (
    <svg viewBox="82 3.75 348 448" aria-hidden="true" className={cn("overflow-visible", className)}>
      <g className={cn(buzzing && "animate-[buzz_90ms_linear_infinite] motion-reduce:animate-none")}>
        {wing}
        <g transform="translate(512 0) scale(-1 1)">{wing}</g>
        {BODY.map((d) => (
          <path key={d} d={d} className="fill-ink" />
        ))}
      </g>
    </svg>
  )
}

/** The app icon: the bee on a yellow tile. */
export function BrandLogo({ className }: { className?: string }) {
  return (
    <Image
      src="/brand/icon.svg"
      alt=""
      width={412}
      height={412}
      className={cn("shrink-0 rounded-[22%]", className)}
    />
  )
}
