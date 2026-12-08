#!/usr/bin/env bash
# Adapta los scripts del mod (Lua/HScript) que mueven la ventana de Windows.
# Uso: bash tools/patch-content.sh engine/example_mods/Sonic
set -e
MOD="$1"; ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[ -d "$MOD" ] || { echo "No existe $MOD"; exit 1; }

# 1) window.x / window.y  ->  ventana falsa mobile.WindowFX
find "$MOD" \( -name "*.lua" -o -name "*.hx" \) -print0 | xargs -0 perl -0pi -e '
  s/((?:set|get)PropertyFromClass\(\s*)([\x27"])openfl\.Lib\2(\s*,\s*)([\x27"])application\.window\.(x|y|width|height|title|borderless|opacity)\4/$1\x27mobile.WindowFX\x27$3\x27win.$5\x27/g;
  s/FlxTween\.tween\(\s*Lib\.application\.window\s*,/FlxTween.tween(WindowFX.win,/g;
  s/(addHaxeLibrary\(\s*[\x27"]Lib[\x27"]\s*,\s*[\x27"]openfl[\x27"]\s*\))/$1; addHaxeLibrary(\x27WindowFX\x27,\x27mobile\x27)/g;
'

# 1b) runHaxeCode: Psych 1.0.4 borra las variables de addHaxeLibrary al re-parsear (-> "Unknown variable: Lib").
#     Se declaran los imports dentro del propio codigo, que es la forma nativa.
find "$MOD" -name "*.lua" -print0 | xargs -0 perl -0pi -e '
  s/runHaxeCode\(\s*\[\[(?!\s*import openfl\.Lib)/runHaxeCode([[import openfl.Lib; import mobile.WindowFX; /g;
  s/FlxTween\.tween\(\s*Lib\.current\.stage\s*,/FlxTween.tween(WindowFX.stageDummy,/g;
  s/(runHaxeCode\(\[\[import openfl\.Lib; import mobile\.WindowFX; )(?:(?!\]\]).)*?stage\.window\.display(?:(?!\]\]).)*?\]\]\)/$1WindowFX.win.x = 0; WindowFX.win.y = 0; ]])/sg;
  s/FlxG\.game\.setFilters\(\[\]\);/if (FlxG.game.filters != null && FlxG.game.filters.length > 0) FlxG.game.setFilters([]);/g;
  s/^([ \t]*)Lib\.application\.window\.(x|y)\s*=[^\n;]*;[ \t]*(--[^\n]*)?(\r?\n)/$1WindowFX.win.$2 = 0;$4/mg;
'

# 1c) shaders: en Android (GLSL ES) los globales no pueden inicializarse con variables del shader.
find "$MOD" -name "*.frag" -print0 | xargs -0 perl -0pi -e '
  next unless /^vec2 iResolution\s*=\s*openfl_TextureSize;/m;
  s/^vec2 uv\s*=\s*openfl_TextureCoordv\.xy;/vec2 uv;/m;
  s/^vec2 fragCoord\s*=\s*openfl_TextureCoordv\s*\*\s*openfl_TextureSize;/vec2 fragCoord;/m;
  s/^vec2 iResolution\s*=\s*openfl_TextureSize;/vec2 iResolution;/m;
  s/(void mainImage\(\)\s*\{)/$1\n    uv = openfl_TextureCoordv.xy; fragCoord = openfl_TextureCoordv * openfl_TextureSize; iResolution = openfl_TextureSize;/;
'

# 2) scripts de reemplazo (solo Windows usaba FFI / SetLayeredWindowAttributes)
[ -f "$MOD/data/trinity/TransparentWindow.lua" ] && cp "$ROOT/mobile/lua/TransparentWindow.lua" "$MOD/data/trinity/TransparentWindow.lua"
[ -f "$MOD/custom_events/MajinWindowGlitchThing.lua" ] && cp "$ROOT/mobile/lua/MajinWindowGlitchThing.lua" "$MOD/custom_events/MajinWindowGlitchThing.lua"

echo "Restos de FFI/Win32 (deberia salir vacio):"
grep -rIlE "ffi\.C|GetActiveWindow|SetLayeredWindowAttributes" "$MOD" || true
