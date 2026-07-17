#!/bin/zsh
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /path/to/bundle" >&2
  exit 2
fi

BUNDLE_PATH="$1"
if [[ ! -d "$BUNDLE_PATH" ]]; then
  echo "Signature validation failed: bundle does not exist: $BUNDLE_PATH" >&2
  exit 1
fi

codesign --verify --deep --strict --verbose=2 "$BUNDLE_PATH"
SIGNATURE_DETAILS="$(codesign -dvvv "$BUNDLE_PATH" 2>&1)"

# Quick Look may temporarily load an ad-hoc build, but macOS can filter it out
# after login or reboot because it has no stable signing team identity.
if [[ "$SIGNATURE_DETAILS" == *"Signature=adhoc"* ||
      "$SIGNATURE_DETAILS" == *"TeamIdentifier=not set"* ]]; then
  echo "Signature validation failed: ad-hoc bundles are not valid Quick Look release artifacts." >&2
  exit 1
fi

TEAM_IDENTIFIER="$(print -r -- "$SIGNATURE_DETAILS" | sed -n 's/^TeamIdentifier=//p' | head -1)"
if [[ -z "$TEAM_IDENTIFIER" ]]; then
  echo "Signature validation failed: no TeamIdentifier was found." >&2
  exit 1
fi

echo "Validated signed bundle: $BUNDLE_PATH (TeamIdentifier=$TEAM_IDENTIFIER)"
