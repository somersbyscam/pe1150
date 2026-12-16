<div align="center">
  <img src="images/logo.svg" width="600" alt="synonim">
</div>  

# synonim  
A reconstruction of **Minecraft - Pocket Edition 1.1.5.0** in Nim

---

- [Platforms](#platforms)
- [Screenshots](#screenshots)
- [Build](#build)
- [Playing](#playing)
- [Profiles](#profiles)
- [Differences](#differences)
- [References](#references)
- [Debug](#debug)
- [License](#license)

## Platforms
- Windows 7-11 
- Linux glibc/musl
- Android 2.3+

## Screenshots
<img src="images/screenshot1.png" width="256" alt="screenshot1">
<img src="images/screenshot2.png" width="256" alt="screenshot2">
<img src="images/screenshot3.png" width="256" alt="screenshot3">

<img src="images/screenshot4.png" width="256" alt="screenshot4">
<img src="images/screenshot5.png" width="256" alt="screenshot5">
<img src="images/screenshot6.png" width="256" alt="screenshot6">
    
## Build  
**You will need an original 1.1.5.0 APK** ( `841010500` / `842010500` / `871010500` / `872010500` )
### Needed (in `PATH`)  
- Python 3.10+
- Nim 2.4+
- JDK 17+ (for Android build support)  

### Usage
| Build host | Script | Can build |
|---|---|---|
| Windows x64 | `.\build.ps1` | Windows, Android |
| Linux x64 | `./build.sh` | Linux, Windows, Android |
```powershell
.\build.ps1 -a original.apk -p win-x64
```
```bash
./build.sh -a original.apk -p android-armv8
```
```
-a, --apk       > original 1.1.5.0 APK
-o, --output    > release output directory
                  default > build/<platform>
-p, --platform  > build platform
    --package   > android package id
                  default > from apk
    --minsdk    > minimum android api
                  default > 23 (9 for armv5/v6)
    --targetsdk > target android api
                  default > 35 (24 for min 9-13, 27 for 14+)
-?, -h, --help  > get help
```

### Build targets
**Desktop:**  
| Platform | Target | Compiler or ABI |
|---|---|---|
| `win-x64` | 64-bit Windows | MinGW-w64 x86-64 |
| `win-x86` | 32-bit Windows | MinGW-w64 i686 |
| `linux-x64` | Linux x86-64 | `x86_64-linux-gnu-gcc` |
| `linux-x86` | Linux i686 | `i686-linux-gnu-gcc` |
| `linux-armv8` | Linux AArch64 | `aarch64-linux-gnu-gcc` |
| `linux-armv7` | Linux ARMv7 | `arm-linux-gnueabihf-gcc` |
| `linux-armv6` | Linux ARMv6 | `arm-linux-gnueabi-gcc` |
| `linux-armv5` | Linux ARMv5TE | `arm-linux-gnueabi-gcc` |
| `linux-x64-musl` | Linux (musl) x86-64 | `x86_64-linux-gnu-gcc` + alpine musl sysroot |
| `linux-x86-musl` | Linux (musl) i686 | `i686-linux-gnu-gcc` + alpine musl sysroot |
| `linux-armv8-musl` | Linux (musl) AArch64 | `aarch64-linux-gnu-gcc` + alpine musl sysroot |
| `linux-armv7-musl` | Linux (musl) ARMv7 | `arm-linux-gnueabihf-gcc` + alpine musl sysroot |
| `linux-armv6-musl` | Linux (musl) ARMv6K | `arm-linux-gnueabihf-gcc` + alpine musl sysroot |

**Android:**
| Platform | APK library directory | Native toolchain | Default min / target API |
|---|---|---|---|
| `android-x64` | `lib/x86_64` | NDK r27c, Clang | 23 / 35 |
| `android-x86` | `lib/x86` | NDK r27c, Clang | 23 / 35 |
| `android-armv8` | `lib/arm64-v8a` | NDK r27c, Clang | 23 / 35 |
| `android-armv7` | `lib/armeabi-v7a` | NDK r27c, Clang | 23 / 35 |
| `android-armv6` | `lib/armeabi` | NDK r14b / r16b, GCC 4.9, ARMv6 | 9 / 24 |
| `android-armv5` | `lib/armeabi` | NDK r14b / r16b, GCC 4.9, ARMv5TE | 9 / 24 |

### Directories
The first build downloads pinned archives over HTTPS and verifies SHA256

| Purpose | Windows | Linux |
|---|---|---|
| Shared downloads and toolchains | `%LOCALAPPDATA%\mcpe\` | `$XDG_CACHE_HOME/mcpe/` or `~/.cache/mcpe/` |
| Project tools and staging | `%TEMP%\synonim\` | `/var/tmp/synonim/` |
| Compiler output and signing key | `%LOCALAPPDATA%\synonim\cache\` | `$XDG_CACHE_HOME/synonim/` or `~/.cache/synonim/` |
| Finished builds | `build\<platform>\` | `build/<platform>/` |

For offline builds keep both caches and the project tools  
Maintainers can refresh the Debian and Alpine package pins with `tools/update.py`

## Playing
### Artifacts
No game assets, icons or data are included in this repository  
Everything is extracted locally from your own original 1.1.5.0 APK  
**Desktop release:**
```
build/<platform>/
- Minecraft.exe > Windows binary
- Minecraft     > Linux binary
- assets/       > icons and labels (from the APK)
- data/         > game files (from the APK)
```
**Android release:**
```
- Minecraft.apk > The game
```

### Windows
Launch `Minecraft.exe` normally for a standalone window    
The client uses Win32, a desktop OpenGL driver and a compatibility layer for the game's OpenGL ES rendering calls  
Install a working graphics driver if initialization fails  
The build host needs the newer tools listed above even when the target is an older machine  

### Linux
The client uses SDL2 2.0.22 or later, EGL, OpenGL ES, OpenSSL 3 and zlib  
These are runtime dependencies. A cross build's temporary SDK does not install libraries on the target computer  
```bash
chmod +x Minecraft
./Minecraft
./Minecraft --wayland
./Minecraft --x11
```  
The client prefers Wayland where available and can fall back to X11   
Use a backend flag to test a specific path  
Install Zenity for desktop file dialogs  

### Android
Build the APK for your architecture  
The game requires OpenGL ES 2.0 or later  
Install `Minecraft.apk` on the device  
You can also install it over USB with ADB from the release directory:  
```bash
adb install -r Minecraft.apk
```
Launch **Minecraft PE** (The first launch takes longer while the game unpacks its assets into internal storage)

## Profiles
Desktop profiles live outside the installation. Both Windows architectures share one profile for the current account  
Linux uses an absolute `XDG_DATA_HOME` if set  
| Platform | Profile |
|---|---|
| Windows | `%APPDATA%\MinecraftPE\` |
| Linux | `$XDG_DATA_HOME/MinecraftPE/` or `~/.local/share/MinecraftPE/` |
| Android, Application | `<app files directory>/profile/` |
| Android, External | `/storage/emulated/0/` |

| Path | Contents |
|---|---|
| `games/com.mojang/minecraftWorlds/` | One directory per world, including `level.dat` and the world database |
| `games/com.mojang/minecraftpe/options.txt` | Video, input, gameplay and other options |
| `games/com.mojang/minecraftpe/local_achievements.txt` | Local achievement progress and explored biome names |

### Importing content
| Input | Result |
|---|---|
| `.mcworld` | Installs a world into its own directory |
| `.mcpack` | Installs a resource, behavior or skin pack according to its manifest |
| `.mcaddon` | Scans the archive for supported packs and nested content |
| `.mctemplate` | Installs a world template |
| `options.txt` | Desktop settings import with a backup of the previous file |

### Desktop file handling
Open a supported file with the game, drag it into the running window or pass the path on the command line  
Repeat `-i` or `--import` for multiple inputs  
```bash
./Minecraft --import "$HOME/Downloads/world.mcworld"
./Minecraft -i ./behavior.mcpack -i ./resources.mcpack
./Minecraft --install-desktop
```

## Differences
### Removed
| Original feature | Behavior in synonim |
|---|---|
| Xbox Live sign-in, identity and social UI | Local profile and player name. No Xbox Live |
| Friends tab | Replaced by **Multiplayer**, with LAN sessions and manually configured servers |
| Realms | No Realms. World creation goes to the local flow only |
| Store, Marketplace and purchase flows | Store entry points, currency and purchase prompts are removed |
| Xbox achievements | Replaced by a local achievement system ported from Java Edition 1.8.8 |
| Profile links and information | Feedback Website, Patch Notes, Attribution controls and the old Build are hidden |
| Service telemetry | The original service upload path is excluded |
| Online content and music downloaders | The old service download paths are not implemented |

### Own code
- Native launchers 
- Graphics and audio integration 
- File import 
- Local progress 
- Storage selection 
- Android background multiplayer support
- Sound layer
- Optimizations

### Achievements
The **Achievements** screen uses the 34-goal local achievement tree from the Java Edition 1.8 era, adapted to Pocket Edition items, events and menus

### Input
- Desktop text editing handles UTF-8 caret movement, deletion, clipboard input and numeric fields
- The desktop clients add native windows, fullscreen switching, file dialogs, file drops, command-line imports and file associations
- Toasts that adapt to text

## References
| Source or reference | Contribution |
|---|---|
| Pocket Edition 1.1.5.0 `x86` | Reference for interoperability and reconstruction |
| Pocket Edition 1.1.5.0 `ARMv7` | Companion Android reference and comparison input |
| Windows 10 Edition 1.1.500.0 | Desktop presentation, menu placement, scaling, input behavior and the reference layout for the desktop data directory |
| Windows 10 Edition 1.2.1354.0 | Later reference for the third-person left arm pose |
| Java Edition 1.8 | Tree layout, prerequisites, goals and interaction model for the local achievement replacement |
| Pocket Edition dev build | Debug menu, Coordinates |
| Android sound banks and FMOD behavior | Reference for decoding and mixing |

## Debug
If you found a bug please open an issue in [work items](https://gitlab.com/badinteger/synonim/-/work_items)

### Desktop logging
Start the game from terminal with `--debug` flag to mirror diagnostics to a terminal and a timestamped log beside the executable  
The log name is `HH-MM-SS_DD-MM-YYYY.log`. The executable directory must be writable for file logging  

### Android logging
Enable USB debugging, authorize the computer and confirm the device appears in `adb devices`  
To watch startup, rendering and game events live, run  
```bash
adb logcat -s synonim MinecraftPE AndroidRuntime libc DEBUG libEGL EGL_emulation
```
To capture recent messages after a failure, run
```bash
adb logcat -d -s synonim MinecraftPE AndroidRuntime libc DEBUG libEGL EGL_emulation > android.log
```

## License
[MIT License](LICENSE)

> [!WARNING]
> **DISCLAIMER**  
>
> **synonim** is not affiliated or associated with Minecraft, Mojang AB, or Microsoft.  
>
> THIS IS NOT AN OFFICIAL MINECRAFT PRODUCT  
> AND IS NOT APPROVED BY OR ASSOCIATED WITH MOJANG OR MICROSOFT
