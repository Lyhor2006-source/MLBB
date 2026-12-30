# PoseidonMod — Reconstructed Source Project

Reconstructed Objective-C++ / Metal / IL2CPP source project recovered from `D:\ZettaMlbb\original_ipa\ZETT.ipa` (`Payload/legendsiosp.app/Frameworks/libswiftCompatibility56.dylib`, embedded `__TEXT.__payload`, arm64, `2,139` functions, `23` ObjC classes, `1,599` selectors).

## Layout
- `Makefile`, `control`, `PoseidonMod.plist`: Theos arm64 dylib build configuration (`-std=c++17 -fobjc-arc`).
- `include/PoseidonConfig.h`: Feature gate flags, verified `2.2.38.12581` IL2CPP field offsets (`ShowEntity`, `ShowPlayer`, `LogicFighter`), and full persistent user/hero-profile configuration (`Poseidon::Settings`).
- `include/PoseidonMemory.h` & `core/Il2CppBridge.mm`: `vm_read_overwrite` safe memory wrapper, dynamic `il2cpp_*` symbol resolver, `Camera::WorldToScreenPoint_Injected`, and entity/cooldown readers.
- `core/AntiCheatBypass.mm`: Reconstructed Bypass #1–#9 & `[INTEGRITY]` deferred scan hooks (Mach memory/thread PC masking, `dyld`/file-path filtering, `fishhook`/`DobbyHook` wrappers, `Assembly-CSharp` detection neutralizers).
- `renderer/ZGPUView.{h,mm}`: Metal ESP/HUD renderer using the exact recovered MSL shader source (`zgpu_vs`, `zgpu_fs`, `ztex_vs`, `ztex_fs`, `ztex_fs_circle`).
- `ui/OverlayWindow.{h,mm}`: `OverlayPassthroughWindow`, `OverlayRotateController`, `OverlaySecureField` (capture hiding), `OverlayGestureTapView`, `ZNeonFrameView`, `ZNewYearArt`, `ZProgHUD`.
- `ui/OverlayControls.{h,mm}`: `ZChip`, `ZInfoButton`, `ZBoxPreview`, `ZDraftView`, `ZClRowTapper`.
- `ui/OverlayMenuPanel.{h,mm}`: 13-tab floating menu (`HOME`, `VISION`, `MAP`, `AIM`, `SKILLSHOT`, `AUTOMATION`, `HEROES`, `COMBO`, `ITEMS`, `SYSTEM`, `FANNY`, `DRAFT`, `LOBBY`), hero grid search, swatches, per-hero profiles, and localization (`English`, `Bahasa Indonesia`, `Türkçe`, `ភាសាខ្មែរ`).
- `ui/OverlayRootView.{h,mm}`: Live ESP/radar/cooldown overlay (`OverlayRootView`, `AimbotOverlayView`) + draggable hero/combo Floating Action Buttons.
- `features/GameFeatures.{h,mm}` & `features/ZSkinBrowser.{h,mm}`: Aimbot (`_AIMCAST_FreshLive`), combo/redirect-on-release, automation (`Auto Spell`, `Retribution`, `Retreat`, `Lane`, `Farm`, `Panic Items`), Drone View, Fanny Flight Recorder (`_WALK_Entry`), Johnson Car (`_JD_AutoDrive`), Lag Switch, and `ZSkinBrowser` / `ZSkinCard`.
- `TweakMain.mm`: Offline constructor entry point (no license server / `clientconfig.php` dependency).

## Build (macOS / Linux / iOS with Theos)
```sh
export THEOS=/opt/theos
cd 0xposeidon
make package
```

## Note on Dependencies
`AntiCheatBypass.mm` and `GameFeatures.mm` expect `Dobby` (`DobbyHook`, `DobbyCodePatch`) and `fishhook` (`rebind_symbols`) when linking full native hooks; without those static libraries linked, guard with `HAVE_DOBBY` / `HAVE_FISHHOOK` or drop `dobby.a` and `fishhook.c` into `0xposeidon/third_party/`.
