#!/bin/sh
set -eu

APP_BUNDLE="${TARGET_BUILD_DIR}/${WRAPPER_NAME}"
APPEX_BUNDLE="${APP_BUNDLE}/Contents/PlugIns/SVGAPreviewExtension.appex"
LIBPAG_FRAMEWORK="${APPEX_BUNDLE}/Contents/Frameworks/libpag.framework"

if [ ! -d "${LIBPAG_FRAMEWORK}/Versions/A" ]; then
  exit 0
fi

# Xcode's app-extension embed copy can resolve framework symlinks into real
# directories. Restore the standard framework shape before final app signing.
rm -rf "${LIBPAG_FRAMEWORK}/Versions/Current"
ln -s A "${LIBPAG_FRAMEWORK}/Versions/Current"

for entry in Headers Modules Resources libpag; do
  rm -rf "${LIBPAG_FRAMEWORK}/${entry}"
  ln -s "Versions/Current/${entry}" "${LIBPAG_FRAMEWORK}/${entry}"
done

SIGN_IDENTITY="${EXPANDED_CODE_SIGN_IDENTITY:--}"
/usr/bin/codesign --force --sign "${SIGN_IDENTITY}" --timestamp=none --preserve-metadata=identifier,flags "${LIBPAG_FRAMEWORK}"
/usr/bin/codesign --force --sign "${SIGN_IDENTITY}" --timestamp=none --preserve-metadata=identifier,entitlements,flags "${APPEX_BUNDLE}"
