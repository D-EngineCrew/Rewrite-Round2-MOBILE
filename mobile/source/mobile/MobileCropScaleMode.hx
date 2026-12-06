package mobile;

import flixel.FlxG;
import flixel.system.scaleModes.BaseScaleMode;
import openfl.Lib;

/**
 * Modo de escala de las CANCIONES (el que los scripts piden con PlayState.getRatioScaleMode()).
 * En PC la "ventana" de 820x720 solo recorta: el mundo del juego sigue siendo de 1280x720
 * (por eso los scripts mueven las camaras -230 en X). Aqui se hace igual:
 *  - FlxG.width/height se quedan en 1280x720 y las camaras mantienen ese tamano.
 *  - resizeGame(w, h) solo cambia el tamano de la "ventana" (w x h) que se centra en la pantalla.
 */
@:keep
class MobileCropScaleMode extends BaseScaleMode
{
	public static var winW:Int = 1280;
	public static var winH:Int = 720;

	override public function onMeasure(Width:Int, Height:Int):Void
	{
		var stage = Lib.current.stage;
		var sw:Int = stage.stageWidth;
		var sh:Int = stage.stageHeight;

		if (Width != sw || Height != sh)
		{
			winW = Width;
			winH = Height;
		}

		var bw:Int = FlxG.initialWidth;
		var bh:Int = FlxG.initialHeight;
		@:privateAccess FlxG.width = bw;
		@:privateAccess FlxG.height = bh;

		var s:Float = Math.min(sw / winW, sh / winH);
		gameSize.set(Math.floor(bw * s), Math.floor(bh * s));
		deviceSize.set(sw, sh);
		updateScaleOffset();
		// la ventana (no todo el mundo) es lo que se centra
		offset.x = Math.ceil((sw - winW * s) * 0.5);
		offset.y = Math.ceil((sh - winH * s) * 0.5);
		updateGamePosition();

		for (cam in FlxG.cameras.list)
		{
			if (cam == null) continue;
			cam.setSize(bw, bh);
			cam.onResize();
		}
	}
}
