package mobile;

import flixel.FlxG;
import haxe.Timer;
import openfl.Lib;
import openfl.events.Event;

/**
 * Arregla que al salir de la app y volver (o rotar la pantalla) el juego quede chico en una esquina.
 * Android a veces reporta el tamano real de la pantalla tarde despues de volver: se vuelve a medir
 * varias veces seguidas con el tamano real del stage hasta que se estabiliza.
 */
@:keep
class ResumeFix
{
	static var inited:Bool = false;

	public static function init():Void
	{
		if (inited) return;
		inited = true;
		var st = Lib.current.stage;
		st.addEventListener(Event.ACTIVATE, function(_) schedule());
		st.addEventListener(Event.RESIZE, function(_) schedule());
		FlxG.signals.focusGained.add(schedule);
	}

	static function schedule():Void
	{
		remeasure();
		for (ms in [150, 400, 900, 1800]) Timer.delay(remeasure, ms);
	}

	static function remeasure():Void
	{
		if (FlxG.game == null || FlxG.scaleMode == null) return;
		var st = Lib.current.stage;
		var w:Int = st.stageWidth;
		var h:Int = st.stageHeight;
		if (w <= 0 || h <= 0) return;
		FlxG.scaleMode.onMeasure(w, h);
		for (cam in FlxG.cameras.list)
		{
			if (cam != null) cam.onResize();
		}
		FlxG.signals.gameResized.dispatch(w, h);
	}
}
