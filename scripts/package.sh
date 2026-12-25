#!/bin/bash
# Makes the disk image, the zip and their checksums in dist/.
source "$(dirname "$0")/common.sh"

bash scripts/build.sh
rm -rf dist build/dmg
mkdir -p dist build/dmg
cp -R "build/$APP_NAME.app" build/dmg/
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname "$APP_NAME" -srcfolder build/dmg -ov -format UDZO "dist/$APP_NAME-$VERSION.dmg"
ditto -c -k --keepParent "build/$APP_NAME.app" "dist/$APP_NAME-$VERSION.zip"
(cd dist && shasum -a 256 "$APP_NAME-$VERSION.dmg" "$APP_NAME-$VERSION.zip" > SHA256SUMS)
echo "Packaged dist/$APP_NAME-$VERSION"
