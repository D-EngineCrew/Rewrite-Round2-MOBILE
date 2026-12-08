# Sonic-Round2-Mobile

![Sonic Round 2](docs/portada.jpg)

Port Android (APK) del mod de FNF **Sonic Round 2** (Psych Engine), compilado con GitHub Actions.

- `./` -> assets y mod (se llena con `tools/importar-zips.sh` desde los zips originales; sin .exe/.dll).
- `mobile/` -> codigo nuevo para Android:
  - `WindowFX.hx`: simula la ventana de Windows. El color `0x131313` se vuelve transparente (shader) y se ve
    **tu wallpaper** detras a pantalla completa; el juego tiembla/se mueve encima (efecto "hacker").
  - `TouchNav.hx`: cruceta tactil para los menus del mod.
  - `WallpaperHelper.java`: lee el wallpaper del telefono.
  - `lua/`: versiones Android de `TransparentWindow.lua` y `MajinWindowGlitchThing.lua`.
- `tools/patch-engine.sh` / `patch-content.sh`: parchean el motor y los scripts durante el build.
- `.github/workflows/build-apk.yml`: Node 24, setup-java v5, checkout v6 -> APK en **Releases**.

Ajustes del efecto: `WindowFX.pxScale` (fuerza del temblor) y `WindowFX.maxShake`.
