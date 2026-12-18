package launcher.ui;

import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.math.FlxRect;
import launcher.RemoteAssets;

class RemoteImage extends FlxSprite
{
	public var boxWidth(default, null):Float;
	public var boxHeight(default, null):Float;
	public var cover:Bool;

	var url:String;
	var drawX:Float = 0;
	var drawY:Float = 0;
	var appear:Float = 1;

	public function new(x:Float, y:Float, width:Float, height:Float, ?url:String, cover:Bool = true)
	{
		super(x, y);
		boxWidth = width;
		boxHeight = height;
		this.cover = cover;
		antialiasing = true;
		visible = false;
		load(url);
	}

	public function load(url:String):Void
	{
		this.url = url;
		visible = false;
		if (url == null)
			return;
		RemoteAssets.image(url, graphic ->
		{
			if (!exists || this.url != url)
				return;
			apply(graphic);
		});
	}

	function apply(graphic:FlxGraphic):Void
	{
		loadGraphic(graphic);
		origin.set(0, 0);
		offset.set(0, 0);
		var gw = graphic.width;
		var gh = graphic.height;
		var s = cover ? Math.max(boxWidth / gw, boxHeight / gh) : Math.min(boxWidth / gw, boxHeight / gh);
		scale.set(s, s);
		width = boxWidth;
		height = boxHeight;
		if (cover)
		{
			var cw = boxWidth / s;
			var ch = boxHeight / s;
			var cx = (gw - cw) / 2;
			var cy = (gh - ch) / 2;
			clipRect = FlxRect.get(cx, cy, cw, ch);
			drawX = -cx * s;
			drawY = -cy * s;
		}
		else
		{
			clipRect = null;
			drawX = (boxWidth - gw * s) / 2;
			drawY = (boxHeight - gh * s) / 2;
		}
		offset.set(-drawX, -drawY);
		visible = true;
		alpha = 0;
		appear = 0;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (appear < 1)
		{
			appear = Math.min(1, appear + elapsed * 4);
			alpha = appear;
		}
	}
}
