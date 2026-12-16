# ARM Mali Bifrost support via Mesa PanVK

This branch bundles the experimental `soulexit/panvk-kirin990` **v1.3.0**
build of Mesa PanVK for ARM Mali Bifrost GPUs using the stock `mali_kbase`
kernel driver.

The PanVK release lists Mali-G52 MC2 (Helio G80 / Vivo V21s) as tested for
driver tests, Winlator rendering, and a D3D11 game. That is useful evidence
for the GPU family, but it does not prove that iDroid's `metal2vulkan-runtime`
Vulkan 1.3 floor is satisfied on every G52 device.

## Integration in this fork

1. **Bundled driver:** `scripts/fetch-panvk.sh` downloads the v1.3.0 release,
   verifies both the archive and `libvulkan_panfrost.so` SHA-256 values, and
   includes its license notices in the APK.
2. **Opt-in selection:** PanVK is tried first only when
   `files/gpu-panvk` exists in the app's private files directory. Otherwise
   the normal system-driver / Turnip selection remains in effect.
3. **Small-floor probe:** the PanVK host is launched with
   `M2V_SMALL_FLOOR=1` and is probed for app rendering. This relaxes only the
   existing small-floor requirements; it does not waive descriptor-indexing
   features or descriptor limits.
4. **Host-memory imports:** the metal2vulkan patch series permits non-coherent
   host-pointer imports for Mesa PanVK on aarch64 Android when Shared
   coherence tracking is active. The imported allocation is mapped in place
   and flushed/invalidated through the runtime's coherence tracking.
5. **Driver identity:** the Vulkan shim verifies that the selected PanVK
   library reports `VK_DRIVER_ID_MESA_PANVK`; it does not silently accept a
   vendor-driver fallback.

## Current limitation

Packaging the driver and passing the APK build do not establish that the
runtime can use it. The runtime still checks descriptor-indexing features and
large update-after-bind descriptor limits. A device that does not expose those
requirements is correctly refused; simply lowering the floor would risk
invalid descriptor accesses and GPU faults.

The bundled v1.3.0 binary's hash is verified at build time. Runtime support on
the target phone must still be confirmed by a successful GPU-host probe and
actual guest rendering.

## Building

The normal GPU build instructions are in [gpu/README.md](../../gpu/README.md).
The APK workflow invokes `scripts/fetch-panvk.sh` and passes the verified
library and notices to `scripts/build-gpu.sh driver`.
