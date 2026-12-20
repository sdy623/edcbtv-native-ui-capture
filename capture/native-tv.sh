#!/usr/bin/env bash
set -euo pipefail

upstream="$1"
out="$2"
script_dir="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/edcbtv.XXXXXXXX")"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
device=
cleanup() {
    # The simulator is reserved by this job. Never shut down other devices.
    if [[ -n "$device" ]]; then xcrun simctl shutdown "$device" >/dev/null 2>&1 || true; fi
}
trap cleanup EXIT

export TZ=Asia/Tokyo
cd "$upstream"
{
    printf 'EDCBTV: '; git rev-parse HEAD
    git submodule status ThirdParty/libaribcaption
    sw_vers
    xcodebuild -version
    xcrun --sdk appletvsimulator --show-sdk-version
} | tee "$out/build-receipt.txt"
test "$(git rev-parse HEAD)" = ddca6369437bb00cad2c6f1bfa72003d80fc208b
test "$(git -C ThirdParty/libaribcaption rev-parse HEAD)" = 4a4ef0899cd077bb2de5f79b29ea18a0dc055a49
test -f EDCBTV/EDCBTV.xcodeproj/project.xcproj
test "$(xcrun --sdk appletvsimulator --show-sdk-version)" = 27.2
cp LICENSE THIRD_PARTY_NOTICES.md "$out/"
cp -R EDCBTV ThirdParty "$work/"
python3 "$script_dir/prepare.py" "$work"

device="$(xcrun simctl list devices available -j |
    jq -er '.devices["com.apple.CoreSimulator.SimRuntime.tvOS-27-2"]
           | map(select((.isAvailable == true) and (.name | contains("(at 1080p)"))))
           | first.udid // error("tvOS 27.2 Apple TV 1080p is not installed")')"
printf 'Capture target: tvOS 27.2, 1080p (%s)\n' "$device" >> "$out/build-receipt.txt"
xcrun simctl boot "$device"
cd "$work/EDCBTV"
if ! xcodebuild -project EDCBTV.xcodeproj -scheme EDCBTV -configuration Debug \
    -destination 'generic/platform=tvOS Simulator' -derivedDataPath "$work/build" \
    -resultBundlePath "$work/build-result.xcresult" -jobs 3 \
    CODE_SIGNING_ALLOWED=NO build > "$work/build.log" 2>&1; then
    tail -n 120 "$work/build.log" | tee "$out/build-error-tail.txt"
    exit 1
fi
grep 'BUILD SUCCEEDED' "$work/build.log" | tee -a "$out/build-receipt.txt"

app="$work/build/Build/Products/Debug-appletvsimulator/EDCBTV.app"
bundle="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$app"
container="$(xcrun simctl get_app_container "$device" "$bundle" data)"
for scene in setup channels guide; do
    marker="$container/tmp/capture-ready"
    printf '\nCapturing screen %s\n' "$scene" | tee -a "$out/build-receipt.txt"
    SIMCTL_CHILD_EDCB_NATIVE_CAPTURE="$scene" xcrun simctl launch "$device" "$bundle"
    for _ in {1..50}; do
        [[ -f "$marker" && "$(cat "$marker")" == "$scene" ]] && break
        sleep 0.25
    done
    if [[ ! -f "$marker" || "$(cat "$marker")" != "$scene" ]]; then
        echo "Native view did not become ready: $scene" | tee -a "$out/build-receipt.txt"
        exit 1
    fi
    # Allow the native launch animation and the guide's scroll-to-now to settle.
    sleep 2
    xcrun simctl io "$device" screenshot "$work/$scene.png"
    dims="$(sips -g pixelWidth -g pixelHeight "$work/$scene.png")"
    grep -Eq 'pixelWidth: 1920$' <<< "$dims"
    grep -Eq 'pixelHeight: 1080$' <<< "$dims"
    bytes="$(wc -c < "$work/$scene.png")"
    if [[ "$bytes" -gt 6000000 ]]; then
        echo "Capture too large: $scene ($bytes bytes); upload omitted." | tee -a "$out/build-receipt.txt"
        exit 1
    fi
    mv "$work/$scene.png" "$out/"
    xcrun simctl terminate "$device" "$bundle"
done
for pair in 'setup channels' 'channels guide' 'setup guide'; do
    read -r first second <<< "$pair"
    if cmp -s "$out/$first.png" "$out/$second.png"; then
        echo "Unexpected identical captures: $first / $second" | tee -a "$out/build-receipt.txt"
        exit 1
    fi
done
bytes="$(wc -c "$out/"*.png | awk 'END {print $1}')"
printf '\n3 distinct 1920×1080 PNG files (%s bytes), synthetic EPG only.\n' "$bytes" >> "$out/build-receipt.txt"
