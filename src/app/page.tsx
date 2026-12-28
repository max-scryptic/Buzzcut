import type { SoftwareApplication } from "schema-dts"

import { HoneyDrips } from "@/components/honey-drips"
import { HoneycombEdge } from "@/components/honeycomb-edge"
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
    answer: "Apple hasn't checked this beta yet. Only allow a copy you got from this site.",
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

      <main>
        <section className="relative bg-bee">
          <div className="mx-auto max-w-6xl px-5 pt-8 pb-10 sm:px-8 sm:pb-14 md:pt-12">
            <TimelineDemo>
              <div className="flex flex-col items-start">
                <h1 className="max-w-[7.6em] font-display text-[clamp(2.9rem,12vw,4.5rem)] leading-[0.94] font-extrabold tracking-[-0.035em] text-balance md:text-[min(7vw,5.9rem)]">
                  Buzz off the pauses, breaths and ums.
                </h1>
                <p className="mt-5 mb-6 max-w-xl text-lg leading-relaxed text-pretty lg:text-xl">
                  {name} is a Final Cut Pro extension that cuts them from every synced layer at
                  once, so your whole project stays in sync.
                </p>
                <DownloadButton />
                <p className="mt-3 text-sm">
                  Requires Apple silicon, <span className="whitespace-nowrap">macOS {app.macOS}+,</span>{" "}
                  <span className="whitespace-nowrap">Final Cut Pro {app.finalCut}+</span>
                </p>
              </div>
            </TimelineDemo>
          </div>
          <HoneyDrips seed={270} />
        </section>

        <section className="mx-auto max-w-6xl px-5 pt-36 pb-14 sm:px-8 sm:pt-52 sm:pb-20">
          <h2 className={heading}>It cuts what you&apos;d cut by hand</h2>
          <dl className="mt-9 grid gap-10 md:grid-cols-3">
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

        <section id="install" className="relative bg-ink text-white">
          <HoneycombEdge className="text-ink" />
          <div className="mx-auto max-w-6xl px-5 py-14 sm:px-8 sm:py-20">
            <h2 className={heading}>Up and buzzing in four steps</h2>
            <ol className="mt-9 grid gap-x-12 gap-y-10 md:grid-cols-2">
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
          </div>
        </section>

        <section id="questions" className="relative">
          <HoneycombEdge className="text-background" />
          <div className="mx-auto max-w-3xl px-5 py-14 sm:px-8 sm:py-20">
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
          </div>
        </section>

        <section className="relative bg-bee">
          <HoneycombEdge className="text-bee" />
          <div className="mx-auto flex max-w-6xl flex-col items-start gap-8 px-5 py-14 sm:px-8 sm:py-16 md:flex-row md:items-center md:justify-between">
            <h2 className={`${heading} max-w-md`}>Give your next video a buzzcut</h2>
            <DownloadButton />
          </div>
          <HoneyDrips seed={492} />
        </section>
      </main>

      {/* The shadow covers the part of a pixel that can be left under the footer. */}
      <footer className="overflow-hidden bg-ink px-3 pt-36 shadow-[0_2px_0_var(--color-ink)] sm:px-5 sm:pt-52">
        {/* The box hugs the sides of the letters and stops halfway down, so the page ends mid-word. */}
        <svg viewBox="6.9 0 369.6 34" aria-hidden="true" className="block w-full overflow-hidden fill-bee font-display text-[100px] font-extrabold tracking-[-0.035em]">
          <text y="66.2">{name}</text>
        </svg>
      </footer>
    </>
  )
}
