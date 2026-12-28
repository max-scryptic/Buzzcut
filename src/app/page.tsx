import type { SoftwareApplication } from "schema-dts"

import { Bee, BrandLogo } from "@/components/brand-logo"
import { PageJsonLd } from "@/components/json-ld"
import { TimelineDemo } from "@/components/timeline-demo"
import { createMetadata, pages } from "@/lib/seo"
import { absoluteUrl, siteConfig } from "@/lib/site"
import { faqJsonLd } from "@/lib/structured-data"

export const metadata = createMetadata(pages.home)

const { name, app } = siteConfig

const removes = [
  {
    title: "Pauses",
    swatch: "bg-cut-silence",
    text: "Dead air gets shortened to a natural beat. Pick a gentle, natural or tight pace.",
  },
  {
    title: "Breaths",
    swatch: "bg-cut-breath",
    text: "It listens for the breath itself, not just the quiet, so gasps between lines go too.",
  },
  {
    title: "Filler words",
    swatch: "bg-cut-filler",
    text: "Um, uh, er and hmm come out. Words like \"so\" and \"like\" are left for you to judge.",
  },
]

const layers = [
  ["Camera, screen and mic recordings", "Cut together at the same moments"],
  ["Titles, captions and stills", "Shortened, never split"],
  ["Clips with the Music or Effects role", "Play on, uncut"],
  ["Transitions and speed changes", "Left alone, and you're told what was skipped"],
]

const install = [
  {
    title: `Move ${name} to Applications`,
    text: `Unzip the download and drag ${name} into your Applications folder.`,
  },
  {
    title: "Open it and allow it once",
    text: `macOS will say it can't check the app. Click Done, then go to System Settings > Privacy & Security, find the message about ${name} and click Open Anyway.`,
  },
  {
    title: "Restart Final Cut Pro",
    text: `Then choose Window > Extensions > ${name} to open the panel.`,
  },
  {
    title: "Drag in your synced project",
    text: "Click it once in the browser, then drag it onto the panel. A new, tightened project comes back, ready to edit.",
  },
]

const faqs = [
  {
    question: "Does it change my original project?",
    answer: `No. ${name} sends a new project back to Final Cut Pro and leaves the original as it was. Every cut in the new project is a normal edit, so you can drag an edge to bring something back.`,
  },
  {
    question: "Does my footage get uploaded?",
    answer: "No. Your video and audio stay on your Mac. The first time you use it, macOS may download Apple's speech model, which then runs on your Mac.",
  },
  {
    question: "Why does macOS warn me when I open it?",
    answer: `This is an early beta that hasn't been through Apple's notarization check yet, so macOS asks you to confirm it once. Only click Open Anyway if you downloaded ${name} from this site or its GitHub page.`,
  },
  {
    question: "Which clips does it work with?",
    answer: "Synchronized clips, multicam clips, and projects with your recordings stacked in layers. Sync your media in Final Cut Pro first, as you normally would.",
  },
  {
    question: "Will it ever get a cut wrong?",
    answer: "Sometimes. It can miss a filler word or cut a real one, so play the new project through before you export. Filler words are found in English.",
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
        <section className="bg-[linear-gradient(to_bottom,var(--bee)_calc(100%-9rem),var(--background)_calc(100%-9rem))]">
          <div className="mx-auto max-w-6xl px-5 pt-10 sm:px-8 sm:pt-16">
            <h1 className="max-w-4xl font-display text-[clamp(2.9rem,8.4vw,6.5rem)] leading-[0.94] font-extrabold tracking-[-0.035em] text-balance">
              Buzz off the pauses, breaths and ums.
            </h1>
            <div className="relative mt-7 sm:mt-9">
              <p className="max-w-xl text-lg leading-relaxed text-pretty sm:text-xl">
                {name} is a Final Cut Pro extension for talking videos. Drop in a synced
                project and it cuts the same moments from your camera, screen recording and
                mic, so everything stays in sync.
              </p>
              <div className="mt-8 flex flex-col items-start gap-3">
                <DownloadButton />
                <p className="max-w-44 text-sm sm:max-w-xs">
                  Free beta. Needs Apple silicon, macOS {app.macOS} and Final Cut Pro {app.finalCut} or later.
                </p>
              </div>
            </div>
            <div className="relative mt-10 sm:mt-14">
              <Bee
                preload
                className="absolute right-0 bottom-full mb-4 w-17 animate-[hover_4s_ease-in-out_infinite] motion-reduce:animate-none sm:right-10 sm:mb-6 sm:w-28 lg:right-16 lg:mb-9 lg:w-48 xl:right-24 xl:mb-10 xl:w-64"
              />
              <TimelineDemo />
            </div>
          </div>
        </section>

        <section className="mx-auto max-w-6xl px-5 py-20 sm:px-8 sm:py-28">
          <h2 className={heading}>It takes out the bits you&apos;d cut by hand</h2>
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
          <div className="mx-auto grid max-w-6xl gap-10 px-5 py-20 sm:px-8 sm:py-28 lg:grid-cols-[2fr_3fr] lg:gap-16">
            <div>
              <h2 className={heading}>One cut, every layer</h2>
              <p className="mt-5 text-lg leading-relaxed text-pretty text-muted-foreground">
                Sync your media first, then let {name} loose. It listens to your clearest
                recording and makes each cut across all of them.
              </p>
            </div>
            <dl className="divide-y divide-ink/15 border-y border-ink/15">
              {layers.map(([layer, result]) => (
                <div key={layer} className="grid gap-1 py-5 sm:grid-cols-2 sm:gap-6">
                  <dt className="font-semibold">{layer}</dt>
                  <dd className="text-muted-foreground">{result}</dd>
                </div>
              ))}
            </dl>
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
              Stuck?{" "}
              <a href={app.guideUrl} className="rounded-sm text-bee underline underline-offset-4 outline-none focus-visible:ring-3 focus-visible:ring-bee">
                Read the full install guide
              </a>
              .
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

        <section className="bg-bee">
          <div className="mx-auto flex max-w-6xl flex-col items-start gap-8 px-5 py-16 sm:px-8 sm:py-20 md:flex-row md:items-center md:justify-between">
            <div className="flex items-center gap-6 sm:gap-10">
              <Bee className="w-20 shrink-0 sm:w-28" />
              <h2 className={`${heading} max-w-md`}>Give your next video a buzzcut</h2>
            </div>
            <DownloadButton />
          </div>
        </section>
      </main>

      <footer className="bg-ink text-sm text-white/70">
        <div className="mx-auto flex max-w-6xl flex-col gap-6 px-5 py-10 sm:px-8 md:flex-row md:items-center md:justify-between">
          <div className="flex items-center gap-4">
            <BrandLogo className="size-10" />
            <p className="max-w-md text-pretty">
              {name} isn&apos;t affiliated with Apple. Final Cut Pro, Mac and macOS are trademarks of Apple Inc.
            </p>
          </div>
          <ul className="flex gap-6">
            <li><a href={app.repoUrl} className="rounded-sm underline-offset-4 outline-none hover:text-white hover:underline focus-visible:ring-3 focus-visible:ring-bee">GitHub</a></li>
            <li><a href={app.issuesUrl} className="rounded-sm underline-offset-4 outline-none hover:text-white hover:underline focus-visible:ring-3 focus-visible:ring-bee">Report a problem</a></li>
          </ul>
        </div>
      </footer>
    </>
  )
}
