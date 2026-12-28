import { cn } from "cn"

/** Honey running off the bottom edge of a yellow section. The parent needs `relative`. */
export function HoneyDrips({ className }: { className?: string }) {
  return (
    <div
      aria-hidden="true"
      className={cn(
        "pointer-events-none absolute inset-x-0 top-full -mt-px h-24 origin-top animate-[ooze_6s_ease-in-out_infinite_alternate] bg-bee mask-[url(/brand/honey.svg)] mask-size-[auto_100%] mask-top mask-repeat-x motion-reduce:animate-none sm:h-44",
        className
      )}
    />
  )
}
