package launcher;

import flixel.util.FlxSave;

class Config
{
	public static var gameDir:String = "";
	public static var androidPackage:String = "";
	public static var androidModsDir:String = "";
	public static var music:Bool = true;
	public static var sounds:Bool = true;

	static var save:FlxSave;

	public static function load():Void
	{
		save = new FlxSave();
		save.bind("config", "FunkinModsLauncher");
		var data:Dynamic = save.data;
		if (data.gameDir != null)
			gameDir = data.gameDir;
		if (data.androidPackage != null)
			androidPackage = data.androidPackage;
		if (data.androidModsDir != null)
			androidModsDir = data.androidModsDir;
		if (data.music != null)
			music = data.music;
		if (data.sounds != null)
			sounds = data.sounds;
	}

	public static function flush():Void
	{
		if (save == null)
			return;
		var data:Dynamic = save.data;
		data.gameDir = gameDir;
		data.androidPackage = androidPackage;
		data.androidModsDir = androidModsDir;
		data.music = music;
		data.sounds = sounds;
		save.flush();
	}
}
