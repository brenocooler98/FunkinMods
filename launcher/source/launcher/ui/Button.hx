package launcher.ui;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import launcher.Sfx;

class Button extends FlxSpriteGroup
{
	public var onClick:Null<Void->Void>;
	public var enabled(default, set):Bool = true;
	public var label(default, null):FlxText;

	var shadow:FlxSprite;
	var face:FlxSprite;
	var pressedInside:Bool = false;
	var hovered:Bool = false;

	public function new(x:Float, y:Float, width:Int, height:Int, text:String, color:FlxColor = Theme.GREEN, textColor:FlxColor = FlxColor.BLACK,
			?onClick:Void->Void, textSize:Int = 0)
	{
		super(x, y);
		this.onClick = onClick;
		shadow = Theme.panel(width, height, FlxColor.BLACK, Math.min(16, height / 2), 0);
		shadow.y = 5;
		add(shadow);
		face = Theme.panel(width, height, color, Math.min(16, height / 2), 3);
		add(face);
		var size = textSize > 0 ? textSize : Std.int(Math.min(30, height * 0.48));
		label = Theme.text(0, 0, width - 16, text, size, textColor, CENTER, false);
		label.x = 8;
		label.y = (height - label.height) / 2;
		add(label);
	}

	function set_enabled(value:Bool):Bool
	{
		enabled = value;
		alpha = value ? 1 : 0.45;
		return value;
	}

	public function setText(value:String):Void
	{
		label.text = value;
		label.y = face.y + (face.height - label.height) / 2;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (!visible || !enabled)
		{
			pressedInside = false;
			return;
		}
		var cam = face.camera;
		var over = FlxG.mouse.overlaps(face, cam);
		if (over && !hovered && !FlxG.mouse.pressed)
			face.color = 0xFFEEEEEE;
		if (!over && hovered)
			face.color = FlxColor.WHITE;
		hovered = over;
		if (FlxG.mouse.justPressed && over)
			pressedInside = true;
		var down = pressedInside && FlxG.mouse.pressed && over;
		face.offset.y = down ? -3 : 0;
		label.offset.y = down ? -3 : 0;
		if (FlxG.mouse.justReleased)
		{
			var fire = pressedInside && over && Pointer.clicked();
			pressedInside = false;
			face.offset.y = 0;
			label.offset.y = 0;
			if (fire)
				trigger();
		}
	}

	public function trigger():Void
	{
		if (!enabled)
			return;
		Sfx.play("confirmMenu", 0.6);
		if (onClick != null)
			onClick();
	}
}
