<p align="center"><img src="docs/icon.png" width="128" alt="Buzzcut app icon: a striped honeycomb cell with wings"></p>

# Buzzcut

Buzzcut is a free Final Cut Pro extension that cuts the pauses, breaths and filler words out of talking videos. It makes the same cuts on every synced layer, so your camera, screen recording and microphone stay in sync, and sends back a new project you can keep editing.

**[Download Buzzcut for Mac](https://github.com/max-scryptic/Buzzcut/releases/latest/download/Buzzcut.zip)** (beta)

Needs a Mac with Apple silicon, macOS 26.6 or later, and Final Cut Pro 13 or later.

## Install

1. Unzip the download and drag **Buzzcut** into **Applications**.
2. Open it. macOS will say it can't check the app, because this beta isn't notarized by Apple yet. Click **Done**.
3. In **System Settings > Privacy & Security**, find the message about Buzzcut and click **Open Anyway**.
4. Quit and reopen Final Cut Pro, then choose **Window > Extensions > Buzzcut**.

## Use

1. Sync your media in Final Cut Pro as usual.
2. Click the project or clip once in the browser, then drag it onto the Buzzcut panel.
3. Open the new "Tightened" project and play it through. Drag the edge of any cut to bring something back.

Your original project isn't changed, and your footage never leaves your Mac.

The [full guide](plugin/INSTALL.md) covers what happens to titles, music and transitions, what to do if something goes wrong, and how to remove it.

## What's in here

- [`plugin/`](plugin): the Mac app and Final Cut Pro extension, in Swift
- `src/`: the website, in Next.js ([notes](docs/website.md))

Found a problem? [Open an issue](https://github.com/max-scryptic/Buzzcut/issues).

Buzzcut isn't affiliated with Apple. Final Cut Pro, Mac and macOS are trademarks of Apple Inc.
