package launcher.states;

import flixel.FlxG;
import flixel.text.FlxInputText;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import launcher.AndroidBridge;
import launcher.Config;
import launcher.GameRunner;
import launcher.ModInstaller;
import launcher.RemoteAssets;
import launcher.Sfx;
import launcher.ui.Button;
import launcher.ui.Theme;

using StringTools;

class SettingsState extends BaseState
{
	var inputs:Array<FlxInputText> = [];
	var gameStatus:FlxText;
	var storageStatus:FlxText;
	var musicButton:Button;
	var soundButton:Button;
	var cacheButton:Button;
	var gameInput:FlxInputText;
	var refreshTimer:Float = 0;

	override public function create():Void
	{
		super.create();
		setupBase("Settings");
		var y = 24.0;

		#if (desktop && sys)
		y = section("FNF game folder", y);
		y = note("The folder that has Funkin.exe (or Funkin.app / Funkin). Mods install into its mods folder.", y);
		gameInput = input(34, y, 880, Config.gameDir, text ->
		{
			Config.gameDir = text.trim();
			Config.flush();
			updateGameStatus();
		});
		addContent(new Button(934, y - 6, 220, 58, "Browse", Theme.CYAN, FlxColor.BLACK, browseFolder, 24));
		y += 66;
		gameStatus = Theme.text(34, y, FlxG.width - 68, "", 20, FlxColor.WHITE, LEFT, false);
		addContent(gameStatus);
		y += 56;
		#elseif android
		y = section("FNF app", y);
		y = note("Package name of the FNF build to open with Play FNF, for example the one from your port's APK.", y);
		input(34, y, 880, Config.androidPackage, text ->
		{
			Config.androidPackage = text.trim();
			Config.flush();
		});
		y += 80;
		y = section("Mods folder", y);
		y = note("Full path of the mods folder your FNF build reads, for example /storage/emulated/0/.YourPort/mods", y);
		input(34, y, 1100, Config.androidModsDir, text ->
		{
			Config.androidModsDir = text.trim();
			Config.flush();
		});
		y += 76;
		storageStatus = Theme.text(34, y + 14, 760, "", 20, FlxColor.WHITE, LEFT, false);
		addContent(storageStatus);
		addContent(new Button(820, y, 330, 56, "Allow storage access", Theme.YELLOW, FlxColor.BLACK, () -> AndroidBridge.requestStorageAccess(), 22));
		y += 96;
		#elseif ios
		y = section("iOS", y);
		y = note("iOS doesn't let apps write into other apps, so mods open in your browser to download. Import them into your FNF build from the Files app.", y);
		y += 20;
		#end

		y = section("Audio", y);
		musicButton = new Button(34, y, 260, 58, "", Theme.PANEL_LIGHT, FlxColor.WHITE, () ->
		{
			Config.music = !Config.music;
			Config.flush();
			if (Config.music)
				Sfx.startMusic();
			else
				Sfx.stopMusic();
			updateToggles();
		}, 24);
		addContent(musicButton);
		soundButton = new Button(314, y, 260, 58, "", Theme.PANEL_LIGHT, FlxColor.WHITE, () ->
		{
			Config.sounds = !Config.sounds;
			Config.flush();
			updateToggles();
		}, 24);
		addContent(soundButton);
		y += 96;

		y = section("Storage", y);
		cacheButton = new Button(34, y, 420, 58, "", Theme.PANEL_LIGHT, FlxColor.WHITE, () ->
		{
			RemoteAssets.clearImageCache();
			updateCache();
			showToast("Image cache cleared", Theme.GREEN);
		}, 22);
		addContent(cacheButton);
		y += 96;

		contentHeight = y + 40;
		updateToggles();
		updateCache();
		updateGameStatus();
		updateStorage();
	}

	function section(label:String, y:Float):Float
	{
		addContent(Theme.text(34, y, FlxG.width - 68, label, 30, Theme.YELLOW));
		return y + 44;
	}

	function note(text:String, y:Float):Float
	{
		var label = Theme.text(34, y, FlxG.width - 68, text, 18, Theme.MUTED, LEFT, false);
		addContent(label);
		return y + label.height + 12;
	}

	function input(x:Float, y:Float, width:Int, value:String, onChange:String->Void):FlxInputText
	{
		var field = new FlxInputText(x, y, width, value, 24, FlxColor.BLACK, FlxColor.WHITE);
		field.font = RemoteAssets.fontName;
		field.fieldBorderThickness = 3;
		field.fieldBorderColor = FlxColor.BLACK;
		field.onTextChange.add((text, _) -> onChange(text));
		inputs.push(field);
		addContent(field);
		return field;
	}

	override function typing():Bool
	{
		for (field in inputs)
			if (field.hasFocus)
				return true;
		return false;
	}

	function browseFolder():Void
	{
		#if (desktop && sys)
		var dialog = new lime.ui.FileDialog();
		dialog.onSelect.add(path ->
		{
			Config.gameDir = path;
			Config.flush();
			gameInput.text = path;
			updateGameStatus();
		});
		dialog.browse(OPEN_DIRECTORY, null, Config.gameDir.length > 0 ? Config.gameDir : null, "Pick your FNF folder");
		#end
	}

	function updateGameStatus():Void
	{
		if (gameStatus == null)
			return;
		if (Config.gameDir.trim().length == 0)
		{
			gameStatus.text = "No folder picked yet";
			gameStatus.color = Theme.MUTED;
			return;
		}
		var exe = GameRunner.executable();
		if (exe != null)
		{
			gameStatus.text = 'Found ${haxe.io.Path.withoutDirectory(exe)}  ·  mods go to ${ModInstaller.modsDir()}';
			gameStatus.color = Theme.GREEN;
		}
		else
		{
			gameStatus.text = "Funkin executable not found in this folder";
			gameStatus.color = Theme.RED;
		}
	}

	function updateStorage():Void
	{
		if (storageStatus == null)
			return;
		var granted = AndroidBridge.hasStorageAccess();
		storageStatus.text = granted ? "Storage access granted" : "Storage access needed to install mods";
		storageStatus.color = granted ? Theme.GREEN : Theme.YELLOW;
	}

	function updateToggles():Void
	{
		musicButton.setText('Music: ${Config.music ? "On" : "Off"}');
		soundButton.setText('Sounds: ${Config.sounds ? "On" : "Off"}');
	}

	function updateCache():Void
	{
		cacheButton.setText('Clear image cache (${Theme.formatBytes(RemoteAssets.cacheSize())})');
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		refreshTimer -= elapsed;
		if (refreshTimer <= 0)
		{
			refreshTimer = 1.5;
			updateStorage();
		}
	}
}
