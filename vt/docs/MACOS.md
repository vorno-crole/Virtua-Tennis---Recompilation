# macOS port

Status: **playable on Intel Macs.** Both games build, boot and play. Apple silicon is not supported yet (see
[Apple silicon](#apple-silicon)).

The port follows the Linux build: Flycast already supports macOS, so the work was the product-specific layer
(folders, game module, builder, packaging) plus three input fixes found while play testing. Windows and Linux
behaviour is unchanged except for the shared fixes listed under [Shared changes](#shared-changes).

## Tested on

| | |
|---|---|
| Mac | Intel Core i7-9700K (8 cores), AMD Radeon RX 6600 XT, 60 Hz display |
| macOS | 15.4 (Sequoia), macOS SDK 15.4, Apple clang 17 |
| Renderer | OpenGL 4.1 (the default on macOS) |
| Controller | DualSense over Bluetooth (SDL) |

Results:

* Engine build from clean: a few minutes with Ninja.
* `build_game.sh` for both games with no boot snapshot: about 3 minutes in total. That is about 1.5 minutes to boot
  the BIOS on Flycast's x86-64 dynarec and decode both programs, and about 2 minutes to compile the 48 units on
  8 cores with Apple clang. The module is an 80 MB x86-64 `libvt_game.dylib`.
* Play: both games start from the launcher, BIOS-free after the first start. Matches play with sound, with the
  D-pad and the left stick, and the touchpad click pauses and resumes.

Not tested yet: the hot-plug fix (built, not yet played), Vulkan through MoltenVK,
launching the .app from Finder after a download (quarantine), a long session for frame pacing, online play.

## Building

Dependencies (Homebrew): `cmake ninja molten-vk libpng`, plus Xcode or the Command Line Tools.

```bash
git clone --recursive https://github.com/PocketLucho/Virtua-Tennis---Recompilation
cd Virtua-Tennis---Recompilation
vt/tools/package_macos.sh            # -> dist/VirtuaTennis-Recomp-macos-x86_64.zip
```

`package_macos.sh` mirrors `package_linux.sh`. It configures `build-macos-<arch>` with the product options,
builds the `.app` and copies every non-system library into `Contents/Frameworks` with an `@rpath` install name.
Today that is MoltenVK and libpng. The script fails if anything still points outside the system. The `.app`
is then ad hoc signed, and the builder files and readmes are copied next to it. `ARCH` and `MOLTENVK_DYLIB`
override the defaults.

**The script deletes its output folder first.** When testing in a package folder that already holds a built
module, boot snapshots and settings, package into a separate folder and copy only the `.app` across.

CMake 4 needs `-DCMAKE_POLICY_VERSION_MINIMUM=3.5` (some submodules declare older minimums); the script passes it.

## Package layout

```
VirtuaTennis-Recomp/
  VirtuaTennis-Recompiled.app     engine (no game code)
  libvt_game.dylib                built by build_game.sh from the user's ROMs
  build_game.sh, builder/         builder (seeds + SDK headers)
  roms/                           vtennis.zip, vtenis2c.zip
  data/                           naomi.zip, boot snapshots, vt_games.txt
  emu.cfg, mappings/              settings (created when first saved)
  README-macos.txt, LEEME-macos.txt
```

Like the Windows and Linux packages, everything sits next to the program. Here that means the folder holding the
`.app`, not `Contents/MacOS`. Flycast's own macOS build uses `~/Library/Application Support/Flycast` instead;
the product build skips that.

## How it works on macOS

| Area | Linux | macOS |
|---|---|---|
| Settings and data folders | folder of `/proc/self/exe` | folder holding the `.app` (`osx-main.mm`) |
| Game module path | `exeDir()` via `/proc/self/exe` | `_NSGetExecutablePath` + `realpath`, up to the folder holding the `.app` (`aot_module.cpp`) |
| Game module name | `libvt_game.so` | `libvt_game.dylib` (`aot_dll_api.h`) |
| Builder compiler | g++ / clang++, or a downloaded Zig | Apple clang from the Command Line Tools; no Zig fallback |
| Module link | `-shared -Wl,-Bsymbolic -Wl,--no-undefined` | `-dynamiclib -Wl,-undefined,error`, then `strip -x` |
| Engine run by the builder | `./VirtuaTennis-Recompiled` | `./VirtuaTennis-Recompiled.app/Contents/MacOS/VirtuaTennis-Recompiled` |
| Renderer | OpenGL / Vulkan | OpenGL 4.1 by default; Vulkan via the bundled MoltenVK |

Two things needed no change. The AOT executor tracks writes to code pages with a software hook
(`aot_ram_write_hook`), not `mprotect` and faults. The builder's BIOS run uses Flycast's x86-64 dynarec, which
already runs on macOS.

### CMake with Ninja

Upstream Flycast builds macOS with the Xcode generator. Two settings broke Ninja:

* SDL enables the OBJC language only in its own directory, so generation failed with
  `CMAKE_OBJC_COMPILE_OBJECT` missing. The top level now enables OBJC and OBJCXX for non-Xcode generators.
* `ZLIB_LIBRARY` was forced to `-lz` for Xcode's multi-SDK builds, and Ninja took it for a file. It is now set
  only for the Xcode generator.

The plist template's `$(MACOSX_DEPLOYMENT_TARGET)` is an Xcode variable that Ninja leaves as-is, so
`package_macos.sh` writes the real value into `LSMinimumSystemVersion`. The product build also sets its own
bundle name and identifier.

## Controllers

Changes from play testing:

* **Left stick moves the player.** The arcade default mapping sends the left stick to the analog axes, but Virtua
  Tennis reads a digital 8-way joystick, so only the D-pad worked. In the product build the arcade default maps
  the left stick to the joystick directions, pressed past 50 % deflection.
* **Pause.** Flycast's pause (`EMU_BTN_PAUSE`, shows a pause icon) had no default binding. The product build
  binds it to the touchpad click (PlayStation controllers) and the P key. Start is left alone because the
  arcade game needs it.
* **Stick drift no longer cancels the D-pad** (shared fix). Each axis event wrote both of its digital keys, so a
  resting stick released a direction held on the D-pad. Axis-driven digital keys now change only when they
  cross the threshold (`axisDigitalState`).
* **Hot-plug keeps the arcade layout** (shared fix). A controller connected during a game got the Dreamcast
  default (`getDefaultMapping`), so after a reconnect the stick and pause stopped working. It now gets the arcade
  layout during arcade games, the same as at game start.

These defaults apply only to controllers without a saved mapping in `mappings/`.

## Shared changes

These files are built on every platform; rebuild and test Windows and Linux before merging:

| File | Change | Effect on Windows / Linux |
|---|---|---|
| `core/input/gamepad_device.cpp/.h` | axis→digital keys act on threshold crossings only | fixes D-pad + stick drift (any input device) |
| `core/sdl/sdl_gamepad.cpp` | hot-plugged SDL controllers get the arcade default in arcade games | fixes reconnect; product stick/pause defaults (Linux, and Windows where SDL handles the controller) |
| `core/input/keyboard_device.h` | P → pause (product build) | new default key |
| `core/hw/sh4/aot/aot_executor.cpp` | `__rdtsc` behind `AOT_TSC()` (profiling only) | none on x86-64 |
| `vt/builder/build_game.sh` | Darwin branches; `stat -c` → `wc -c`, `nproc` → `getconf _NPROCESSORS_ONLN` | same results with portable commands |
| `CMakeLists.txt` | Apple-only blocks | none |

## Distribution

The `.app` is ad hoc signed, not notarized. A downloaded zip is quarantined. Gatekeeper then refuses the app, and
App Translocation would run it from a random read-only path, where it couldn't find `roms/` or the module. The
readmes tell users to remove the quarantine from the folder (`xattr -dr com.apple.quarantine`). A Developer ID
signature and notarization would remove that step.

`libvt_game.dylib` is built on the user's Mac, so it is never quarantined.

The macOS package is not built by `.github/workflows/release.yml` yet. A `macos-13` (Intel) runner job calling
`vt/tools/package_macos.sh` would add it.

## Apple silicon

Likely to work, not done yet:

* The generated game code is plain C++ from Flycast's IR and has no architecture-specific code.
  The only x86 intrinsic in the AOT executor (`__rdtsc`, profiling) has an arm64 version.
* Flycast's arm64 dynarec supports macOS (`MAP_JIT`), and the builder needs it for the first BIOS boot.
* Needed: an arm64 or universal libpng (Homebrew on Intel installs x86-64 only; upstream uses a static universal
  build, `shell/apple/libpng-flycast.rb`), then `ARCH=arm64 vt/tools/package_macos.sh` and a test on an M-series
  Mac. `build_game.sh` already accepts arm64. Apple's linker signs arm64 output ad hoc automatically, which arm64
  requires.
* Rosetta 2 might run the Intel package as it is; untested.
