# Buzzcut

Finds empty space, breaths and filler words, highlights them, cuts them from every synced layer, and sends a new project to Final Cut Pro. Everything runs on this Mac.

[INSTALL.md](INSTALL.md) covers installing it, using it and what happens to each layer.

## Build
Needs Xcode, XcodeGen and Final Cut Pro in /Applications.

    xcodegen generate
    xcodebuild -scheme Buzzcut -configuration Release -derivedDataPath .build-app build
    ditto .build-app/Build/Products/Release/Buzzcut.app /Applications/Buzzcut.app

Tests: `cd Core && swift test`. Command line: `swift run buzzcut clip.mp4 -o out.fcpxml`.

- `Core`: detection, and reading and cutting Final Cut projects
- `Shared`: the screen used by both the app and the panel
- `App`, `Panel`: the Mac app and the Final Cut extension inside it

The project signs with its own Apple Development team. To build it yourself, set `DEVELOPMENT_TEAM` in `project.yml` to yours.

The panel links to the ProExtension frameworks inside Final Cut itself, so Final Cut has to be in /Applications.

## Make the public download

    ./release.sh

This makes `dist/Buzzcut.zip`, with the app and the install guide inside. The app is signed anonymously, and the script stops if it finds the builder's home folder or email address in it. Publish it with:

    gh release create v0.1.1 dist/Buzzcut.zip --title "Buzzcut 0.1.1"

The website always links to the newest release, so keep the file name `Buzzcut.zip`. With a paid Apple Developer account, sign with a Developer ID and notarize it, and people won't need the "Open Anyway" step.
