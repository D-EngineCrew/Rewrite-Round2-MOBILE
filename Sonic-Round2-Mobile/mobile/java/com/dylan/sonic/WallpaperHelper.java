package com.dylan.sonic;

import android.app.WallpaperManager;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.drawable.BitmapDrawable;
import android.graphics.drawable.Drawable;
import java.io.File;
import java.io.FileOutputStream;
import org.haxe.extension.Extension;

/** Guarda el wallpaper actual del telefono en el cache de la app y devuelve la ruta ("" si falla). */
public class WallpaperHelper extends Extension
{
	public static String saveToCache()
	{
		try
		{
			Context c = Extension.mainContext;
			Drawable d = WallpaperManager.getInstance(c).getDrawable();
			if (d == null) return "";
			Bitmap src;
			if (d instanceof BitmapDrawable) src = ((BitmapDrawable) d).getBitmap();
			else
			{
				int w = Math.max(1, d.getIntrinsicWidth()), h = Math.max(1, d.getIntrinsicHeight());
				src = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
				d.setBounds(0, 0, w, h);
				d.draw(new Canvas(src));
			}
			int max = 1600;
			float k = Math.min(1f, (float) max / Math.max(src.getWidth(), src.getHeight()));
			Bitmap out = k < 1f ? Bitmap.createScaledBitmap(src, Math.round(src.getWidth() * k), Math.round(src.getHeight() * k), true) : src;
			File f = new File(c.getCacheDir(), "wallpaper.jpg");
			FileOutputStream os = new FileOutputStream(f);
			out.compress(Bitmap.CompressFormat.JPEG, 90, os);
			os.close();
			return f.getAbsolutePath();
		}
		catch (Throwable t)
		{
			return "";
		}
	}
}
