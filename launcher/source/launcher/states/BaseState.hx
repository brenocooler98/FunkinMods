package launcher.states;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import launcher.RemoteAssets;
import launcher.Sfx;
import launcher.ui.Alphabet;
import launcher.ui.Button;
import launcher.ui.Pointer;
import launcher.ui.Theme;

class BaseState extends FlxState
{
	public static inline final HEADER:Int = 118;

	var contentCam:FlxCamera;
	var uiCam:FlxCamera;
	var bg:FlxSprite;
	var title:Alphabet;
	var backButton:Button;
	var toast:FlxText;
	var toastTimer:Float = 0;

	var scrollY:Float = 0;
	var scrollVelocity:Float = 0;
	var contentHeight:Float = 0;
	var dragging:Bool = false;
	var leaving:Bool = false;

	function setupBase(titleText:String, showBack:Bool = true, background:String = "menuDesat", tint:FlxColor = 0xFF5B2A86):Void
	{
		FlxG.camera.bgColor = Theme.BG;
		contentCam = new FlxCamera(0, HEADER, FlxG.width, FlxG.height - HEADER);
		contentCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(contentCam, false);
		uiCam = new FlxCamera();
		uiCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(uiCam, false);

		var graphic = RemoteAssets.graphic(background);
		bg = new FlxSprite();
		if (graphic != null)
		{
			bg.loadGraphic(graphic);
			bg.setGraphicSize(FlxG.width * 1.1, 0);
			bg.updateHitbox();
			if (bg.height < FlxG.height * 1.1)
			{
				bg.setGraphicSize(0, FlxG.height * 1.1);
				bg.updateHitbox();
			}
			bg.screenCenter();
			bg.color = tint;
		}
		else
		{
			bg.makeGraphic(FlxG.width, FlxG.height, Theme.BG);
		}
		bg.antialiasing = true;
		bg.scrollFactor.set();
		add(bg);

		var headerBar = new FlxSprite(0, 0).makeGraphic(FlxG.width, HEADER, 0xE6170B26);
		headerBar.scrollFactor.set();
		add(headerBar);
		var headerLine = new FlxSprite(0, HEADER - 3).makeGraphic(FlxG.width, 3, FlxColor.BLACK);
		headerLine.scrollFactor.set();
		add(headerLine);

		if (showBack)
		{
			backButton = new Button(24, 30, 64, 58, "<", Theme.RED, FlxColor.WHITE, goBack, 34);
			add(backButton);
		}
		title = new Alphabet(showBack ? 108 : 32, 22, titleText, 0.75);
		add(title);

		toast = Theme.text(0, FlxG.height - 70, FlxG.width, "", 26, FlxColor.WHITE, CENTER);
		toast.cameras = [uiCam];
		toast.alpha = 0;
		add(toast);

		uiCam.fade(FlxColor.BLACK, 0.25, true);
		Sfx.startMusic();
	}

	function addContent<T:FlxBasic>(object:T):T
	{
		object.cameras = [contentCam];
		add(object);
		return object;
	}

	function showToast(message:String, color:FlxColor = FlxColor.WHITE):Void
	{
		toast.text = message;
		toast.color = color;
		toast.alpha = 1;
		toastTimer = 3;
	}

	function goBack():Void
	{
		switchTo(() -> new MenuState(), true);
	}

	function switchTo(next:Void->FlxState, back:Bool = false):Void
	{
		if (leaving)
			return;
		leaving = true;
		if (back)
			Sfx.play("cancelMenu");
		uiCam.fade(FlxColor.BLACK, 0.2, false, () -> FlxG.switchState(next));
	}

	function ensureVisible(top:Float, bottom:Float):Void
	{
		var view = contentCam.height;
		if (top - 20 < scrollY)
			scrollY = top - 20;
		else if (bottom + 20 > scrollY + view)
			scrollY = bottom + 20 - view;
		clampScroll();
	}

	function clampScroll():Void
	{
		var max = Math.max(0, contentHeight - contentCam.height);
		if (scrollY < 0)
			scrollY = 0;
		if (scrollY > max)
			scrollY = max;
	}

	function contentPointerActive():Bool
	{
		return FlxG.mouse.viewY > HEADER;
	}

	override public function update(elapsed:Float):Void
	{
		Pointer.update();
		super.update(elapsed);

		if (!leaving)
		{
			#if android
			if (FlxG.android.justReleased.BACK)
				goBack();
			#end
			if (FlxG.keys.justPressed.ESCAPE && !typing())
				goBack();
		}

		if (FlxG.mouse.wheel != 0)
			scrollVelocity -= FlxG.mouse.wheel * 900;
		if (FlxG.mouse.justPressed)
			dragging = contentPointerActive();
		if (dragging && FlxG.mouse.pressed)
		{
			var delta = FlxG.mouse.deltaViewY;
			scrollY -= delta;
			scrollVelocity = elapsed > 0 ? -delta / elapsed * 0.6 : 0;
		}
		else
		{
			if (FlxG.mouse.justReleased)
				dragging = false;
			scrollY += scrollVelocity * elapsed;
			scrollVelocity *= Math.pow(0.04, elapsed);
			if (Math.abs(scrollVelocity) < 5)
				scrollVelocity = 0;
		}
		if (!typing())
		{
			if (FlxG.keys.justPressed.PAGEDOWN)
				scrollY += contentCam.height * 0.8;
			if (FlxG.keys.justPressed.PAGEUP)
				scrollY -= contentCam.height * 0.8;
		}
		clampScroll();
		contentCam.scroll.y = scrollY;

		if (toastTimer > 0)
		{
			toastTimer -= elapsed;
			if (toastTimer < 0.5)
				toast.alpha = Math.max(0, toastTimer / 0.5);
		}
	}

	function typing():Bool
	{
		return false;
	}

	override public function destroy():Void
	{
		FlxTween.globalManager.clear();
		super.destroy();
	}

	static function easeIn(object:FlxSprite, delay:Float = 0):Void
	{
		var targetY = object.y;
		object.y += 30;
		object.alpha = 0;
		FlxTween.tween(object, {y: targetY, alpha: 1}, 0.35, {ease: FlxEase.backOut, startDelay: delay});
	}
}
