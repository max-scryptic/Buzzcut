#!/bin/zsh
# Makes the public download: dist/Buzzcut.zip, holding the app and the install guide.
# The app is signed anonymously ("ad hoc"), so no developer name or email is inside it.
# With a Developer ID, sign with that and notarize instead; the "Open Anyway" step then goes away.
set -e
cd "${0:a:h}"
xcodegen generate --quiet
rm -rf .build-release dist
xcodebuild -project Buzzcut.xcodeproj -scheme Buzzcut -configuration Release -derivedDataPath .build-release \
  CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  DEPLOYMENT_POSTPROCESSING=YES STRIP_INSTALLED_PRODUCT=YES STRIP_STYLE=debugging GCC_GENERATE_DEBUGGING_SYMBOLS=NO build -quiet
app=.build-release/Build/Products/Release/Buzzcut.app
codesign --verify --deep --strict "$app"
codesign -dvv "$app" 2>&1 | grep -q "Signature=adhoc" || { echo "Not anonymous: check the signature."; exit 1 }
if grep -rqaE "$HOME|$(git config user.email || echo no-email-set)" "$app"; then echo "Personal details found in the app. Stopping."; exit 1; fi
mkdir -p dist/Buzzcut
ditto "$app" dist/Buzzcut/Buzzcut.app
cp INSTALL.md "dist/Buzzcut/How to install.txt"
(cd dist && ditto -c -k --norsrc --keepParent Buzzcut Buzzcut.zip)
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$PWD/$app" 2>/dev/null || true
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$PWD/dist/Buzzcut/Buzzcut.app" 2>/dev/null || true
echo "Made $PWD/dist/Buzzcut.zip"; shasum -a 256 dist/Buzzcut.zip
