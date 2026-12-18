package launcher;

import flixel.FlxG;

class Sfx
{
	public static var bpm:Float = 102;

	public static function play(key:String, volume:Float = 1):Void
	{
		if (!Config.sounds)
			return;
		var sound = RemoteAssets.sound(key);
		if (sound != null)
			FlxG.sound.play(sound, volume);
	}

	public static function startMusic():Void
	{
		if (!Config.music)
			return;
		if (FlxG.sound.music != null && FlxG.sound.music.playing)
			return;
		var music = RemoteAssets.sound("freakyMenu");
		if (music == null)
			return;
		FlxG.sound.playMusic(music, 0);
		FlxG.sound.music.fadeIn(2, 0, 0.7);
	}

	public static function stopMusic():Void
	{
		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();
	}

	public static function beatTime():Float
	{
		var ms = (FlxG.sound.music != null && FlxG.sound.music.playing) ? FlxG.sound.music.time : FlxG.game.ticks;
		return ms / 1000 * (bpm / 60);
	}
}
