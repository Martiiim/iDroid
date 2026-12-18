#!/bin/sh
# Fetch the current universal PanVK build, including the Bifrost v6/v7 descriptor-indexing work.
set -eu

VERSION=panvk-kbase-v26.3.1
ASSET=libvulkan_panfrost-android-aarch64.so
LIB_SHA256=62c2b3f98ca987d5ab50b6f01e2d2c1c5b3ee995fe93666aa5da9415f65c3348
URL="https://github.com/zenithblue-oss/panvk-kbase-android/releases/download/$VERSION/$ASSET"
ZENITH_RAW=https://raw.githubusercontent.com/zenithblue-oss/panvk-kbase-android/3c82008657f3edd44cc5fbed4c2f80f8a29c90fc
OUT=build/gpu/panvk
TMP="$OUT/download"

mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

command -v curl >/dev/null || { echo "fetch-panvk: curl is required" >&2; exit 1; }
if command -v sha256sum >/dev/null; then
    verify_sha() {
        printf '%s  %s\n' "$1" "$2" | sha256sum -c -
    }
elif command -v shasum >/dev/null; then
    verify_sha() {
        printf '%s  %s\n' "$1" "$2" | shasum -a 256 -c -
    }
else
    echo "fetch-panvk: sha256sum or shasum is required" >&2
    exit 1
fi

echo "Downloading PanVK $VERSION..."
curl -fL --retry 3 "$URL" -o "$TMP/$ASSET"
verify_sha "$LIB_SHA256" "$TMP/$ASSET"
install -m 0644 "$TMP/$ASSET" "$OUT/libvulkan_panfrost.so"

# Keep the source, license and third-party notices with the binary in the APK.
curl -fL --retry 3 "$ZENITH_RAW/NOTICE.md" -o "$TMP/panvk-NOTICE.md"
for name in GPL-2.0.txt Linux-syscall-note.txt MIT.txt README.md bcn_layer-MIT.txt; do
    curl -fL --retry 3 "$ZENITH_RAW/LICENSES/$name" -o "$TMP/panvk-$name"
done

{
    echo "PanVK-kbase $VERSION"
    echo "libvulkan_panfrost-android-aarch64.so SHA-256: $LIB_SHA256"
    echo "Source: zenithblue-oss/panvk-kbase-android tag $VERSION"
    echo "Repository tag commit: 3c82008657f3edd44cc5fbed4c2f80f8a29c90fc"
    echo "Mesa: 26.3.0-devel git-795ca7ff3e, patch level p0175, Android arm64 build 122i."
    echo "Universal mali_kbase driver: Bifrost v6/v7 and Valhall v9/v10-v14; Android API 29+."
    echo "Mali-G52 r1 MC2 PanProbe v7J evidence: descriptor_model PASS; DXVK hard requirements 56/56."
    echo
    echo "== zenithblue-oss/panvk-kbase-android NOTICE.md"
    cat "$TMP/panvk-NOTICE.md"
    for name in GPL-2.0.txt Linux-syscall-note.txt MIT.txt README.md bcn_layer-MIT.txt; do
        echo
        echo "== LICENSES/$name"
        cat "$TMP/panvk-$name"
    done
    echo
    echo "== Mesa licensing"
    echo "Mesa-derived driver code retains upstream Mesa licensing; the source tree is not vendored here."
    echo "See Mesa LICENSES/ at git-795ca7ff3e and the repository NOTICE.md above."
} > "$OUT/NOTICE.txt"

echo "PanVK $VERSION driver and third-party notices ready in $OUT"
