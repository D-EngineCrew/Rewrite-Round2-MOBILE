package mobile;

import flixel.FlxG;
import flixel.input.touch.FlxTouch;
import openfl.Lib;
import openfl.events.KeyboardEvent;

/**
 * Control tactil por gestos para los menus del mod (reemplaza los botones blancos de TouchNav).
 *   - Deslizar el dedo hacia ARRIBA / ABAJO / IZQUIERDA / DERECHA -> mueve la seleccion
 *     (como en una lista del celular: arrastrar hacia arriba baja la seleccion, arrastrar hacia la izquierda avanza).
 *   - Un toque rapido -> aceptar (OK).
 *   - Un toque con dos dedos -> atras.
 * Dentro de una cancion NO hace nada (ahi manda el hitbox del motor), salvo en pausa / game over.
 */
@:keep
class TouchGestures
{
	static inline var KEY_UP:Int = 38;
	static inline var KEY_DOWN:Int = 40;
	static inline var KEY_LEFT:Int = 37;
	static inline var KEY_RIGHT:Int = 39;
	static inline var KEY_ENTER:Int = 13;
	static inline var KEY_ESC:Int = 27;

	static var inited:Bool = false;
	static var tracking:Bool = false;
	static var swiped:Bool = false;
	static var ax:Float = 0;
	static var ay:Float = 0;
	static var heldTime:Float = 0;
	static var maxTouches:Int = 0;
	static var pendingRelease:Array<{code:Int, frames:Int}> = [];

	/** Si es true, los gestos se invierten (arrastrar hacia abajo = bajar seleccion). */
	public static var invert:Bool = false;

	public static function init():Void
	{
		if (inited) return;
		inited = true;
		FlxG.signals.preUpdate.add(update);
		#if android
		// El triangulo (atras) de Android: Lime lo manda a "segundo plano" (moveTaskToBack). Se intercepta antes
		// y se convierte en ESC: en menus = volver atras, en una cancion = pausar.
		try
		{
			var win = Lib.application.window;
			win.onKeyDown.add(onNativeKeyDown, false, 10000);
			win.onKeyUp.add(onNativeKeyUp, false, 10000);
		}
		catch (e:Dynamic) {}
		#end
	}

	static var backRequested:Bool = false;
	static var fpsT:Float = 0;
	static var fpsN:Int = 0;

	#if android
	static function onNativeKeyDown(code:lime.ui.KeyCode, mod:lime.ui.KeyModifier):Void
	{
		if (code == lime.ui.KeyCode.APP_CONTROL_BACK) Lib.application.window.onKeyDown.cancel();
	}

	static function onNativeKeyUp(code:lime.ui.KeyCode, mod:lime.ui.KeyModifier):Void
	{
		if (code == lime.ui.KeyCode.APP_CONTROL_BACK)
		{
			Lib.application.window.onKeyUp.cancel(); // evita que Lime mande la app a segundo plano
			backRequested = true;
		}
	}
	#end

	static var hbHidden:Bool = false;
	static var hbWasVisible:Bool = true;

	static function enabled():Bool
	{
		var st = FlxG.state;
		if (st == null) return false;
		if (Std.isOfType(st, states.PlayState))
		{
			var ps:states.PlayState = cast st;
			var sub = ps.subState != null; // pausa / game over
			// el hitbox de la cancion se oculta/desactiva mientras hay un submenu encima
			if (ps.hitbox != null)
			{
				if (sub && !hbHidden) { hbWasVisible = ps.hitbox.visible; hbHidden = true; }
				if (sub) { ps.hitbox.visible = false; ps.hitbox.active = false; }
				else if (hbHidden) { ps.hitbox.visible = hbWasVisible; ps.hitbox.active = true; hbHidden = false; }
			}
			// pantalla de resultados ("Press space button"): la cancion ya termino
			return sub || ps.endingSong;
		}
		hbHidden = false;
		return true;
	}

	static function press(code:Int):Void
	{
		Lib.current.stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, false, 0, code));
		pendingRelease.push({code: code, frames: 2});
	}

	static function flushReleases():Void
	{
		var i = pendingRelease.length;
		while (i-- > 0)
		{
			var p = pendingRelease[i];
			if (--p.frames <= 0)
			{
				Lib.current.stage.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_UP, true, false, 0, p.code));
				pendingRelease.splice(i, 1);
			}
		}
	}

	static function update():Void
	{
		flushReleases();

		// medidor de FPS en crash/trail.txt (solo dentro de una cancion), para saber si el lag es real
		if (FlxG.state is states.PlayState)
		{
			fpsT += FlxG.elapsed;
			fpsN++;
			if (fpsT >= 3)
			{
				ScriptLog.trail('fps ' + Math.round(fpsN / fpsT) + ' (limite ' + FlxG.updateFramerate + '/' + FlxG.drawFramerate + ', pref ' + backend.ClientPrefs.data.framerate + ')');
				fpsT = 0;
				fpsN = 0;
			}
		}

		if (backRequested)
		{
			backRequested = false;
			press(KEY_ESC); // menus: atras / cancion: pausa (ESC es BACK y PAUSE en los controles)
		}

		if (!enabled())
		{
			tracking = false;
			return;
		}

		var cur:FlxTouch = null;
		var count:Int = 0;
		for (t in FlxG.touches.list)
		{
			if (t.pressed)
			{
				count++;
				if (cur == null) cur = t;
			}
		}

		if (cur != null)
		{
			if (!tracking)
			{
				tracking = true;
				swiped = false;
				ax = cur.screenX;
				ay = cur.screenY;
				heldTime = 0;
				maxTouches = count;
				return;
			}

			heldTime += FlxG.elapsed;
			if (count > maxTouches) maxTouches = count;

			var st = Lib.current.stage;
			var step:Float = Math.min(st.stageWidth, st.stageHeight) * 0.09;
			var dx:Float = cur.screenX - ax;
			var dy:Float = cur.screenY - ay;

			if (Math.abs(dy) >= step && Math.abs(dy) >= Math.abs(dx))
			{
				var up:Bool = dy < 0;
				if (invert) up = !up;
				press(up ? KEY_DOWN : KEY_UP); // arrastrar hacia arriba = bajar la seleccion
				ax = cur.screenX;
				ay = cur.screenY;
				swiped = true;
			}
			else if (Math.abs(dx) >= step && Math.abs(dx) > Math.abs(dy))
			{
				var left:Bool = dx < 0;
				if (invert) left = !left;
				press(left ? KEY_RIGHT : KEY_LEFT); // arrastrar hacia la izquierda = avanzar
				ax = cur.screenX;
				ay = cur.screenY;
				swiped = true;
			}
		}
		else if (tracking)
		{
			tracking = false;
			if (!swiped)
			{
				if (maxTouches >= 2) press(KEY_ESC);
				else if (heldTime < 0.4) press(KEY_ENTER);
			}
		}
	}
}
