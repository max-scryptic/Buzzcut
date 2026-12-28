# Install and use Buzzcut

Buzzcut finds the pauses, breaths and filler words in your talking videos and cuts them from every synced layer in Final Cut Pro.

## What you need

- A Mac with Apple silicon (M1 or later)
- macOS 26.6 or later
- Final Cut Pro 13 or later, in your Applications folder (tested with 13.0.1)

## Install it

1. Unzip `Buzzcut.zip` and drag **Buzzcut** into your **Applications** folder.
2. Open Buzzcut. macOS will say it can't check the app. Click **Done**, not Move to Trash.
3. Open **System Settings > Privacy & Security**, scroll down to the message about Buzzcut and click **Open Anyway**. You only do this once.
4. If Final Cut Pro is open, quit it and open it again.
5. In Final Cut Pro, choose **Window > Extensions > Buzzcut**.

Why the warning? This is an early version that hasn't been through Apple's notarization check yet. Only click Open Anyway if you downloaded Buzzcut from its own website or GitHub page.

## Use it

1. Sync your media in Final Cut Pro as usual: a synchronized clip, a multicam clip, or layers stacked in a project.
2. In the browser, click the project or clip once to select it, then drag it onto the Buzzcut panel.
3. Buzzcut listens, marks what it found and sends a new project back. If Final Cut Pro asks which library to use, choose the one you're working in.
4. Open the new project, which has "Tightened" in its name, and play it through. To bring something back, drag the edge of a cut.

Your original project isn't changed.

Too tight, or not tight enough? Change **Pace** to Gentle, Natural or Tight, then click **Send to Final Cut**.

## What happens to each layer

- Camera, screen and microphone recordings are all cut at the same moments, so they stay in sync.
- Titles, captions and stills are shortened, not split.
- Clips with the Music or Effects role carry on uncut. Set that role on background music before you start.
- Nothing is cut across a transition or a speed change. The panel tells you how many cuts it skipped.
- Buzzcut listens to the recording with the clearest voice. Mute a track in Final Cut Pro to rule it out.

## Good to know

- Your video and audio never leave your Mac. The first time you use Buzzcut, macOS may download Apple's speech model.
- This is a beta. It can miss a filler word or cut a real one, so always listen through before you export.
- Filler words are found in English.

## If something goes wrong

- **Buzzcut isn't in the Extensions menu.** Open the Buzzcut app once from Applications, then quit and reopen Final Cut Pro.
- **Dragging does nothing.** Click the clip or project once in the browser first, then drag it.
- **"Can't open" a file.** Check that the drive holding your media is connected.

## Remove it

Quit Final Cut Pro, then drag Buzzcut from Applications to the Trash.
