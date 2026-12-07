package states;

import backend.MusicBeatState;
import backend.Paths;
import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import psychlua.HScript;
import crowplexus.iris.Iris;
#if sys
import sys.FileSystem;
#end

/**
 * Host de "estados con script" (los menus del mod Rewrite Round 2 estan escritos en HScript
 * dentro de mods/Sonic/states/*.hx). Ejecuta el script con la variable `game` apuntando a este estado
 * y llama onCreate / onUpdate / onDestroy.
 *
 * Si el script falla, el error se muestra en pantalla (para poder tomarle captura).
 */
@:keep
class CustomState extends MusicBeatState
{
	/** El menu principal lo usa para saber si debe abrir directo la seleccion de archivos. */
	public static var dataSelect:Bool = false;
	/** Script con el que arranca el juego. */
	public static var bootScript:String = 'states/FlashingState';
	public static var instance:CustomState = null;

	public var scriptPath:String = null;
	public var script:HScript = null;

	var errorText:FlxText = null;
	var errorLines:Array<String> = [];
	static var hooked:Bool = false;

	public function new(?path:String)
	{
		super();
		scriptPath = path;
	}

	/** Cambia los estados normales del motor por los menus del mod cuando existen. */
	public static function redirect(s:FlxState):FlxState
	{
		if (s == null || Std.isOfType(s, CustomState)) return s;
		var key:String = null;
		// al terminar Trinity (cancion completa, no por salir desde pausa) el mod muestra los creditos finales
		var ps = states.PlayState.instance;
		if (ps != null && ps.endingSong && !ps.isDead && !states.PlayState.chartingMode && states.PlayState.SONG != null
			&& states.PlayState.SONG.song != null && states.PlayState.SONG.song.toLowerCase() == 'trinity'
			&& (Std.isOfType(s, states.MainMenuState) || Std.isOfType(s, states.FreeplayState) || Std.isOfType(s, states.StoryMenuState)))
		{
			dataSelect = false;
			key = 'states/EndCreditsState';
		}
		else if (Std.isOfType(s, states.MainMenuState) || Std.isOfType(s, states.FreeplayState) || Std.isOfType(s, states.StoryMenuState))
			key = 'states/MainMenuState';
		else if (Std.isOfType(s, states.TitleState))
			key = 'states/TitleState';
		else if (Std.isOfType(s, states.CreditsState))
			key = 'states/CreditsState';
		else if (Std.isOfType(s, options.OptionsState))
			key = 'states/OptionsState';
		if (key == null) return s;
		#if sys
		var p:String = Paths.hscript(key);
		if (!FileSystem.exists(p)) return s;
		return new CustomState(p);
		#else
		return s;
		#end
	}

	override function create()
	{
		instance = this;
		if (!hooked)
		{
			hooked = true;
			var prev = Iris.error;
			Iris.error = function(x:Dynamic, ?pos:haxe.PosInfos)
			{
				try { if (prev != null) prev(x, pos); } catch (e:Dynamic) {}
				if (instance != null && FlxG.state == instance) instance.showError(Std.string(x) + (pos != null ? ' [' + pos.fileName + ':' + pos.lineNumber + ']' : ''));
			};
		}

		if (scriptPath == null) scriptPath = Paths.hscript(bootScript);
		FlxG.scaleMode = new mobile.MobileWindowScaleMode();
		super.create();
		FlxG.mouse.visible = false;

		try
		{
			script = new HScript(null, scriptPath, null, true);
			script.set('game', this);
			// Discord no existe en Android: los scripts del mod llaman DiscordClient.*, se les da uno vacio.
			var discord:Dynamic = {};
			for (fn in ['changePresence', 'getPresence', 'prepare', 'shutdown', 'initialize', 'clientPrefs'])
				Reflect.setField(discord, fn, Reflect.makeVarArgs(function(_:Array<Dynamic>):Dynamic return null));
			script.set('DiscordClient', discord);
			// Clases que los scripts del mod usan sin importar (en el motor original ya venian cargadas).
			script.set('CustomState', CustomState);
			script.set('MusicBeatState', MusicBeatState);
			var en:Enum<Dynamic> = Type.resolveEnum('flixel.text.FlxTextBorderStyle');
			if (en != null)
			{
				var o:Dynamic = {};
				for (c in en.getConstructors()) Reflect.setField(o, c, en.createByName(c));
				script.set('FlxTextBorderStyle', o);
			}
			script.execute();
			callScript('onCreate');
		}
		catch (e:Dynamic)
		{
			showError('No se pudo cargar ' + scriptPath + ': ' + Std.string(e));
		}
	}

	public function callScript(name:String, ?args:Array<Dynamic>):Void
	{
		if (script == null || !script.exists(name)) return;
		try { script.call(name, args); }
		catch (e:Dynamic) { showError(name + ': ' + Std.string(e)); }
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		callScript('onUpdate', [elapsed]);

		// Si hubo error, permitir volver al menu principal.
		if (errorText != null && (controls.BACK || controls.ACCEPT))
		{
			if (scriptPath != null && scriptPath.indexOf('MainMenuState') < 0)
				MusicBeatState.switchState(new CustomState(Paths.hscript('states/MainMenuState')));
		}
	}

	public function showError(msg:String):Void
	{
		trace('[CustomState] ' + msg);
		errorLines.push(msg);
		if (errorLines.length > 4) errorLines.shift();
		if (errorText == null)
		{
			errorText = new FlxText(8, 8, FlxG.width - 16, '');
			errorText.setFormat(null, 14, 0xFFFF4040, LEFT);
			errorText.scrollFactor.set();
			errorText.borderStyle = OUTLINE;
			errorText.borderColor = 0xFF000000;
		}
		errorText.text = 'ERROR EN SCRIPT (toca OK/atras para volver)\n' + errorLines.join('\n');
		if (members.indexOf(errorText) >= 0) remove(errorText);
		add(errorText);
	}

	override function destroy()
	{
		callScript('onDestroy');
		if (script != null) { script.destroy(); script = null; }
		if (instance == this) instance = null;
		super.destroy();
	}
}
