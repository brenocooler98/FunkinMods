package launcher.ui;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.util.FlxColor;

class ProgressBar extends FlxSpriteGroup
{
	public var value(default, set):Float = 0;

	var fill:FlxSprite;
	var maxWidth:Int;

	public function new(x:Float, y:Float, width:Int, height:Int, color:FlxColor = Theme.GREEN)
	{
		super(x, y);
		add(Theme.panel(width, height, 0xFF0D0616, Math.min(12, height / 2), 3));
		maxWidth = width - 10;
		fill = new FlxSprite(5, 5).makeGraphic(maxWidth, height - 10, color);
		fill.origin.set(0, 0);
		add(fill);
		value = 0;
	}

	function set_value(v:Float):Float
	{
		value = Math.max(0, Math.min(1, v));
		fill.scale.x = Math.max(0.001, value);
		return value;
	}
}
