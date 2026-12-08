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
  perl -0pi -e 's/(addChild\(new FlxGame\([^\n]*\n)/$1\t\tmobile.WindowFX.init();\n\t\tmobile.TouchGestures.init();\n/' "$M"
  grep -q "WindowFX" "$M" || warn "No pude enganchar WindowFX en Main.hx (revisar a mano)"
fi

# --- Main.hx: re-medir la pantalla al volver a la app (evita el juego chico en una esquina) ---
if ! grep -q "ResumeFix" "$M"; then
  perl -0pi -e 's/(\t\tmobile\.TouchGestures\.init\(\);\n)/$1\t\tmobile.ResumeFix.init();\n/' "$M"
  grep -q "ResumeFix" "$M" || warn "No pude enganchar ResumeFix en Main.hx"
fi
if ! grep -q "ScriptLog" "$M"; then
  perl -0pi -e 's/(\t\tmobile\.ResumeFix\.init\(\);\n)/$1\t\tmobile.ScriptLog.init();\n/' "$M"
  grep -q "ScriptLog" "$M" || warn "No pude enganchar ScriptLog en Main.hx"
fi

# --- PlayState.hx: cosas que el mod usa y el Psych normal no trae ---
PS="$ENG/source/states/PlayState.hx"
if ! grep -q "checkpointTime" "$PS"; then
  perl -0pi -e 's/(public static var STRUM_X\b[^\n]*\n)/$1\tpublic static var checkpointTime:Float = 0;\n\tpublic var windowOriginXPublic:Float = 0;\n\tpublic var windowOriginYPublic:Float = 0;\n\tpublic static function getStageSizeScaleMode():flixel.system.scaleModes.BaseScaleMode return new mobile.MobileWindowScaleMode();\n\tpublic static function getRatioScaleMode():flixel.system.scaleModes.BaseScaleMode return new mobile.MobileCropScaleMode();\n/' "$PS"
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
# --- Estados con script (menus del mod): CustomState + Paths.hscript + switchState con script + arranque ---
MB="$ENG/source/backend/MusicBeatState.hx"
if ! grep -q "CustomState" "$MB"; then
  perl -0pi -e 's/public static function switchState\(nextState:FlxState = null\) \{/public static function switchState(nextState:FlxState = null, ?script:String) {\n\t\tif(nextState != null && script != null && Std.isOfType(nextState, states.CustomState)) cast(nextState, states.CustomState).scriptPath = script;\n\t\tnextState = states.CustomState.redirect(nextState);/' "$MB"
  grep -q "CustomState" "$MB" || warn "No pude parchear MusicBeatState.switchState"
fi
PT="$ENG/source/backend/Paths.hx"
if ! grep -q "function hscript" "$PT"; then
  perl -0pi -e 's/(\tstatic public function modFolders\(key:String\))/\tstatic public function hscript(key:String):String\n\t{\n\t\tvar file:String = key + \x27.hx\x27;\n\t\tvar m:String = modFolders(file);\n\t\tif(FileSystem.exists(m)) return m;\n\t\treturn getPath(file);\n\t}\n\n\tstatic public function clearImageFromMemory(key:String):Void\n\t{\n\t\tvar found:Array<String> = [];\n\t\tfor(k in currentTrackedAssets.keys()) if(StringTools.endsWith(k, key) || StringTools.endsWith(k, key + \x27.png\x27)) found.push(k);\n\t\tfor(k in found)\n\t\t{\n\t\t\tvar g:FlxGraphic = currentTrackedAssets.get(k);\n\t\t\tif(g != null) destroyGraphic(g);\n\t\t\tcurrentTrackedAssets.remove(k);\n\t\t}\n\t}\n\n$1/' "$PT"
  grep -q "function hscript" "$PT" || warn "No pude agregar Paths.hscript"
fi
perl -pi -e 's/initialState:\s*TitleState,/initialState: states.CustomState,/' "$ENG/source/Main.hx"
grep -q "states.CustomState" "$ENG/source/Main.hx" || warn "No pude cambiar el estado inicial en Main.hx"

echo "patch-engine terminado"

# --- NoteSplash: un json vacio/ilegible (char 0) tumbaba la cancion al cargar (JsonParser "Invalid char 0") ---
NS="$ENG/source/objects/NoteSplash.hx"
if [ -f "$NS" ] && ! grep -q "safeSplashJson" "$NS"; then
  perl -0pi -e 's/var config:Dynamic = haxe\.Json\.parse\(Paths\.getTextFromFile\(\x27\$path\.json\x27\)\);/var config:Dynamic = null; \/\/ safeSplashJson\n\t\t\tvar _js:String = Paths.getTextFromFile(\x27\$path.json\x27);\n\t\t\tif (_js != null) { while (_js.length > 0 \&\& (_js.charCodeAt(0) < 33 || _js.charCodeAt(0) == 0xFEFF)) _js = _js.substr(1); if (_js.length > 0) { try { config = haxe.Json.parse(_js); } catch (e:Dynamic) { config = null; } } }/' "$NS"
  grep -q "safeSplashJson" "$NS" || warn "No se pudo parchear NoteSplash.hx"
fi

# --- camaras extra que usan los scripts de Trinity (camFX y camVideo existian en el motor propio) ---
PS="$ENG/source/states/PlayState.hx"
if ! grep -q "camFX" "$PS"; then
  perl -0pi -e 's/(\tpublic var camOther:FlxCamera;)/$1\n\tpublic var camFX:FlxCamera;\n\tpublic var camVideo:FlxCamera;/; s/(\t\tFlxG\.cameras\.add\(camHUD, false\);)/\t\tcamFX = new FlxCamera();\n\t\tcamFX.bgColor.alpha = 0;\n\t\tcamVideo = new FlxCamera();\n\t\tcamVideo.bgColor.alpha = 0;\n\t\tFlxG.cameras.add(camFX, false);\n\t\tFlxG.cameras.add(camVideo, false);\n$1/' "$PS"
  grep -q "camVideo = new FlxCamera" "$PS" || warn "No pude agregar camFX/camVideo a PlayState"
fi

# --- camaras 'video' y 'fx' por nombre en los scripts Lua (setObjectCamera(..., 'video')) ---
LU="$ENG/source/psychlua/LuaUtils.hx"
if ! grep -q "camvideo" "$LU"; then
  perl -0pi -e 's/(\t\t\tcase \x27camother\x27 \| \x27other\x27: return PlayState\.instance\.camOther;\n)/$1\t\t\tcase \x27camvideo\x27 | \x27video\x27: return PlayState.instance.camVideo != null ? PlayState.instance.camVideo : PlayState.instance.camGame;\n\t\t\tcase \x27camfx\x27 | \x27fx\x27: return PlayState.instance.camFX != null ? PlayState.instance.camFX : PlayState.instance.camGame;\n/' "$LU"
  grep -q "camvideo" "$LU" || warn "No pude parchear LuaUtils.cameraFromString"
fi

# --- PlayState: el mundo de las canciones siempre mide 1280x720 (en los menus FlxG.width era 820 y descolocaba
#     las flechas: "screenWidth", posicion del jugador, etc.) ---
if ! grep -q "winW = FlxG.initialWidth" "$PS"; then
  perl -0pi -e 's/(\toverride public function create\(\)\n\t\{\n)/$1\t\tFlxG.scaleMode = new mobile.MobileCropScaleMode();\n\t\tmobile.MobileCropScaleMode.winW = FlxG.initialWidth;\n\t\tmobile.MobileCropScaleMode.winH = FlxG.initialHeight;\n\t\tFlxG.scaleMode.onMeasure(openfl.Lib.current.stage.stageWidth, openfl.Lib.current.stage.stageHeight);\n/' "$PS"
  grep -q "winW = FlxG.initialWidth" "$PS" || warn "No pude fijar el modo de escala al crear PlayState"
fi

# --- Textos rojos de error: ocultos por defecto (se guardan en crash/script-errors.txt) ---
if ! grep -q "ScriptLog.line" "$PS"; then
  perl -0pi -e 's/(\tpublic function addTextToDebug\(text:String, color:FlxColor\) \{\n)/$1\t\tif (!mobile.ScriptLog.line(text)) return;\n/' "$PS"
  grep -q "ScriptLog.line" "$PS" || warn "No pude ocultar los textos de error"
fi

# --- Flechas del oponente desactivadas por defecto (y forzadas al empezar la cancion) ---
CP="$ENG/source/backend/ClientPrefs.hx"
perl -pi -e 's/public var opponentStrums:Bool = true;/public var opponentStrums:Bool = false;/' "$CP"
if ! grep -q "opponentStrums = false;" "$PS"; then
  perl -0pi -e 's/(\t\tFlxG\.scaleMode = new mobile\.MobileCropScaleMode\(\);\n)/$1\t\tClientPrefs.data.opponentStrums = false;\n/' "$PS"
  grep -q "opponentStrums = false;" "$PS" || warn "No pude desactivar las flechas del oponente"
fi

# --- Android distingue mayusculas/minusculas: rutas de mods ignorando mayusculas (BfMonitor.json -> Bfmonitor.png) ---
if ! grep -q "ciResolve" "$PT"; then
  SNIP="$ROOT/mobile/snippets/paths_ci.hxs" perl -0pi -e 'BEGIN{ local $/; open(F, "<", $ENV{SNIP}); $s = <F>; close F } s/(\tstatic public function modFolders\(key:String\))/$s$1/; s/var fileToCheck:String = (mods\([^\n]*\));\n(\t+)if\(FileSystem\.exists\(fileToCheck\)\)/var fileToCheck:String = ciResolve($1);\n$2if(FileSystem.exists(fileToCheck))/g' "$PT"
  grep -q "ciResolve(mods(Mods.currentModDirectory" "$PT" || warn "No pude parchear Paths.modFolders (mayusculas)"
fi

# --- makeLuaBackdrop / addLuaBackdrop (fondos en bucle): sin ellos el script de Trinity se cortaba y faltaban escenas ---
if ! grep -q "makeLuaBackdrop" "$FL"; then
  SNIP="$ROOT/mobile/snippets/lua_backdrop.hxs" perl -0pi -e 'BEGIN{ local $/; open(F, "<", $ENV{SNIP}); $s = <F>; close F } s/(\t\tLua_helper\.add_callback\(lua, "addLuaSprite")/$s$1/' "$FL"
  grep -q "makeLuaBackdrop" "$FL" || warn "No pude agregar makeLuaBackdrop"
fi

# --- migas de pan (crash/trail.txt): eventos, sprites y shaders que se crean, para ubicar cierres sin error ---
perl -0pi -e 's/(add_callback\(lua, "(makeLuaSprite|makeAnimatedLuaSprite|addLuaSprite|makeLuaBackdrop|addLuaBackdrop)", function\(tag:String[^\n]*\{\n)(?!\t*mobile\.ScriptLog)/$1\t\t\tmobile.ScriptLog.trail("$2 " + tag);\n/g' "$FL"
grep -q 'ScriptLog.trail("makeLuaSprite' "$FL" || warn "trail: no se pudo en FunkinLua"
SF="$ENG/source/psychlua/ShaderFunctions.hx"
perl -0pi -e 's/(addLocalCallback\("(initLuaShader)", function\(name:String[^\n]*\{\n)(?!\t*mobile\.ScriptLog)/$1\t\t\tmobile.ScriptLog.trail("initLuaShader " + name);\n/; s/(addLocalCallback\("(setSpriteShader)", function\(obj:String, shader:String[^\n]*\{\n)(?!\t*mobile\.ScriptLog)/$1\t\t\tmobile.ScriptLog.trail("setSpriteShader " + obj + " " + shader);\n/' "$SF"
grep -q 'ScriptLog.trail("initLuaShader' "$SF" || warn "trail: no se pudo en ShaderFunctions"
PS="$ENG/source/states/PlayState.hx"
perl -0pi -e 's/(public function triggerEvent\(eventName:String, value1:String, value2:String, strumTime:Float\) \{\n)(?!\t*mobile\.ScriptLog)/$1\t\tmobile.ScriptLog.trail("event " + eventName + " | " + value1 + " | " + value2);\n/' "$PS"
grep -q 'ScriptLog.trail("event' "$PS" || warn "trail: no se pudo en PlayState"

# --- rendimiento: runHaxeCode volvia a "parsear" el mismo codigo en CADA llamada (el script de Trinity lo llama cada cuadro) ---
HS="$ENG/source/psychlua/HScript.hx"
if ! grep -q "_lastParsed" "$HS"; then
  perl -0pi -e 's/(\t+)hs\.parse\(true\);/$1if (hs.scriptCode != hs._lastParsed) { hs.parse(true); hs._lastParsed = hs.scriptCode; } \/\/ movil: no re-parsear el mismo codigo/; s/(\tvar varsToBring\(default, set\):Any = null;)/$1\n\tvar _lastParsed:String = null;/' "$HS"
  grep -q "_lastParsed = hs.scriptCode" "$HS" && grep -q "var _lastParsed" "$HS" || warn "No pude parchear el cache de runHaxeCode"
fi
