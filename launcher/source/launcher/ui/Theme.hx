package launcher.ui;

import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import launcher.RemoteAssets;

class Theme
{
	public static inline final PURPLE:FlxColor = 0xFFC24B99;
	public static inline final CYAN:FlxColor = 0xFF00FFFF;
	public static inline final GREEN:FlxColor = 0xFF12FA05;
	public static inline final RED:FlxColor = 0xFFF9393F;
	public static inline final YELLOW:FlxColor = 0xFFFDE871;
	public static inline final BG:FlxColor = 0xFF170B26;
	public static inline final PANEL:FlxColor = 0xFF22113A;
	public static inline final PANEL_LIGHT:FlxColor = 0xFF2E1850;
	public static inline final MUTED:FlxColor = 0xFFC9B8E6;
	public static final ACCENTS:Array<FlxColor> = [PURPLE, CYAN, GREEN, RED];

	public static function text(x:Float, y:Float, width:Float, value:String, size:Int, color:FlxColor = FlxColor.WHITE,
			align:FlxTextAlign = LEFT, outline:Bool = true):FlxText
	{
		var label = new FlxText(x, y, width, value, size);
		label.setFormat(RemoteAssets.fontName, size, color, align, outline ? OUTLINE : NONE, FlxColor.BLACK);
		label.borderSize = outline ? Math.max(1, size / 12) : 0;
		label.antialiasing = true;
		return label;
	}

	public static function panel(width:Int, height:Int, color:FlxColor, radius:Float = 18, border:Float = 3, borderColor:FlxColor = FlxColor.BLACK):FlxSprite
	{
		var sprite = new FlxSprite();
		sprite.makeGraphic(width, height, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(sprite, 0, 0, width, height, radius * 2, radius * 2, borderColor);
		if (border > 0)
			FlxSpriteUtil.drawRoundRect(sprite, border, border, width - border * 2, height - border * 2, (radius - border) * 2, (radius - border) * 2, color);
		sprite.antialiasing = true;
		return sprite;
	}

	public static function formatCount(value:Float):String
	{
		if (value >= 1000000)
			return trimDecimal(value / 1000000) + "M";
		if (value >= 1000)
			return trimDecimal(value / 1000) + "K";
		return Std.string(Std.int(value));
	}

	public static function formatBytes(bytes:Float):String
	{
		if (bytes <= 0)
			return "0 B";
		var units = ["B", "KB", "MB", "GB"];
		var index = 0;
		var value = bytes;
		while (value >= 1024 && index < units.length - 1)
		{
			value /= 1024;
			index++;
		}
		return (index == 0 ? Std.string(Std.int(value)) : trimDecimal(value)) + " " + units[index];
	}

	static function trimDecimal(value:Float):String
	{
		var rounded = Math.round(value * 10) / 10;
		return rounded == Math.floor(rounded) ? Std.string(Std.int(rounded)) : Std.string(rounded);
	}
}
