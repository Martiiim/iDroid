#!/bin/sh
# Fetch faux123's universal PanVK v2.0.0 build. FauxVkDB includes a Mali-G52 r1 MC2
# benchmark for this exact package; it is not a guarantee of metal2vulkan compatibility.
set -eu

VERSION=v2.0.0
ARCHIVE=panvk_faux123_universal_v2.0.0.adpkg.zip
ARCHIVE_SHA256=8f22191c20683d75e83bcd975a9263e1d24467a8ae8cc29df7d6b946ef425f1b
LIB_SHA256=31fdc15e5a8becd21e813bcd363eec4fcb50efc7f9df957149b696e72a6b15ba
URL="https://github.com/faux123/panvk-faux123-driver-rg556/releases/download/$VERSION/$ARCHIVE"
LICENSE_URL="https://raw.githubusercontent.com/faux123/panvk-faux123-driver-rg556/v2.0.0/LICENSE"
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

echo "Downloading faux123 PanVK $VERSION..."
curl -fL --retry 3 "$URL" -o "$TMP/$ARCHIVE"
verify_sha "$ARCHIVE_SHA256" "$TMP/$ARCHIVE"

unzip -q "$TMP/$ARCHIVE" -d "$TMP/unpacked"
LIB=$(find "$TMP/unpacked" -type f -name libvulkan_panfrost.so -print | sed -n '1p')
[ -n "$LIB" ] && [ -s "$LIB" ] || {
    echo "fetch-panvk: package has no libvulkan_panfrost.so" >&2
    find "$TMP/unpacked" -maxdepth 3 -type f -print >&2
    exit 1
}
verify_sha "$LIB_SHA256" "$LIB"
install -m 0644 "$LIB" "$OUT/libvulkan_panfrost.so"

META=$(find "$TMP/unpacked" -type f -name meta.json -print | sed -n '1p')
if [ -n "$META" ]; then
    install -m 0644 "$META" "$OUT/meta.json"
fi
curl -fL --retry 3 "$LICENSE_URL" -o "$TMP/LICENSE"

{
    echo "faux123 universal PanVK $VERSION"
    echo "Package SHA-256: $ARCHIVE_SHA256"
    echo "libvulkan_panfrost.so SHA-256: $LIB_SHA256"
    echo "Release: https://github.com/faux123/panvk-faux123-driver-rg556/releases/tag/$VERSION"
    echo "Mesa 26.3.0-devel commit 5a07217f; Android kbase patches v0.1.0-rc4 (5b87b74)."
    echo "FauxVkDB includes a Mali-G52 r1 MC2 benchmark for this package."
    echo
    echo "== faux123 LICENSE"
    cat "$TMP/LICENSE"
    echo
    echo "== Mesa licensing"
    echo "Mesa-derived code retains upstream copyright and license notices."
    echo "See https://gitlab.freedesktop.org/mesa/mesa and docs/license.rst."
    if [ -n "$META" ]; then
        echo
        echo "== package meta.json"
        cat "$META"
    fi
} > "$OUT/NOTICE.txt"

echo "faux123 PanVK $VERSION driver and notices ready in $OUT"
