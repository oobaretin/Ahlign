#!/bin/sh
# Embeds Secrets.xcconfig into the app bundle (local dev). Do not commit Secrets.xcconfig.
set -e
SECRETS="${SRCROOT}/Configuration/Secrets.xcconfig"
OUT_DIR="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"
mkdir -p "${OUT_DIR}"

API=$(awk -F= '/^INFOPLIST_KEY_ElevenLabsAPIKey/{v=$2; gsub(/^ +| +$/,"",v); print v; exit}' "${SECRETS}" 2>/dev/null || true)
VID=$(awk -F= '/^INFOPLIST_KEY_ElevenLabsVoiceID/{v=$2; gsub(/^ +| +$/,"",v); print v; exit}' "${SECRETS}" 2>/dev/null || true)

PLIST="${OUT_DIR}/ElevenLabsSecrets.plist"
cat > "${PLIST}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>ElevenLabsAPIKey</key>
	<string>${API}</string>
	<key>ElevenLabsVoiceID</key>
	<string>${VID}</string>
</dict>
</plist>
EOF