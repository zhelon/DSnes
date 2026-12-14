#!/bin/sh
# Builds the app-store APK (IzzyOnDroid): arm64 only, without the in-app
# updater or the permission to install APKs. Same version and signature as
# the GitHub APK, so either one updates the other.
#
#   tool/build_store_apk.sh DSnes-vX.Y.Z-arm64-v8a.apk
#
# Attach it to the GitHub release next to DSnes-vX.Y.Z.apk. Upload the
# universal APK first: the in-app updater takes a release's first .apk.
set -eu

out=${1:?output apk}
flutter build apk --release --target-platform android-arm64 \
  --dart-define=DSNES_NO_UPDATER=true --android-project-arg noUpdater=true
"$(dirname "$0")/sign_release.sh" build/app/outputs/flutter-apk/app-release.apk "$out"
