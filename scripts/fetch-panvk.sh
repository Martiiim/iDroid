#!/bin/sh
# Fetch the Android PanVK 1.3.0 build tested on Mali-G52 / MediaTek Bifrost devices.
set -eu

VERSION=v1.3.0
ARCHIVE=panvk-g76-kirin990-1.3.0.zip
ARCHIVE_SHA256=cabffbe5d33c40dca073f288ba7310fe478d9a5bd6a91f30051b2241c12e2c60
LIB_SHA256=8faa376d5790f091ee2a855ba2e76ae41f24a52571e4259dac3304f5b42f04c4
URL="https://github.com/soulexit/panvk-kirin990/releases/download/$VERSION/$ARCHIVE"
PANVK_RAW=https://raw.githubusercontent.com/soulexit/panvk-kirin990/a59668e807fa71e9a9198f0dd7ec800f22544c60
ZENITH_RAW=https://raw.githubusercontent.com/zenithblue-oss/panvk-kbase-android/917b9b3b5ff62d7f17303c13fa9cc924c0f308a3
OUT=build/gpu/panvk
TMP="$OUT/download"

mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

command -v curl >/dev/null || { echo "fetch-panvk: curl is required" >&2; exit 1; }
command -v unzip >/dev/null || { echo "fetch-panvk: unzip is required" >&2; exit 1; }
if command -v sha256sum >/dev/null; then
    verify_sha() {
        printf '%s  %s\\n' "$1" "$2" | sha256sum -c -
    }
elif command -v shasum >/dev/null; then
    verify_sha() {
        printf '%s  %s\\n' "$1" "$2" | shasum -a 256 -c -
    }
else
    echo "fetch-panvk: sha256sum or shasum is required" >&2
    exit 1
fi

echo "Downloading PanVK $VERSION..."
curl -fL --retry 3 "$URL" -o "$TMP/$ARCHIVE"
verify_sha "$ARCHIVE_SHA256" "$TMP/$ARCHIVE"

unzip -q "$TMP/$ARCHIVE" -d "$TMP/unpacked"
LIB=$(find "$TMP/unpacked" -type f -name libvulkan_panfrost.so -print | sed -n '1p')
[ -n "$LIB" ] && [ -s "$LIB" ] || {
    echo "fetch-panvk: archive has no libvulkan_panfrost.so" >&2
    exit 1
}
verify_sha "$LIB_SHA256" "$LIB"
install -m 0644 "$LIB" "$OUT/libvulkan_panfrost.so"

# Keep the source, license and third-party notices with the binary in the APK.
curl -fL --retry 3 "$PANVK_RAW/NOTICE.md" -o "$TMP/panvk-NOTICE.md"
curl -fL --retry 3 "$PANVK_RAW/LICENSE" -o "$TMP/panvk-LICENSE"
curl -fL --retry 3 "$ZENITH_RAW/NOTICE.md" -o "$TMP/zenithblue-NOTICE.md"
for name in GPL-2.0.txt Linux-syscall-note.txt MIT.txt README.md bcn_layer-MIT.txt; do
    curl -fL --retry 3 "$ZENITH_RAW/LICENSES/$name" -o "$TMP/zenithblue-$name"
done

{
    echo "PanVK G76 Kirin990 $VERSION"
    echo "Archive SHA-256: $ARCHIVE_SHA256"
    echo "libvulkan_panfrost.so SHA-256: $LIB_SHA256"
    echo "Source: soulexit/panvk-kirin990 v1.3.0 commit a59668e807fa71e9a9198f0dd7ec800f22544c60"
    echo "Mesa a379b735aa859a628b6a88783d4eec07b22e061a; zenithblue-oss/panvk-kbase-android"
    echo "commit 917b9b3b5ff62d7f17303c13fa9cc924c0f308a3; patches 0001-0069 (tree 077c47a5c8)."
    echo
    echo "== soulexit/panvk-kirin990 NOTICE.md"
    cat "$TMP/panvk-NOTICE.md"
    echo
    echo "== soulexit/panvk-kirin990 LICENSE"
    cat "$TMP/panvk-LICENSE"
    echo
    echo "== zenithblue-oss/panvk-kbase-android NOTICE.md"
    cat "$TMP/zenithblue-NOTICE.md"
    for name in GPL-2.0.txt Linux-syscall-note.txt MIT.txt README.md bcn_layer-MIT.txt; do
        echo
        echo "== zenithblue LICENSES/$name"
        cat "$TMP/zenithblue-$name"
    done
    echo
    echo "== Mesa licensing"
    echo "Mesa-derived code retains its original licenses; see Mesa docs/license.rst"
    echo "and LICENSES/ at commit a379b735 (https://gitlab.freedesktop.org/mesa/mesa)."
} > "$OUT/NOTICE.txt"

echo "PanVK $VERSION driver and third-party notices ready in $OUT"
