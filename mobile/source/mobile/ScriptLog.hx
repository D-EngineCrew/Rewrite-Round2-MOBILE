package mobile;

import crowplexus.iris.Iris;
import sys.FileSystem;
import sys.io.File;

/**
 * Los errores de scripts (HScript) se repetian cada frame/nota y llenaban la pantalla (y daban lag).
 * Aqui cada mensaje distinto sale como maximo 2 veces en pantalla y TODOS se guardan una vez en
 * crash/script-errors.txt para poder leerlos completos.
 */
@:keep
class ScriptLog
{
	static var counts:Map<String, Int> = new Map();
	static var written:Int = 0;

	/** false = los textos rojos de error/debug no salen en pantalla (igual se guardan en crash/script-errors.txt). */
	public static var showErrors:Bool = false;

	/** Lo llama PlayState.addTextToDebug: devuelve true si el texto debe dibujarse en pantalla. */
	public static function line(text:String):Bool
	{
		return record('LOG', text, null) && showErrors;
	}

	public static function init():Void
	{
		try
		{
			var prevErr = Iris.error;
			Iris.error = function(x:Dynamic, ?pos:haxe.PosInfos)
			{
				if (!record('ERROR', x, pos)) return;
				try { if (prevErr != null) prevErr(x, pos); } catch (e:Dynamic) {}
			};
			var prevWarn = Iris.warn;
			Iris.warn = function(x:Dynamic, ?pos:haxe.PosInfos)
			{
				if (!record('WARN', x, pos)) return;
				try { if (prevWarn != null) prevWarn(x, pos); } catch (e:Dynamic) {}
			};
		}
		catch (e:Dynamic) {}
	}

	/** Devuelve true si el mensaje todavia debe mostrarse en pantalla. */
	static function record(kind:String, x:Dynamic, pos:haxe.PosInfos):Bool
	{
		var msg = Std.string(x);
		var key = kind + msg;
		var n = counts.exists(key) ? counts.get(key) : 0;
		counts.set(key, n + 1);
		if (n == 0 && written < 300)
		{
			written++;
			try
			{
				if (!FileSystem.exists('crash')) FileSystem.createDirectory('crash');
				var f = File.append('crash/script-errors.txt', false);
				f.writeString(kind + ': ' + msg + (pos != null ? '  [' + pos.fileName + ':' + pos.lineNumber + ']' : '') + '\n');
				f.close();
			}
			catch (e:Dynamic) {}
		}
		return n < 2;
	}
}
