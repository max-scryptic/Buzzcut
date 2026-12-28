import type { SoftwareApplication } from "schema-dts"

import { Bee } from "@/components/brand-logo"
import { HoneyDrips } from "@/components/honey-drips"
import { PageJsonLd } from "@/components/json-ld"
import { TimelineDemo } from "@/components/timeline-demo"
import { createMetadata, pages } from "@/lib/seo"
import { absoluteUrl, siteConfig } from "@/lib/site"
import { faqJsonLd } from "@/lib/structured-data"

export const metadata = createMetadata(pages.home)

const { name, app } = siteConfig

const removes = [
  { title: "Pauses", swatch: "bg-cut-silence", text: "Shortened to a natural beat." },
  { title: "Breaths", swatch: "bg-cut-breath", text: "The gasps between lines." },
  { title: "Filler words", swatch: "bg-cut-filler", text: "Um, uh, er and hmm." },
]

const steps = [
  {
    title: "Sync your media",
    text: "A synced clip, a multicam clip or stacked layers.",
    picture: <SyncPicture />,
  },
  {
    title: `Drop it into ${name}`,
    text: "It listens, then marks what to cut.",
    picture: <MarkPicture />,
  },
  {
    title: "Every layer is cut together",
    text: "Same points, all the way down the stack.",
    picture: <CutPicture />,
  },
]

const install = [
  { title: "Move it to Applications", text: `Unzip the download and drag ${name} in.` },
  {
    title: "Allow it once",
    text: "Open it and click Done. Then go to System Settings > Privacy & Security and click Open Anyway.",
  },
  { title: "Restart Final Cut Pro", text: `Choose Window > Extensions > ${name}.` },
  { title: "Drag in your synced project", text: "Click it once first, then drag. A tightened copy comes back." },
]

const faqs = [
  {
    question: "Does it change my original project?",
    answer: "No. You get a new project, and every cut in it is a normal edit you can undo.",
  },
  {
    question: "Does my footage get uploaded?",
    answer: "No. Your video and audio stay on your Mac.",
  },
  {
    question: "Why does macOS warn me when I open it?",
    answer: "Apple hasn't checked this beta yet. Only allow a copy you got from this site or our GitHub.",
  },
  {
    question: "Which clips does it work with?",
    answer: "Synchronized clips, multicam clips and stacked layers.",
  },
  {
    question: "Will it ever get a cut wrong?",
    answer: "Sometimes, so play it through before you export. Filler words are English only.",
  },
]

const softwareJsonLd: SoftwareApplication = {
  "@type": "SoftwareApplication",
  "@id": absoluteUrl("/#app"),
  name,
  description: siteConfig.description,
  applicationCategory: "MultimediaApplication",
  operatingSystem: `macOS ${app.macOS} or later`,
  softwareVersion: app.version,
  downloadUrl: app.downloadUrl,
  offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
}

/* Three stacked layers: lined up at a sync point, marked, then cut together. */
const ROWS = [
  { y: 0, fill: "fill-[#6b5cff]" },
  { y: 34, fill: "fill-[#2f7d6b]" },
  { y: 68, fill: "fill-bee" },
]
const picture = "h-auto w-full max-w-72"

function SyncPicture() {
  const spans = [[44, 196], [0, 214], [22, 190]]
  return (
    <svg viewBox="0 0 240 96" className={picture} aria-hidden="true">
      {ROWS.map((row, i) => (
        <rect key={row.y} x={spans[i][0]} y={row.y} width={spans[i][1]} height="28" rx="5" className={row.fill} />
      ))}
      <path d="M92 0V96" strokeWidth="3" strokeDasharray="6 5" className="stroke-ink" />
    </svg>
  )
}

function MarkPicture() {
  return (
    <svg viewBox="0 0 240 96" className={picture} aria-hidden="true">
      {ROWS.map((row) => (
        <g key={row.y}>
          <rect y={row.y} width="240" height="28" rx="5" className={row.fill} />
          <path d={`M62 ${row.y}h26v28h-26z`} className="fill-cut-silence" />
          <path d={`M160 ${row.y}h18v28h-18z`} className="fill-cut-filler" />
        </g>
      ))}
    </svg>
  )
}

function CutPicture() {
  return (
    <svg viewBox="0 0 240 96" className={picture} aria-hidden="true">
      {ROWS.map((row) =>
        [[0, 60], [64, 70], [138, 60]].map(([x, width]) => (
          <rect key={`${row.y}-${x}`} x={x} y={row.y} width={width} height="28" rx="5" className={row.fill} />
        ))
      )}
    </svg>
  )
}

const focusRing =
  "outline-none focus-visible:ring-3 focus-visible:ring-ink focus-visible:ring-offset-2 focus-visible:ring-offset-bee"

function DownloadIcon() {
  return (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" className="size-5" aria-hidden="true">
      <path d="M12 4v11m0 0 5-5m-5 5-5-5M5 20h14" />
    </svg>
  )
}

function DownloadButton() {
  return (
    <a
      href={app.downloadUrl}
      className={`inline-flex h-14 items-center gap-3 rounded-full bg-ink px-7 text-lg font-semibold text-white transition-transform hover:-translate-y-0.5 active:translate-y-0 motion-reduce:transition-none ${focusRing}`}
    >
      <DownloadIcon />
      Download for Mac
    </a>
  )
}

const heading = "font-display text-4xl font-extrabold tracking-tight text-balance sm:text-5xl"

export default function Home() {
  return (
    <>
      <PageJsonLd page={pages.home} nodes={[softwareJsonLd, faqJsonLd(pages.home, faqs)]} />

      <div className="-mb-px bg-bee pb-px">
        <header className="mx-auto flex max-w-6xl items-center justify-between gap-4 px-5 py-5 sm:px-8">
          <a href="#top" className={`flex items-center gap-2.5 rounded-md ${focusRing}`}>
            <Bee className="w-8" />
            <span className="font-display text-2xl font-extrabold tracking-tight">{name}</span>
          </a>
          <nav aria-label="Main" className="flex items-center gap-5 text-sm font-medium sm:gap-7 sm:text-base">
            <a href="#install" className={`rounded-sm underline-offset-4 hover:underline ${focusRing}`}>Install</a>
            <a href="#questions" className={`rounded-sm underline-offset-4 hover:underline ${focusRing}`}>Questions</a>
            <a href={app.repoUrl} className={`hidden rounded-sm underline-offset-4 hover:underline sm:block ${focusRing}`}>GitHub</a>
          </nav>
        </header>
      </div>

      <main id="top">
        <section className="relative bg-bee">
          <div className="mx-auto max-w-6xl px-5 pt-10 pb-8 sm:px-8 sm:pt-16 sm:pb-12">
            <h1 className="max-w-4xl font-display text-[clamp(2.9rem,8.4vw,6.5rem)] leading-[0.94] font-extrabold tracking-[-0.035em] text-balance">
              Buzz off the pauses, breaths and ums.
            </h1>
            <div className="relative mt-7 sm:mt-9">
              <p className="max-w-xl text-lg leading-relaxed text-pretty sm:text-xl">
                {name} is a Final Cut Pro extension that cuts them from every synced layer at
                once, so your whole project stays in sync.
              </p>
              <div className="mt-8 flex flex-col items-start gap-3">
                <DownloadButton />
                <p className="max-w-44 text-sm sm:max-w-none">
                  Apple silicon, <span className="whitespace-nowrap">macOS {app.macOS}+,</span>{" "}
                  <span className="whitespace-nowrap">Final Cut Pro {app.finalCut}+</span>
                </p>
              </div>
            </div>
            <div className="mt-10 sm:mt-14">
              <TimelineDemo />
            </div>
          </div>
          <HoneyDrips />
        </section>

        <section className="mx-auto max-w-6xl px-5 pt-36 pb-20 sm:px-8 sm:pt-60 sm:pb-28">
          <h2 className={heading}>It cuts what you&apos;d cut by hand</h2>
          <dl className="mt-12 grid gap-10 md:grid-cols-3">
            {removes.map((item) => (
              <div key={item.title}>
                <dt className="font-display text-2xl font-bold">
                  <span className={`mb-5 block h-3 w-full rounded-full ${item.swatch}`} />
                  {item.title}
                </dt>
                <dd className="mt-2 leading-relaxed text-pretty text-muted-foreground">{item.text}</dd>
              </div>
            ))}
          </dl>
        </section>

        <section className="bg-muted">
          <div className="mx-auto max-w-6xl px-5 py-20 sm:px-8 sm:py-28">
            <h2 className={heading}>One cut, every layer</h2>
            <ol className="mt-12 grid gap-12 md:grid-cols-3 md:gap-10">
              {steps.map((step) => (
                <li key={step.title}>
                  {step.picture}
                  <h3 className="mt-6 font-display text-2xl font-bold">{step.title}</h3>
                  <p className="mt-2 leading-relaxed text-pretty text-muted-foreground">{step.text}</p>
                </li>
              ))}
            </ol>
            <p className="mt-12 text-pretty text-muted-foreground">
              Titles are shortened, never split. Clips with the Music or Effects role play on.
            </p>
          </div>
        </section>

        <section id="install" className="bg-ink text-white">
          <div className="mx-auto max-w-6xl px-5 py-20 sm:px-8 sm:py-28">
            <h2 className={heading}>Up and buzzing in four steps</h2>
            <ol className="mt-12 grid gap-x-12 gap-y-10 md:grid-cols-2">
              {install.map((step, i) => (
                <li key={step.title} className="flex gap-5">
                  <span className="flex size-11 shrink-0 items-center justify-center rounded-full bg-bee font-display text-xl font-extrabold text-ink" aria-hidden="true">
                    {i + 1}
                  </span>
                  <div>
                    <h3 className="font-display text-xl font-bold">{step.title}</h3>
                    <p className="mt-2 leading-relaxed text-pretty text-white/75">{step.text}</p>
                  </div>
                </li>
              ))}
            </ol>
            <p className="mt-12 text-white/75">
              Stuck? The full guide is in your download.
            </p>
          </div>
        </section>

        <section id="questions" className="mx-auto max-w-3xl px-5 py-20 sm:px-8 sm:py-28">
          <h2 className={heading}>Questions</h2>
          <div className="mt-10 divide-y divide-ink/15 border-y border-ink/15">
            {faqs.map((faq) => (
              <details key={faq.question} className="group">
                <summary className="flex cursor-pointer list-none items-center justify-between gap-6 rounded-sm py-5 text-lg font-semibold outline-none focus-visible:ring-3 focus-visible:ring-bee [&::-webkit-details-marker]:hidden">
                  {faq.question}
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" className="size-5 shrink-0 transition-transform group-open:rotate-45 motion-reduce:transition-none" aria-hidden="true">
                    <path d="M12 5v14M5 12h14" />
                  </svg>
                </summary>
                <p className="pb-6 leading-relaxed text-pretty text-muted-foreground">{faq.answer}</p>
              </details>
            ))}
          </div>
        </section>

        <section className="relative bg-bee">
          <div className="mx-auto flex max-w-6xl flex-col items-start gap-8 px-5 py-16 sm:px-8 sm:py-20 md:flex-row md:items-center md:justify-between">
            <h2 className={`${heading} max-w-md`}>Give your next video a buzzcut</h2>
            <DownloadButton />
          </div>
          <HoneyDrips />
        </section>
      </main>

      <footer className="overflow-hidden bg-ink px-5 pt-40 pb-8 text-white/70 sm:px-8 sm:pt-64 sm:pb-12">
        <ul className="mx-auto flex max-w-[110rem] gap-6">
          <li><a href={app.repoUrl} className="rounded-sm underline-offset-4 outline-none hover:text-white hover:underline focus-visible:ring-3 focus-visible:ring-bee">GitHub</a></li>
          <li><a href={app.issuesUrl} className="rounded-sm underline-offset-4 outline-none hover:text-white hover:underline focus-visible:ring-3 focus-visible:ring-bee">Report a problem</a></li>
        </ul>
        <div aria-hidden="true" className="@container mx-auto mt-10 max-w-[110rem] sm:mt-14">
          <p className="flex items-baseline justify-between font-display text-[19.6cqw] leading-[0.75] font-extrabold tracking-[-0.04em] text-bee uppercase">
            {name}
            <Bee on="black" className="w-[0.66em]" />
          </p>
        </div>
      </footer>
    </>
  )
}
