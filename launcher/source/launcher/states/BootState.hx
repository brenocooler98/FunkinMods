package launcher.states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import launcher.Config;
import launcher.RemoteAssets;
import launcher.ui.ProgressBar;
import launcher.ui.Theme;

class BootState extends FlxState
{
	var bar:ProgressBar;
	var status:FlxText;

	override public function create():Void
	{
		super.create();
		FlxG.camera.bgColor = Theme.BG;
		FlxG.autoPause = false;
		FlxG.mouse.useSystemCursor = true;
		Config.load();
		RemoteAssets.init();

		var heading = Theme.text(0, FlxG.height / 2 - 110, FlxG.width, "FunkinMods Launcher", 54, FlxColor.WHITE, CENTER);
		add(heading);
		status = Theme.text(0, FlxG.height / 2 + 40, FlxG.width, "Getting FNF assets...", 24, Theme.MUTED, CENTER);
		add(status);
		bar = new ProgressBar((FlxG.width - 560) / 2, FlxG.height / 2 - 10, 560, 34);
		add(bar);

		RemoteAssets.preload((done, total) ->
		{
			bar.value = total > 0 ? done / total : 1;
			status.text = 'Getting FNF assets... $done/$total';
		}, () ->
			{
				status.text = "Ready!";
				FlxG.camera.fade(FlxColor.BLACK, 0.3, false, () -> FlxG.switchState(() -> new MenuState()));
			});
	}
}
