package launcher.states;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import launcher.GameRunner;
import launcher.RemoteAssets;
import launcher.Sfx;
import launcher.ui.Alphabet;
import launcher.ui.Pointer;
import launcher.ui.Theme;

typedef MenuItem =
{
	label:String,
	action:Void->Void
}

class MenuState extends FlxState
{
	var items:Array<MenuItem> = [];
	var texts:Array<Alphabet> = [];
	var selected:Int = 0;
	var bg:FlxSprite;
	var logo:FlxSprite;
	var status:FlxText;
	var statusTimer:Float = 0;
	var lastBeat:Int = -1;
	var locked:Bool = false;
	var uiCam:FlxCamera;

	override public function create():Void
	{
		super.create();
		FlxG.camera.bgColor = Theme.BG;
		uiCam = new FlxCamera();
		uiCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(uiCam, false);

		bg = new FlxSprite();
		var graphic = RemoteAssets.graphic("menuBG");
		if (graphic != null)
		{
			bg.loadGraphic(graphic);
			bg.setGraphicSize(FlxG.width * 1.12, 0);
			bg.updateHitbox();
			if (bg.height < FlxG.height * 1.12)
			{
				bg.setGraphicSize(0, FlxG.height * 1.12);
				bg.updateHitbox();
			}
		}
		else
		{
			bg.makeGraphic(FlxG.width, FlxG.height, Theme.YELLOW);
		}
		bg.screenCenter();
		bg.antialiasing = true;
		add(bg);

		var atlas = RemoteAssets.atlas("logoBumpin");
		logo = new FlxSprite(30, 40);
		if (atlas != null)
		{
			logo.frames = atlas;
			logo.animation.addByPrefix("bump", "logo bumpin", 24, false);
			logo.animation.play("bump");
			logo.scale.set(0.72, 0.72);
			logo.updateHitbox();
			logo.screenCenter(Y);
			logo.y -= 20;
		}
		else
		{
			logo.visible = false;
		}
		logo.antialiasing = true;
		add(logo);

		items.push({label: "Browse mods", action: () -> go(() -> new BrowseState())});
		items.push({label: "Installed", action: () -> go(() -> new InstalledState())});
		if (GameRunner.supported())
			items.push({label: "Play FNF", action: play});
		items.push({label: "Settings", action: () -> go(() -> new SettingsState())});

		var startY = (FlxG.height - items.length * 110) / 2 + 10;
		for (i in 0...items.length)
		{
			var text = new Alphabet(0, startY + i * 110, items[i].label, 0.95);
			text.x = FlxG.width - text.width - 70;
			texts.push(text);
			add(text);
			var targetX = text.x;
			text.x += 300;
			text.alpha = 0;
			FlxTween.tween(text, {x: targetX, alpha: 1}, 0.45, {ease: FlxEase.expoOut, startDelay: i * 0.06});
		}

		status = Theme.text(0, FlxG.height - 64, FlxG.width, "", 24, FlxColor.WHITE, CENTER);
		status.cameras = [uiCam];
		add(status);

		var hint = Theme.text(16, FlxG.height - 34, FlxG.width - 32, "FunkinMods Launcher  ·  mods from GameBanana", 18, FlxColor.WHITE, LEFT);
		hint.cameras = [uiCam];
		add(hint);

		changeSelection(0, false);
		uiCam.fade(FlxColor.BLACK, 0.25, true);
		Sfx.startMusic();
	}

	function go(next:Void->FlxState):Void
	{
		locked = true;
		uiCam.fade(FlxColor.BLACK, 0.25, false, () -> FlxG.switchState(next));
	}

	function play():Void
	{
		var error = GameRunner.launch();
		if (error != null)
		{
			showStatus(error, Theme.RED);
			Sfx.play("cancelMenu");
		}
		else
		{
			showStatus("Starting Friday Night Funkin'...", Theme.GREEN);
			Sfx.stopMusic();
		}
		locked = false;
	}

	function showStatus(message:String, color:FlxColor):Void
	{
		status.text = message;
		status.color = color;
		status.alpha = 1;
		statusTimer = 4;
	}

	function changeSelection(delta:Int, playSound:Bool = true):Void
	{
		if (items.length == 0)
			return;
		selected = (selected + delta + items.length) % items.length;
		if (playSound && delta != 0)
			Sfx.play("scrollMenu");
		for (i in 0...texts.length)
		{
			var active = i == selected;
			texts[i].tint(active ? FlxColor.WHITE : 0xFF8A7CA3);
		}
	}

	function confirm():Void
	{
		if (locked)
			return;
		locked = true;
		Sfx.play("confirmMenu");
		var chosen = texts[selected];
		FlxTween.tween(chosen, {"scale.x": 1.08, "scale.y": 1.08}, 0.08, {type: PINGPONG});
		var action = items[selected].action;
		new flixel.util.FlxTimer().start(0.35, _ -> action());
	}

	override public function update(elapsed:Float):Void
	{
		Pointer.update();
		super.update(elapsed);

		var beat = Math.floor(Sfx.beatTime());
		if (beat != lastBeat)
		{
			lastBeat = beat;
			if (logo.visible)
				logo.animation.play("bump", true);
			if (beat % 4 == 0)
				FlxG.camera.zoom = 1.02;
		}
		FlxG.camera.zoom += (1 - FlxG.camera.zoom) * Math.min(1, elapsed * 6);

		for (i in 0...texts.length)
		{
			var target = i == selected ? 1.0 : 0.7;
			texts[i].alpha += (target - texts[i].alpha) * Math.min(1, elapsed * 12);
		}

		if (statusTimer > 0)
		{
			statusTimer -= elapsed;
			if (statusTimer < 0.5)
				status.alpha = Math.max(0, statusTimer / 0.5);
		}

		if (locked)
			return;
		if (FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W)
			changeSelection(-1);
		if (FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S)
			changeSelection(1);
		if (FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE)
			confirm();

		for (i in 0...texts.length)
		{
			if (!FlxG.mouse.overlaps(texts[i], FlxG.camera))
				continue;
			if (FlxG.mouse.justMoved && i != selected)
				changeSelection(i - selected);
			if (Pointer.clicked())
			{
				if (i != selected)
					changeSelection(i - selected);
				confirm();
			}
		}
	}
}
