# Mtool-for-Android

Standalone APK that attaches to `com.gameparadiso.milkchoco` and applies hacks. No GameGuardian required.

## How it works

- Java floating menu sends commands via JNI to native code
- Native code communicates with a `memhelper` child process (ptrace + process_vm_readv) to read/write game memory
- Hack loop runs every 20ms, applying all toggle states in real time

## Build

```bash
./scripts/build-apk.sh
```

Output:
- `dist/Mtool.apk` — no autoclicker
- `dist/mtool_clicker.apk` — with autoclicker

The build also creates a GitHub release (tag `YYYY/MM/DD`) automatically when `gh` is authenticated.

## Install

```bash
adb install -r dist/Mtool.apk
```

## Project structure

- `app/src/main/java/com/mtool/app/` — Java sources (MemOps, FloatingMenuService, etc.)
- `app/src/main/native/` — C sources (bridge.c, hacks.c, memops.c, memhelper.c)
- `app/src/main/res/` — Resources (strings, theme, icon)
- `scripts/build-apk.sh` — Build script
- `dist/Mtool.apk` — Output APK