VIRTUA TENNIS - RECOMP for macOS (Intel)  (Made by Pocket_lucho with Claude)
============================================================================

Static recompilation of Virtua Tennis (1999) and Virtua Tennis 2 (2001), Sega NAOMI.
If you want to support me: https://buymeacoffee.com/pocket_lucho

REQUIREMENTS
- An Intel Mac. Tested on macOS 15 (Sequoia). Apple silicon Macs are not supported yet.
- Apple's free Command Line Tools, used once by build_game.sh to compile the game code.
  If you don't have them, open Terminal and run:   xcode-select --install
  (if you already have Xcode, nothing more is needed)

SETUP
1. Extract the zip, for example to your Games or Applications folder.
2. This app is not notarized by Apple, so macOS blocks it after a download. Open Terminal,
   type the following (with a space at the end), drag the VirtuaTennis-Recomp folder onto the
   Terminal window and press Enter:
       xattr -dr com.apple.quarantine
3. Copy your romsets to the "roms" folder: vtennis.zip (Virtua Tennis) and/or
   vtenis2c.zip (Virtua Tennis 2).
4. Copy the NAOMI BIOS naomi.zip to the "data" folder (only needed the first time each
   game and region starts).
5. In Terminal, go to the folder (type "cd ", drag the folder in, press Enter) and run ONCE:
       ./build_game.sh
   It generates the game code from YOUR ROMs and compiles it into libvt_game.dylib
   (about 3 minutes on an 8-core Intel Mac, longer on older ones). A game window opens
   and closes by itself while each game is decoded: that is normal.
   If you add the other game later, run ./build_game.sh again.
6. To play, double-click VirtuaTennis-Recompiled.app, choose a game and press PLAY.

Keep the app, libvt_game.dylib and the roms and data folders together in this folder:
the game looks for them next to the app.

CONTROLLERS
- Left stick or D-pad: move. Both work at the same time.
- Touchpad click (PlayStation controllers) or the P key: pause / resume.
- Create / Share / Back button or the Tab key: settings menu.
- Buttons can be changed in Settings > Controls.

This package contains nothing from the games: no ROM, BIOS, graphics, sound or code.
libvt_game.dylib and data/*_boot_*.state are generated from your files: do not share them.

OPTIONS (Tab key or the menu)
- Video: "Widescreen 16:9" (real 16:9 camera, 4:3 scoreboard and menus),
  "Antialiasing (FXAA)", Internal Resolution (supersampling). The game uses OpenGL by
  default; Vulkan (through MoltenVK) can be chosen but has not been tested on macOS.
- General: Region (Japan, USA, Export, Korea). naomi.zip is needed the first time a region
  is used.
- Menu: Reset, Cheats ("Rival can't score" makes it easy to clear the Arcade mode on
  Normal without losing a game and without continues, which unlocks Master / King;
  "Start every game at 40").
- Network: online play with GGPO (experimental). Both players need the same version, the
  same romset and the same widescreen setting.

TROUBLESHOOTING
- "VirtuaTennis-Recompiled.app cannot be opened" or "Apple cannot check it": do step 2.
- "Game code module not found" or "Run the builder": run ./build_game.sh.
- "No C++ compiler found": run xcode-select --install, then ./build_game.sh again.
- After updating to a new version: run ./build_game.sh again.
- Boot problems: delete data/*_boot_*.state (recreated with naomi.zip).
- To see the log, start the game from Terminal inside this folder:
      ./VirtuaTennis-Recompiled.app/Contents/MacOS/VirtuaTennis-Recompiled

GPL v2 license (based on Flycast). Source code:
https://github.com/PocketLucho/Virtua-Tennis---Recompilation
