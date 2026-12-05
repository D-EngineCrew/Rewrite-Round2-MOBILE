#!/usr/bin/env bash
# Parchea el motor clonado (Psych Engine Mobile). Cada parche solo se aplica si falta.
ENG="${1:-engine}"; ROOT="$(cd "$(dirname "$0")/.." && pwd)"
warn(){ echo "::warning::$1"; }

# --- clases nuevas ---
mkdir -p "$ENG/mobile_extra"
cp -r "$ROOT/mobile/source" "$ENG/mobile_extra/source"
cp -r "$ROOT/mobile/java"   "$ENG/mobile_extra/java"
cp "$ROOT/mobile/icon/icon.png" "$ENG/mobile_extra/icon.png"

# --- Project.xml ---
P="$ENG/Project.xml"
if ! grep -q "mobile_extra" "$P"; then
  perl -0pi -e 's#</project>#\t<source path="mobile_extra/source" />\n\t<java path="mobile_extra/java" if="android" />\n\t<haxeflag name="--macro" value="include(\x27mobile\x27)" />\n</project>#' "$P"
fi
grep -q "example_mods" "$P" || perl -0pi -e 's#</project>#\t<assets path="example_mods" rename="mods" embed="false" />\n</project>#' "$P"
perl -0pi -e 's#[ \t]*<icon\b[^>]*/>\n?##g; s#</project>#\t<icon path="mobile_extra/icon.png" />\n</project>#' "$P"
perl -0pi -e 's/<app\s+title="[^"]*"/<app title="Sonic Round 2 Mobile"/' "$P"

# --- Discord: su fork Android es privado; se desactiva en Android ---
perl -0pi -e 's#<define name="DISCORD_ALLOWED" unless="ios" />#<define name="DISCORD_ALLOWED" unless="ios || android" />#' "$P"

# --- mods: copiar tal cual (sin type="template") ---
# Con type='template' Lime pasa cada archivo del mod por haxe.Template y revienta con textos tipo "::" o "$$"
# (ej. "Unexpected regexp_matched in - Voice Actor (Majin)"). Los mods no necesitan plantillas.
perl -0pi -e "s#(<assets\s+path=['\"]example_mods['\"][^>]*?)\s+type=['\"]template['\"]#\$1#g" "$P"

# --- Main.hx: arrancar WindowFX y TouchNav ---
M="$ENG/source/Main.hx"
if ! grep -q "WindowFX" "$M"; then
  perl -0pi -e 's/(addChild\(new FlxGame\([^\n]*\n)/$1\t\tmobile.WindowFX.init();\n\t\tmobile.TouchNav.init();\n/' "$M"
  grep -q "WindowFX" "$M" || warn "No pude enganchar WindowFX en Main.hx (revisar a mano)"
fi

# --- PlayState.hx: cosas que el mod usa y el Psych normal no trae ---
PS="$ENG/source/states/PlayState.hx"
if ! grep -q "checkpointTime" "$PS"; then
  perl -0pi -e 's/(public static var STRUM_X\b[^\n]*\n)/$1\tpublic static var checkpointTime:Float = 0;\n\tpublic var windowOriginXPublic:Float = 0;\n\tpublic var windowOriginYPublic:Float = 0;\n\tpublic static function getStageSizeScaleMode():flixel.system.scaleModes.BaseScaleMode return new flixel.system.scaleModes.RatioScaleMode();\n\tpublic static function getRatioScaleMode():flixel.system.scaleModes.BaseScaleMode return new flixel.system.scaleModes.RatioScaleMode();\n/' "$PS"
  grep -q "checkpointTime" "$PS" || warn "No pude parchear PlayState.hx"
fi
grep -q "songVariation" "$PS" || perl -0pi -e 's/(public static var STRUM_X\b[^\n]*\n)/$1\tpublic static var songVariation:String = null;\n/' "$PS"

# --- ClientPrefs.hx: opciones del menu Rewrite ---
CP="$ENG/source/backend/ClientPrefs.hx"
if ! grep -q "windowFuckery" "$CP"; then
  perl -0pi -e 's/(public var lowQuality:Bool[^\n]*\n)/$1\tpublic var windowFuckery:Bool = true;\n\tpublic var windowClosing:Bool = false;\n\tpublic var remixedLegacySongs:Bool = false;\n/' "$CP"
  grep -q "windowFuckery" "$CP" || warn "No pude parchear ClientPrefs.hx"
fi

# --- FunkinLua.hx: variables globales para Lua ---
FL="$ENG/source/psychlua/FunkinLua.hx"
if ! grep -q "windowFuckery" "$FL"; then
  perl -0pi -e 's/(set\(\x27lowQuality\x27[^\n]*\n)/$1\t\tset(\x27windowFuckery\x27, ClientPrefs.data.windowFuckery);\n\t\tset(\x27windowClosing\x27, ClientPrefs.data.windowClosing);\n\t\tset(\x27checkpointTime\x27, PlayState.checkpointTime);\n/' "$FL"
  grep -q "windowFuckery" "$FL" || warn "No pude parchear FunkinLua.hx"
fi
echo "patch-engine terminado"
