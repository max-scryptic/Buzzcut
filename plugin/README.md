# Breathless

Finds empty space, breaths and filler words, highlights them, cuts them from every synced layer, and sends a new project to Final Cut Pro. Everything runs on this Mac.

## Use it
1. In Final Cut, sync your media as usual, as a synced clip, a multicam clip, or layers stacked in a project.
2. Choose Window > Extensions > Breathless.
3. In the browser, click the **project** (or synced clip) once, then drag it onto the panel.
4. If Final Cut asks which library to import into, choose the one you're working in.
5. Open the new "– Tightened" project. Drag any cut's edge to bring something back.

## What happens to each layer
- Video and audio recordings are cut together at the same moments.
- Titles, captions and stills are shortened, not split.
- Clips with the Music or Effects role carry on uncut. Set that role on background music before using Breathless.
- Nothing is cut across a transition or a speed change on any layer. The panel says how many cuts were skipped.
- Cuts are found using the recording with the clearest voice. Mute a track in Final Cut to rule it out.

## Build
Needs Xcode, XcodeGen and Final Cut Pro in /Applications.

    xcodegen generate
    xcodebuild -scheme Breathless -configuration Release -derivedDataPath .build-app build
    ditto .build-app/Build/Products/Release/Breathless.app /Applications/Breathless.app

Tests: `cd Core && swift test`. Command line: `swift run breathless clip.mp4 -o out.fcpxml`.

- `Core`: detection, and reading and cutting Final Cut projects
- `Shared`: the screen used by both the app and the panel
- `App`, `Panel`: the Mac app and the Final Cut extension inside it

The panel links to the ProExtension frameworks inside Final Cut itself. To give the app to other people, switch to Apple's Workflow Extension SDK, sign with a Developer ID and have it notarized.
