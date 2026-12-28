import Image from "next/image"
import { cn } from "cn"

const ARTWORK = {
  yellow: { src: "/brand/bee-on-yellow.svg", width: 348, height: 448 },
  timeline: { src: "/brand/bee-outlined.svg", width: 374, height: 474 },
}

/** The bee, drawn for what it sits on. Decorative: the text beside it says it all. */
export function Bee({
  on = "yellow",
  preload,
  className,
}: {
  on?: keyof typeof ARTWORK
  preload?: boolean
  className?: string
}) {
  return (
    <Image
      {...ARTWORK[on]}
      alt=""
      preload={preload}
      className={cn("h-auto", className)}
    />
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
