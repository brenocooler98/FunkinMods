package launcher.ui;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxPoint;

class Pointer
{
	public static var dragged(default, null):Bool = false;
	static var startY:Float = 0;
	static var startX:Float = 0;

	public static function update():Void
	{
		if (FlxG.mouse.justPressed)
		{
			dragged = false;
			startX = FlxG.mouse.viewX;
			startY = FlxG.mouse.viewY;
		}
		else if (FlxG.mouse.pressed && !dragged)
		{
			if (Math.abs(FlxG.mouse.viewY - startY) > 14 || Math.abs(FlxG.mouse.viewX - startX) > 14)
				dragged = true;
		}
	}

	public static function clicked():Bool
	{
		return FlxG.mouse.justReleased && !dragged;
	}

	public static function world(camera:FlxCamera):FlxPoint
	{
		return FlxG.mouse.getWorldPosition(camera);
	}
}
