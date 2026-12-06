package mobile;

import flixel.FlxG;
import flixel.system.scaleModes.BaseScaleMode;
import openfl.Lib;

/**
 * Simula la "ventana" de PC del mod (820x720 en los menus, 1280x720 en las canciones).
 * - FlxG.resizeGame(w, h) (lo que llaman los scripts del mod) fija el tamano VIRTUAL del juego.
 * - Ese tamano se escala para caber en la pantalla del celular, centrado y con barras negras.
 * - Cuando Flixel avisa que cambio el tamano real de la pantalla, se reaplica el tamano virtual guardado.
 */
@:keep
class MobileWindowScaleMode extends BaseScaleMode
{
	public static var virtualW:Int = 1280;
	public static var virtualH:Int = 720;

	override public function onMeasure(Width:Int, Height:Int):Void
	{
		var stage = Lib.current.stage;
		var sw:Int = stage.stageWidth;
		var sh:Int = stage.stageHeight;

		// Si no coincide con la pantalla real, es un pedido de tamano virtual (resizeGame).
		if (Width != sw || Height != sh)
		{
			virtualW = Width;
			virtualH = Height;
		}

		@:privateAccess FlxG.width = virtualW;
		@:privateAccess FlxG.height = virtualH;

		var ratio:Float = virtualW / virtualH;
		var realRatio:Float = sw / sh;
		if (realRatio < ratio)
		{
			gameSize.x = sw;
			gameSize.y = Math.floor(sw / ratio);
		}
		else
		{
			gameSize.y = sh;
			gameSize.x = Math.floor(sh * ratio);
		}
		deviceSize.set(sw, sh);
		updateScaleOffset();
		updateGamePosition();

		for (cam in FlxG.cameras.list)
		{
			if (cam == null) continue;
			cam.setSize(virtualW, virtualH);
			cam.onResize();
		}
	}
}
