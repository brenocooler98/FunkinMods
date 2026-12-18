package launcher.ui;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import launcher.RemoteAssets;

class Alphabet extends FlxSpriteGroup
{
	static final SYMBOLS:Map<String, String> = [
		"&" => "-andpersand-", "'" => "-apostraphie-", "\\" => "-back slash-", "," => "-comma-", "-" => "-dash-",
		"!" => "-exclamation point-", "/" => "-forward slash-", ">" => "-greater than-", "<" => "-less than-",
		"." => "-period-", "?" => "-question mark-", "\"" => "-start quote-", "♥" => "-heart-", "←" => "-left arrow-",
		"→" => "-right arrow-", "↑" => "-up arrow-", "↓" => "-down arrow-"
	];
	static inline final LINE_HEIGHT:Float = 74;
	static inline final SPACE_WIDTH:Float = 40;
	static var prefixes:Map<String, Bool>;

	public var text(default, set):String;
	public var size(default, null):Float;

	public function new(x:Float = 0, y:Float = 0, text:String = "", size:Float = 1)
	{
		super(x, y);
		this.size = size;
		this.text = text;
	}

	function set_text(value:String):String
	{
		text = value == null ? "" : value;
		rebuild();
		return text;
	}

	static function prefixFor(char:String, frames:FlxAtlasFrames):Null<String>
	{
		if (prefixes == null)
		{
			prefixes = [];
			for (frame in frames.frames)
				prefixes.set(~/\d{4}$/.replace(frame.name, ""), true);
		}
		if (SYMBOLS.exists(char))
			return prefixes.exists(SYMBOLS.get(char)) ? SYMBOLS.get(char) : null;
		var upper = char.toUpperCase();
		return prefixes.exists(upper) ? upper : null;
	}

	function rebuild():Void
	{
		var savedX = x;
		var savedY = y;
		for (member in members.copy())
		{
			remove(member, true);
			member.destroy();
		}
		x = savedX;
		y = savedY;
		var frames = RemoteAssets.atlas("fonts/bold");
		if (frames == null)
		{
			var fallback = Theme.text(0, 0, 0, text.toUpperCase(), Std.int(64 * size));
			fallback.borderSize = Math.max(2, 5 * size);
			add(fallback);
			return;
		}
		var cursor = 0.0;
		for (char in text.split(""))
		{
			if (char == " ")
			{
				cursor += SPACE_WIDTH * size;
				continue;
			}
			var prefix = prefixFor(char, frames);
			if (prefix == null)
			{
				var glyph = Theme.text(cursor, 0, 0, char, Std.int(64 * size));
				glyph.borderSize = Math.max(2, 5 * size);
				glyph.y = LINE_HEIGHT * size - glyph.height;
				add(glyph);
				cursor += glyph.width;
				continue;
			}
			var letter = new FlxSprite(cursor, 0);
			letter.frames = frames;
			letter.animation.addByPrefix("idle", prefix, 24, true);
			letter.animation.play("idle");
			letter.antialiasing = true;
			letter.scale.set(size, size);
			letter.updateHitbox();
			letter.y = LINE_HEIGHT * size - letter.height;
			add(letter);
			cursor += letter.width + 2 * size;
		}
	}

	public function tint(value:FlxColor):Void
	{
		for (member in members)
			if (!Std.isOfType(member, FlxText))
				member.color = value;
	}
}
