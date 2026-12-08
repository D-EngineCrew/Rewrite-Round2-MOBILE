package mobile;

import flixel.FlxG;
import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.PixelSnapping;
import openfl.display.Shape;
import openfl.geom.Point;
import flixel.FlxCamera;
import openfl.display.Shader;
import openfl.events.Event;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
#if android
import lime.system.JNI;
#end

/**
 * Simula en Android lo que el mod hace en Windows con la ventana:
 *  - "Ventana transparente": el color 0x131313 del juego se vuelve transparente y se ve
 *    tu fondo de pantalla (wallpaper) detras, a pantalla completa.
 *  - "Ventana que se mueve": el juego se desplaza/tiembla encima del wallpaper.
 *
 * Uso desde Lua:
 *   setPropertyFromClass('mobile.WindowFX', 'transparent', true)
 *   callMethodFromClass('mobile.WindowFX', 'kick', {dx, dy})
 *   setPropertyFromClass('mobile.WindowFX', 'win.x', valor)   -- (reemplaza application.window.x)
 */
@:keep
class WindowFX
{
	/** Ventana falsa: los scripts que hacian application.window.x/y/width/height escriben aqui. */
	public static var win:FakeWindow = new FakeWindow();

	/** Reemplazo inofensivo de Lib.current.stage para los tweens de stageWidth/stageHeight (no deben tocar la pantalla real). */
	public static var stageDummy:Dynamic = {stageWidth: 820.0, stageHeight: 720.0};

	/** Pixeles de escritorio -> pixeles de pantalla del cel. Ajustalo si el temblor es muy fuerte/debil. */
	public static var pxScale:Float = 0.35;
	/** Maximo desplazamiento permitido (fraccion del ancho/alto de pantalla). */
	public static var maxShake:Float = 0.22;

	public static var transparent(default, set):Bool = false;

	static var inited:Bool = false;
	static var wall:Bitmap;
	static var filter:BitmapFilter;
	static var savedFilters:Array<BitmapFilter> = null;
	static var offX:Float = 0;
	static var offY:Float = 0;
	static var moved:Bool = false;

	public static function init():Void
	{
		if (inited) return;
		inited = true;
		try
		{
			wall = new Bitmap(loadWallpaper(), PixelSnapping.NEVER, true);
			wall.visible = false;
			Lib.current.addChildAt(wall, 0);
			filter = new ShaderFilter(new ChromaKeyShader());
			Lib.current.stage.addEventListener(Event.RESIZE, function(_) layoutWall());
			Lib.current.stage.addEventListener(Event.ENTER_FRAME, onFrame);
			FlxG.signals.preStateSwitch.add(reset);
			FlxG.signals.postUpdate.add(hideSongHitbox);
			layoutWall();
		}
		catch (e:Dynamic)
		{
			trace('[WindowFX] init fallo: $e');
		}
	}

	/** Mueve la "ventana" (en pixeles de escritorio, se escala con pxScale). */
	public static function kick(dx:Float, dy:Float):Void
	{
		offX = dx * pxScale;
		offY = dy * pxScale;
		clampOffsets();
	}

	public static function reset():Void
	{
		transparent = false;
		offX = offY = 0;
		win.origin(null, null);
	}

	/** Lo usa FakeWindow cuando un script escribe window.x / window.y. */
	public static function setFromWindow(x:Null<Float>, y:Null<Float>):Void
	{
		if (x != null) offX = (x - win.originX) * pxScale;
		if (y != null) offY = (y - win.originY) * pxScale;
		clampOffsets();
	}

	static function clampOffsets():Void
	{
		var st = Lib.current.stage;
		var mx = st.stageWidth * maxShake;
		var my = st.stageHeight * maxShake;
		offX = Math.max(-mx, Math.min(mx, offX));
		offY = Math.max(-my, Math.min(my, offY));
	}

	static function set_transparent(v:Bool):Bool
	{
		if (!inited || v == transparent) return transparent = v;
		transparent = v;
		var g = FlxG.game;
		if (g != null)
		{
			if (v)
			{
				savedFilters = g.filters;
				g.filters = [filter];
			}
			else
			{
				g.filters = (savedFilters != null) ? savedFilters : [];
				savedFilters = null;
			}
		}
		return v;
	}

	static function onFrame(_):Void
	{
		var g = FlxG.game;
		if (g == null || wall == null) return;
		var shaking = Math.abs(offX) > 0.5 || Math.abs(offY) > 0.5;
		wall.visible = true; // siempre se ve tu fondo en las barras / alrededor de la ventana
		applyCrop(g);
		if (shaking)
		{
			var bx = (FlxG.scaleMode != null) ? FlxG.scaleMode.offset.x : 0;
			var by = (FlxG.scaleMode != null) ? FlxG.scaleMode.offset.y : 0;
			g.x = bx + offX;
			g.y = by + offY;
			moved = true;
		}
		else if (moved)
		{
			g.x = (FlxG.scaleMode != null) ? FlxG.scaleMode.offset.x : 0;
			g.y = (FlxG.scaleMode != null) ? FlxG.scaleMode.offset.y : 0;
			moved = false;
		}
	}

	/** El hitbox de la cancion sigue recibiendo toques pero no se dibuja (los botones de colores estorbaban). */
	static function hideSongHitbox():Void
	{
		var st = FlxG.state;
		if (st == null || !Std.isOfType(st, states.PlayState)) return;
		var hb:Dynamic = Reflect.getProperty(st, 'hitbox');
		if (hb != null && hb.visible) hb.visible = false;
	}

	static var cropMask:Shape = null;
	static var lastCrop:String = '';

	/** Recorta las camaras del juego a la "ventana" (ej. 820x720) para que no se vea el contenido extra. */
	static function applyCrop(g:flixel.FlxGame):Void
	{
		try
		{
			var sm = FlxG.scaleMode;
			var active = Std.isOfType(sm, MobileCropScaleMode)
				&& (MobileCropScaleMode.winW < FlxG.initialWidth || MobileCropScaleMode.winH < FlxG.initialHeight);

			var skip:Array<FlxCamera> = [];
			var st:flixel.FlxState = FlxG.state;
			if (st != null)
			{
				if (st.subState != null && Reflect.hasField(st.subState, 'hitboxCam')) {}
				var hc:FlxCamera = Reflect.getProperty(st, 'hitboxCam');
				if (hc != null) skip.push(hc);
				if (st.subState != null)
				{
					var hs:FlxCamera = Reflect.getProperty(st.subState, 'hitboxCam');
					if (hs != null) skip.push(hs);
				}
			}

			// el hitbox (1280 de ancho) se centra sobre la ventana simulada
			var hbx:Float = active ? (MobileCropScaleMode.winW - FlxG.initialWidth) / 2 : 0;
			for (hc in skip) if (hc.x != hbx) hc.x = hbx;

			// la ventana muestra siempre el centro del mundo de 1280x720: se ignoran los -230 de los scripts
			if (Std.isOfType(sm, MobileCropScaleMode))
			{
				var cx:Float = (MobileCropScaleMode.winW - FlxG.initialWidth) / 2;
				var cy:Float = (MobileCropScaleMode.winH - FlxG.initialHeight) / 2;
				for (cam in FlxG.cameras.list)
				{
					if (cam == null || skip.indexOf(cam) >= 0) continue;
					if (cam.x != cx) cam.x = cx;
					if (cam.y != cy) cam.y = cy;
				}
			}

			var p0:Point = null;
			var p1:Point = null;
			if (active)
			{
				p0 = g.localToGlobal(new Point(0, 0));
				p1 = g.localToGlobal(new Point(MobileCropScaleMode.winW * sm.scale.x, MobileCropScaleMode.winH * sm.scale.y));
			}

			// UNA sola mascara sobre el contenedor de camaras (antes habia una por camara: mucho mas lento).
			// El hitbox de la cancion esta oculto, asi que no importa que tambien quede recortado.
			var cont:openfl.display.Sprite = @:privateAccess g._inputContainer;
			if (cont != null)
			{
				if (!active)
				{
					if (cropMask != null)
					{
						cont.mask = null;
						if (cropMask.parent != null) cropMask.parent.removeChild(cropMask);
						cropMask = null;
						lastCrop = '';
					}
				}
				else
				{
					if (cropMask == null)
					{
						cropMask = new Shape();
						Lib.current.addChild(cropMask);
						cont.mask = cropMask;
						lastCrop = '';
					}
					var key:String = Math.round(p0.x) + ',' + Math.round(p0.y) + ',' + Math.round(p1.x) + ',' + Math.round(p1.y);
					if (key != lastCrop) // solo se redibuja si cambio (redibujar cada cuadro era lo que mas pesaba)
					{
						lastCrop = key;
						cropMask.graphics.clear();
						cropMask.graphics.beginFill(0xFFFFFF, 1);
						cropMask.graphics.drawRect(p0.x, p0.y, p1.x - p0.x, p1.y - p0.y);
						cropMask.graphics.endFill();
					}
				}
			}
		}
		catch (e:Dynamic) {}
	}

	static function layoutWall():Void
	{
		if (wall == null || wall.bitmapData == null) return;
		var st = Lib.current.stage;
		var s = Math.max(st.stageWidth / wall.bitmapData.width, st.stageHeight / wall.bitmapData.height); // "cover"
		wall.scaleX = wall.scaleY = s;
		wall.x = (st.stageWidth - wall.bitmapData.width * s) / 2;
		wall.y = (st.stageHeight - wall.bitmapData.height * s) / 2;
	}

	static function loadWallpaper():BitmapData
	{
		#if android
		try
		{
			var save = JNI.createStaticMethod("com/dylan/sonic/WallpaperHelper", "saveToCache", "()Ljava/lang/String;");
			var path:String = save();
			if (path != null && path != "" && sys.FileSystem.exists(path))
			{
				var bd = BitmapData.fromFile(path);
				if (bd != null) return bd;
			}
		}
		catch (e:Dynamic)
		{
			trace('[WindowFX] no pude leer el wallpaper: $e');
		}
		#end
		return fallbackDesktop();
	}

	/** Si no hay permiso para leer el wallpaper: un "escritorio" oscuro con degradado. */
	static function fallbackDesktop():BitmapData
	{
		var w = 640, h = 360;
		var bd = new BitmapData(w, h, false, 0xFF0B1030);
		for (y in 0...h)
		{
			var t = y / h;
			var r = Std.int(10 + 40 * t), g = Std.int(16 + 20 * t), b = Std.int(48 + 90 * (1 - t));
			bd.fillRect(new openfl.geom.Rectangle(0, y, w, 1), 0xFF000000 | (r << 16) | (g << 8) | b);
		}
		return bd;
	}
}

@:keep
class FakeWindow
{
	public var originX:Float = 0;
	public var originY:Float = 0;
	var _x:Float = 0;
	var _y:Float = 0;

	/** Ancho/alto de la ventana simulada (los scripts los animan para agrandarla hasta pantalla completa). */
	public var width(get, set):Float;
	public var height(get, set):Float;
	public var opacity:Float = 1;
	public var borderless:Bool = false;
	public var title:String = "";

	public var x(get, set):Float;
	public var y(get, set):Float;

	public function new() {}

	function get_width():Float return MobileCropScaleMode.winW;
	function get_height():Float return MobileCropScaleMode.winH;

	function set_width(v:Float):Float
	{
		MobileCropScaleMode.winW = Std.int(Math.max(64, Math.min(FlxG.initialWidth, v)));
		remeasure();
		return v;
	}

	function set_height(v:Float):Float
	{
		MobileCropScaleMode.winH = Std.int(Math.max(64, Math.min(FlxG.initialHeight, v)));
		remeasure();
		return v;
	}

	static function remeasure():Void
	{
		if (FlxG.scaleMode != null && Std.isOfType(FlxG.scaleMode, MobileCropScaleMode))
		{
			var st = Lib.current.stage;
			FlxG.scaleMode.onMeasure(st.stageWidth, st.stageHeight);
		}
	}


	/** En el cel el "centro" de la ventana es 0: los scripts mandan coordenadas y se usan como desplazamiento. */
	public function origin(ox:Null<Float>, oy:Null<Float>):Void
	{
		originX = ox == null ? 0 : ox;
		originY = oy == null ? 0 : oy;
		_x = _y = 0;
	}

	function get_x():Float return _x;
	function get_y():Float return _y;

	function set_x(v:Float):Float
	{
		_x = v;
		WindowFX.setFromWindow(v, null);
		return v;
	}

	function set_y(v:Float):Float
	{
		_y = v;
		WindowFX.setFromWindow(null, v);
		return v;
	}
}

/** Convierte el color 0x131313 en transparente (igual que SetLayeredWindowAttributes en Windows). */
class ChromaKeyShader extends Shader
{
	@:glFragmentSource('
		#pragma header
		void main()
		{
			vec4 c = texture2D(bitmap, openfl_TextureCoordv);
			vec3 key = vec3(19.0 / 255.0);
			float d = distance(c.rgb / max(c.a, 0.0001), key);
			float a = smoothstep(0.02, 0.06, d);
			gl_FragColor = c * a;
		}
	')
	public function new()
	{
		super();
	}
}
