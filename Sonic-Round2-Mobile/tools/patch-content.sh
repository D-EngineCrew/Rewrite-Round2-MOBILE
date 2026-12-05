#!/usr/bin/env bash
# Adapta los scripts del mod (Lua/HScript) que mueven la ventana de Windows.
# Uso: bash tools/patch-content.sh engine/example_mods/Sonic
set -e
MOD="$1"; ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[ -d "$MOD" ] || { echo "No existe $MOD"; exit 1; }

# 1) window.x / window.y  ->  ventana falsa mobile.WindowFX
find "$MOD" \( -name "*.lua" -o -name "*.hx" \) -print0 | xargs -0 perl -0pi -e '
  s/(setPropertyFromClass\(\s*)([\x27"])openfl\.Lib\2(\s*,\s*)([\x27"])application\.window\.(x|y)\4/$1\x27mobile.WindowFX\x27$3\x27win.$5\x27/g;
  s/FlxTween\.tween\(\s*Lib\.application\.window\s*,/FlxTween.tween(WindowFX.win,/g;
  s/(addHaxeLibrary\(\s*[\x27"]Lib[\x27"]\s*,\s*[\x27"]openfl[\x27"]\s*\))/$1; addHaxeLibrary(\x27WindowFX\x27,\x27mobile\x27)/g;
'

# 2) scripts de reemplazo (solo Windows usaba FFI / SetLayeredWindowAttributes)
[ -f "$MOD/data/trinity/TransparentWindow.lua" ] && cp "$ROOT/mobile/lua/TransparentWindow.lua" "$MOD/data/trinity/TransparentWindow.lua"
[ -f "$MOD/custom_events/MajinWindowGlitchThing.lua" ] && cp "$ROOT/mobile/lua/MajinWindowGlitchThing.lua" "$MOD/custom_events/MajinWindowGlitchThing.lua"

echo "Restos de FFI/Win32 (deberia salir vacio):"
grep -rIlE "ffi\.C|GetActiveWindow|SetLayeredWindowAttributes" "$MOD" || true
