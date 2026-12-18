package launcher.states;

import flixel.FlxG;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import launcher.GameRunner;
import launcher.ModInstaller;
import launcher.Sfx;
import launcher.ui.Button;
import launcher.ui.Theme;

class InstalledState extends BaseState
{
	var rows:Array<flixel.FlxBasic> = [];
	var pendingDelete:Null<String> = null;
	var pendingTimer:Float = 0;
	var needsRebuild:Bool = false;

	override public function create():Void
	{
		super.create();
		setupBase("Installed");
		if (GameRunner.supported())
			add(new Button(FlxG.width - 254, 32, 230, 54, "Play FNF", Theme.GREEN, FlxColor.BLACK, () ->
			{
				var error = GameRunner.launch();
				if (error != null)
					showToast(error, Theme.RED);
				else
					Sfx.stopMusic();
			}, 24));
		build();
	}

	function build():Void
	{
		for (row in rows)
		{
			remove(row, true);
			row.destroy();
		}
		rows = [];
		var dir = ModInstaller.modsDir();
		var y = 24.0;
		#if ios
		push(Theme.text(60, y, FlxG.width - 120, "On iOS, mods are downloaded through your browser and can't be installed into FNF from here.", 26, FlxColor.WHITE, CENTER));
		contentHeight = 200;
		return;
		#end
		if (dir == null)
		{
			push(Theme.text(60, y, FlxG.width - 120, "Pick your mods folder in Settings first.", 28, FlxColor.WHITE, CENTER));
			push(new Button((FlxG.width - 240) / 2, y + 70, 240, 60, "Settings", Theme.CYAN, FlxColor.BLACK, () -> switchTo(() -> new SettingsState())));
			contentHeight = 220;
			return;
		}
		push(Theme.text(34, y, FlxG.width - 68, dir, 20, Theme.MUTED, LEFT, false));
		y += 44;
		var mods = ModInstaller.listInstalled();
		if (mods.length == 0)
		{
			push(Theme.text(60, y + 40, FlxG.width - 120, "No V-Slice mods installed yet.", 28, FlxColor.WHITE, CENTER));
			push(new Button((FlxG.width - 300) / 2, y + 110, 300, 60, "Browse mods", Theme.GREEN, FlxColor.BLACK, () -> switchTo(() -> new BrowseState())));
			contentHeight = y + 220;
			return;
		}
		for (mod in mods)
		{
			var panel = Theme.panel(FlxG.width - 68, 104, Theme.PANEL, 16, 3);
			panel.setPosition(34, y);
			push(panel);
			var title = mod.title + (mod.version.length > 0 ? '  v${mod.version}' : "");
			push(Theme.text(56, y + 14, FlxG.width - 420, title.length > 60 ? title.substr(0, 59) + "…" : title, 26));
			var sub = 'mods/${mod.folder}' + (mod.description.length > 0 ? "  ·  " + mod.description : "");
			push(Theme.text(56, y + 56, FlxG.width - 420, sub.length > 90 ? sub.substr(0, 89) + "…" : sub, 18, Theme.MUTED, LEFT, false));
			var folder = mod.folder;
			var button:Button = null;
			button = new Button(FlxG.width - 254, y + 24, 190, 56, "Delete", Theme.RED, FlxColor.WHITE, () ->
			{
				if (pendingDelete != folder)
				{
					pendingDelete = folder;
					pendingTimer = 3;
					button.setText("Sure?");
					showToast('Tap again to delete ${mod.title}', Theme.YELLOW);
					return;
				}
				pendingDelete = null;
				if (ModInstaller.uninstall(mod))
				{
					showToast('Deleted ${mod.title}', Theme.GREEN);
					needsRebuild = true;
				}
				else
				{
					showToast("Could not delete this mod", Theme.RED);
				}
			}, 24);
			push(button);
			y += 122;
		}
		contentHeight = y + 40;
	}

	function push(object:flixel.FlxBasic):Void
	{
		rows.push(object);
		addContent(object);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (pendingDelete != null)
		{
			pendingTimer -= elapsed;
			if (pendingTimer <= 0)
			{
				pendingDelete = null;
				needsRebuild = true;
			}
		}
		if (needsRebuild)
		{
			needsRebuild = false;
			build();
		}
	}
}
