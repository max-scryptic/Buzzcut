import Image from "next/image"
import { cn } from "cn"

/** The bee. Decorative by default: the name or heading beside it says it all. */
export function Mascot({
  className,
  priority,
}: {
  className?: string
  priority?: boolean
}) {
  return (
    <Image
      src="/brand/mascot.svg"
      alt=""
      width={548}
      height={456}
      preload={priority}
      className={cn("h-auto", className)}
    />
  )
}

/** The app icon: the bee's face, close up. */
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
