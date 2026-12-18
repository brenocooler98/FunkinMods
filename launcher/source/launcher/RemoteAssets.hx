package launcher;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.system.FlxAssets;
import haxe.crypto.Md5;
import haxe.io.Path;
import lime.system.System;
import openfl.display.BitmapData;
import openfl.media.Sound;
import openfl.text.Font;
import sys.FileSystem;
import sys.io.File;

typedef PendingImage =
{
	url:String,
	callbacks:Array<FlxGraphic->Void>
}

class RemoteAssets
{
	public static var fontName(default, null):String = FlxAssets.FONT_DEFAULT;
	public static var cacheDir(default, null):String;

	static final IMAGE_KEYS:Array<String> = ["menuBG", "menuDesat", "logoBumpin", "fonts/bold"];
	static final ATLAS_KEYS:Array<String> = ["logoBumpin", "fonts/bold"];
	static final SOUND_KEYS:Array<String> = ["scrollMenu", "confirmMenu", "cancelMenu"];
	static final MAX_IMAGE_REQUESTS:Int = 6;

	static var graphics:Map<String, FlxGraphic> = [];
	static var atlases:Map<String, FlxAtlasFrames> = [];
	static var xmls:Map<String, String> = [];
	static var sounds:Map<String, Sound> = [];
	static var remoteImages:Map<String, FlxGraphic> = [];
	static var imageQueue:Array<PendingImage> = [];
	static var imagePending:Map<String, PendingImage> = [];
	static var activeImageRequests:Int = 0;

	public static function init():Void
	{
		cacheDir = Path.addTrailingSlash(Path.join([System.applicationStorageDirectory, "cache"]));
		try
		{
			if (!FileSystem.exists(cacheDir))
				FileSystem.createDirectory(cacheDir);
		}
		catch (e:Dynamic) {}
	}

	public static function cachePath(url:String):String
	{
		var clean = url.split("?")[0];
		var ext = Path.extension(clean);
		return cacheDir + Md5.encode(url) + (ext.length > 0 && ext.length < 6 ? '.$ext' : "");
	}

	public static function fetchFile(url:String, onDone:String->Void, onFail:String->Void):Void
	{
		var path = cachePath(url);
		if (FileSystem.exists(path))
		{
			onDone(path);
			return;
		}
		Http.getBytes(url, bytes ->
		{
			try
			{
				File.saveBytes(path, bytes);
			}
			catch (e:Dynamic)
			{
				onFail("Could not write to the cache folder");
				return;
			}
			onDone(path);
		}, onFail);
	}

	public static function preload(onProgress:(Int, Int) -> Void, onDone:Void->Void):Void
	{
		var jobs:Array<{url:String, apply:String->Void}> = [];
		for (key in IMAGE_KEYS)
			jobs.push({url: Paths.image(key), apply: path -> loadGraphicFile(key, path)});
		for (key in ATLAS_KEYS)
			jobs.push({url: Paths.xml(key), apply: path -> xmls.set(key, stripBom(File.getContent(path)))});
		for (key in SOUND_KEYS)
			jobs.push({url: Paths.sound(key), apply: path -> sounds.set(key, Sound.fromFile(path))});
		jobs.push({url: Paths.music("freakyMenu"), apply: path -> sounds.set("freakyMenu", Sound.fromFile(path))});
		jobs.push({url: Paths.uiFont("FunkinOptions.otf"), apply: registerFont});

		var finished = 0;
		var total = jobs.length;
		onProgress(0, total);
		for (job in jobs)
		{
			fetchFile(job.url, path ->
			{
				try
				{
					job.apply(path);
				}
				catch (e:Dynamic) {}
				finished++;
				onProgress(finished, total);
				if (finished == total)
					onDone();
			}, _ ->
			{
				finished++;
				onProgress(finished, total);
				if (finished == total)
					onDone();
			});
		}
	}

	static function stripBom(text:String):String
	{
		return StringTools.startsWith(text, "\u{FEFF}") ? text.substr(1) : text;
	}

	static function loadGraphicFile(key:String, path:String):Void
	{
		var bitmap = BitmapData.fromFile(path);
		if (bitmap == null)
			return;
		var graphic = FlxGraphic.fromBitmapData(bitmap, false, 'remote:$key');
		graphic.persist = true;
		graphic.destroyOnNoUse = false;
		graphics.set(key, graphic);
	}

	static function registerFont(path:String):Void
	{
		var font = Font.fromFile(path);
		if (font == null)
			return;
		Font.registerFont(font);
		fontName = font.fontName;
	}

	public static function graphic(key:String):Null<FlxGraphic>
	{
		return graphics.get(key);
	}

	public static function atlas(key:String):Null<FlxAtlasFrames>
	{
		if (atlases.exists(key))
			return atlases.get(key);
		var graphic = graphics.get(key);
		var xml = xmls.get(key);
		if (graphic == null || xml == null)
			return null;
		var frames:FlxAtlasFrames = null;
		try
		{
			frames = FlxAtlasFrames.fromSparrow(graphic, xml);
		}
		catch (e:Dynamic) {}
		if (frames != null)
			atlases.set(key, frames);
		return frames;
	}

	public static function sound(key:String):Null<Sound>
	{
		return sounds.get(key);
	}

	public static function image(url:String, onDone:FlxGraphic->Void):Void
	{
		if (url == null || url.length == 0)
			return;
		var cached = remoteImages.get(url);
		if (cached != null)
		{
			onDone(cached);
			return;
		}
		var pending = imagePending.get(url);
		if (pending != null)
		{
			pending.callbacks.push(onDone);
			return;
		}
		pending = {url: url, callbacks: [onDone]};
		imagePending.set(url, pending);
		imageQueue.push(pending);
		pumpImages();
	}

	static function pumpImages():Void
	{
		while (activeImageRequests < MAX_IMAGE_REQUESTS && imageQueue.length > 0)
		{
			var job = imageQueue.shift();
			activeImageRequests++;
			fetchFile(job.url, path ->
			{
				activeImageRequests--;
				imagePending.remove(job.url);
				var bitmap:BitmapData = null;
				try
				{
					bitmap = BitmapData.fromFile(path);
				}
				catch (e:Dynamic) {}
				if (bitmap != null)
				{
					var graphic = FlxGraphic.fromBitmapData(bitmap, false, 'remote:${job.url}');
					graphic.persist = true;
					graphic.destroyOnNoUse = false;
					remoteImages.set(job.url, graphic);
					for (callback in job.callbacks)
						callback(graphic);
				}
				else
				{
					try
					{
						FileSystem.deleteFile(path);
					}
					catch (e:Dynamic) {}
				}
				pumpImages();
			}, _ ->
			{
				activeImageRequests--;
				imagePending.remove(job.url);
				pumpImages();
			});
		}
	}

	public static function cacheSize():Float
	{
		var total = 0.0;
		if (cacheDir == null || !FileSystem.exists(cacheDir))
			return total;
		for (file in FileSystem.readDirectory(cacheDir))
		{
			var path = cacheDir + file;
			if (!FileSystem.isDirectory(path))
				total += FileSystem.stat(path).size;
		}
		return total;
	}

	public static function clearImageCache():Void
	{
		if (cacheDir == null || !FileSystem.exists(cacheDir))
			return;
		var keep = new Map<String, Bool>();
		for (key in IMAGE_KEYS)
			keep.set(cachePath(Paths.image(key)), true);
		for (key in ATLAS_KEYS)
			keep.set(cachePath(Paths.xml(key)), true);
		for (key in SOUND_KEYS)
			keep.set(cachePath(Paths.sound(key)), true);
		keep.set(cachePath(Paths.music("freakyMenu")), true);
		keep.set(cachePath(Paths.uiFont("FunkinOptions.otf")), true);
		for (file in FileSystem.readDirectory(cacheDir))
		{
			var path = cacheDir + file;
			if (FileSystem.isDirectory(path) || keep.exists(path))
				continue;
			try
			{
				FileSystem.deleteFile(path);
			}
			catch (e:Dynamic) {}
		}
	}
}
