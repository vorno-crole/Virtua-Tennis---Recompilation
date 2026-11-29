#!/bin/bash
# Builds the distributable macOS package: the engine (no game code) + the builder that turns
# each user's own ROMs into libvt_game.dylib. Nothing derived from the game is included.
#   vt/tools/package_macos.sh [outdir]
# Env: ARCH=x86_64|arm64 (default: this Mac), MOLTENVK_DYLIB=<path> (default: Homebrew's).
# Build dependencies (Homebrew): cmake ninja molten-vk libpng, Xcode or the Command Line Tools.
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="${1:-$ROOT/dist}"
ARCH="${ARCH:-$(uname -m)}"
BUILD="$ROOT/build-macos-$ARCH"
BREW="$(brew --prefix 2>/dev/null || echo /usr/local)"
MOLTENVK_DYLIB="${MOLTENVK_DYLIB:-$BREW/lib/libMoltenVK.dylib}"

cmake -S "$ROOT" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_OSX_ARCHITECTURES="$ARCH" -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
	-DVNBA_PRODUCT=ON -DUSE_BREAKPAD=OFF -DUSE_LUA=OFF -DUSE_LIBAO=OFF -DUSE_OPENMP=OFF \
	-DUSE_HOST_LIBZIP=OFF -DMOLTENVK_DYLIB="$MOLTENVK_DYLIB"
ninja -C "$BUILD"

PKG="$OUT/VirtuaTennis-Recomp"
APP="$PKG/VirtuaTennis-Recompiled.app"
rm -rf "$PKG"
mkdir -p "$PKG/builder" "$PKG/roms" "$PKG/data"
cp -R "$BUILD/VirtuaTennis-Recompiled.app" "$PKG/"
EXE="$APP/Contents/MacOS/VirtuaTennis-Recompiled"

# Portability: bundle every non-system library into Contents/Frameworks (rpath @loader_path/../Frameworks)
for lib in $(otool -L "$EXE" | awk 'NR>1 {print $1}' | grep -Ev '^(/System/|/usr/lib/|@)'); do
	cp "$lib" "$APP/Contents/Frameworks/"
	chmod u+w "$APP/Contents/Frameworks/$(basename "$lib")"
	install_name_tool -id "@rpath/$(basename "$lib")" "$APP/Contents/Frameworks/$(basename "$lib")"
	install_name_tool -change "$lib" "@rpath/$(basename "$lib")" "$EXE"
done
for lib in "$APP"/Contents/Frameworks/*.dylib; do	# MoltenVK too: its id still names the Homebrew path
	chmod u+w "$lib"
	install_name_tool -id "@rpath/$(basename "$lib")" "$lib"
done
BAD=$(otool -L "$EXE" "$APP"/Contents/Frameworks/*.dylib | awk '/^\t/ {print $1}' | grep -Ev '^(/System/|/usr/lib/|@)' || true)
otool -L "$EXE" | awk 'NR>1 {print "  needs " $1}'
if [ -n "$BAD" ]; then echo "ERROR: non-portable dependencies: $BAD"; exit 1; fi
strip -x "$EXE"
# the plist template holds an Xcode-only $(MACOSX_DEPLOYMENT_TARGET) that Ninja leaves unexpanded
plutil -replace LSMinimumSystemVersion -string "$(awk -F= '/^CMAKE_OSX_DEPLOYMENT_TARGET/ {print $2}' "$BUILD/CMakeCache.txt")" \
	"$APP/Contents/Info.plist"
codesign --force --deep -s - "$APP"	# ad hoc: required on Apple silicon, and after install_name_tool

cp "$ROOT/vt/builder/build_game.sh" "$PKG/"
chmod +x "$PKG/build_game.sh"
cp "$ROOT/vt/builder/seeds_vtennis.txt" "$ROOT/vt/builder/seeds_vtenis2c.txt" "$PKG/builder/"
while read -r f; do
	mkdir -p "$PKG/builder/sdk/$(dirname "$f")"
	cp "$ROOT/$f" "$PKG/builder/sdk/$f"
done < "$ROOT/vt/builder/sdk_files.txt"
cp "$ROOT/vt/docs/LEEME-macos.txt" "$ROOT/vt/docs/README-macos.txt" "$PKG/"
cp "$ROOT/LICENSE" "$PKG/LICENSE.txt"
echo "Copy vtennis.zip and/or vtenis2c.zip here / Copia aquí vtennis.zip y/o vtenis2c.zip" > "$PKG/roms/PUT_vtennis.zip_vtenis2c.zip_HERE.txt"
echo "Copy naomi.zip here (first start only) / Copia aquí naomi.zip (sólo el primer arranque)" > "$PKG/data/PUT_naomi.zip_HERE.txt"
(cd "$OUT" && rm -f "VirtuaTennis-Recomp-macos-$ARCH.zip" && ditto -c -k --keepParent VirtuaTennis-Recomp "VirtuaTennis-Recomp-macos-$ARCH.zip")
echo "Package: $OUT/VirtuaTennis-Recomp-macos-$ARCH.zip"
