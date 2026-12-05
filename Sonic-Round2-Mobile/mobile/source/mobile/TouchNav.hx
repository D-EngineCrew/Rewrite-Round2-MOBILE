package mobile;

import flixel.FlxG;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * Cruceta tactil simple para los menus/estados del mod (que usan teclado).
 * Se oculta sola en PlayState (ahi manda el hitbox del motor) y en estados que ya traen touchPad.
 */
@:keep
class TouchNav
{
	static var layer:Sprite;
	static var inited:Bool = false;

	public static function init():Void
	{
		if (inited) return;
		inited = true;
		layer = new Sprite();
		layer.alpha = 0.4;
		Lib.current.stage.addChild(layer);

		var s = Math.min(Lib.current.stage.stageWidth, Lib.current.stage.stageHeight) * 0.17;
		var h = Lib.current.stage.stageHeight;
		var w = Lib.current.stage.stageWidth;
		var m = s * 0.25;

		btn("^", 38, m + s, h - m - 2 * s, s);
		btn("v", 40, m + s, h - m - s, s);
		btn("<", 37, m, h - m - s * 1.5, s);
		btn(">", 39, m + 2 * s, h - m - s * 1.5, s);
		btn("OK", 13, w - m - s * 2.2, h - m - s, s);
		btn("X", 27, w - m - s, h - m - s * 2.1, s);

		Lib.current.stage.addEventListener(Event.ENTER_FRAME, function(_)
		{
			var st = FlxG.state;
			var hide = st == null || Std.isOfType(st, states.PlayState) || Reflect.field(st, "touchPad") != null;
			layer.visible = !hide;
		});
	}

	static function btn(label:String, code:Int, x:Float, y:Float, size:Float):Void
	{
		var b = new Sprite();
		b.graphics.beginFill(0x000000, 0.7);
		b.graphics.lineStyle(3, 0xFFFFFF);
		b.graphics.drawRoundRect(0, 0, size, size, size * 0.25);
		b.graphics.endFill();
		var t = new TextField();
		t.defaultTextFormat = new TextFormat("_sans", Std.int(size * 0.4), 0xFFFFFF, true, null, null, null, null, TextFormatAlign.CENTER);
		t.text = label;
		t.width = size;
		t.y = size * 0.25;
		t.mouseEnabled = false;
		b.addChild(t);
		b.x = x;
		b.y = y;
		var down = false;
		function press(_) { if (!down) { down = true; Lib.current.stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, 0, code)); } }
		function release(_) { if (down) { down = false; Lib.current.stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, false, 0, code)); } }
		b.addEventListener(MouseEvent.MOUSE_DOWN, press);
		b.addEventListener(MouseEvent.MOUSE_UP, release);
		b.addEventListener(MouseEvent.ROLL_OUT, release);
		layer.addChild(b);
	}
}
