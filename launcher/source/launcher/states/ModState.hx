package launcher.states;

import flixel.FlxG;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import launcher.GameBanana;
import launcher.GameRunner;
import launcher.ModInstaller;
import launcher.Sfx;
import launcher.ui.Button;
import launcher.ui.ProgressBar;
import launcher.ui.RemoteImage;
import launcher.ui.Theme;
import lime.system.System;

using StringTools;

class ModState extends BaseState
{
	static inline final IMAGE_W:Int = 720;
	static inline final IMAGE_H:Int = 405;
	static inline final SIDE_X:Float = 786;
	static inline final SIDE_W:Int = 460;
	static inline final MAX_TEXT:Int = 3000;

	var entry:ModEntry;
	var details:ModDetails;
	var image:RemoteImage;
	var imageIndex:Int = 0;
	var imageCounter:FlxText;
	var loadingText:FlxText;
	var installButtons:Array<Button> = [];
	var progress:ProgressBar;
	var progressText:FlxText;
	var playButton:Button;
	var task:Null<InstallTask>;
	var taskFile:Null<ModFile>;

	public function new(entry:ModEntry)
	{
		super();
		this.entry = entry;
	}

	override public function create():Void
	{
		super.create();
		setupBase(entry.name.length > 22 ? entry.name.substr(0, 21) + "…" : entry.name);
		loadingText = Theme.text(0, 220, FlxG.width, "Loading mod...", 30, FlxColor.WHITE, CENTER);
		addContent(loadingText);
		load();
	}

	override function goBack():Void
	{
		if (task != null && !task.finished)
		{
			showToast("Wait for the install to finish", Theme.YELLOW);
			return;
		}
		switchTo(() -> new BrowseState(), true);
	}

	function load():Void
	{
		GameBanana.details(entry.id, data ->
		{
			if (!exists)
				return;
			details = data;
			loadingText.visible = false;
			build();
		}, message ->
			{
				if (!exists)
					return;
				loadingText.text = 'Could not load this mod\n$message';
				var retry = new Button((FlxG.width - 220) / 2, 330, 220, 64, "Retry", Theme.GREEN, FlxColor.BLACK, () ->
				{
					loadingText.text = "Loading mod...";
					load();
				});
				addContent(retry);
			});
	}

	function build():Void
	{
		var frame = Theme.panel(IMAGE_W + 12, IMAGE_H + 12, 0xFF000000, 16, 0);
		frame.setPosition(28, 14);
		addContent(frame);
		if (details.images.length > 0)
		{
			image = new RemoteImage(34, 20, IMAGE_W, IMAGE_H, details.images[0], false);
			addContent(image);
		}
		else
		{
			addContent(Theme.text(34, 20 + IMAGE_H / 2 - 16, IMAGE_W, "No screenshots", 26, Theme.MUTED, CENTER));
		}
		var y = 20.0 + IMAGE_H + 18;
		if (details.images.length > 1)
		{
			addContent(new Button(34, y, 90, 54, "<", Theme.PANEL_LIGHT, FlxColor.WHITE, () -> showImage(imageIndex - 1), 30));
			addContent(new Button(34 + IMAGE_W - 90, y, 90, 54, ">", Theme.PANEL_LIGHT, FlxColor.WHITE, () -> showImage(imageIndex + 1), 30));
			imageCounter = Theme.text(34, y + 12, IMAGE_W, "", 24, FlxColor.WHITE, CENTER);
			addContent(imageCounter);
			showImage(0);
			y += 74;
		}

		var text = details.text.length > 0 ? details.text : details.description;
		var truncated = text.length > MAX_TEXT;
		if (truncated)
			text = text.substr(0, MAX_TEXT).rtrim() + "…";
		if (text.length > 0)
		{
			addContent(Theme.text(34, y, IMAGE_W, "About", 30, Theme.YELLOW));
			y += 44;
			var body = Theme.text(34, y, IMAGE_W, text, 20, FlxColor.WHITE, LEFT, false);
			addContent(body);
			y += body.height + 16;
		}
		if (details.url.length > 0)
		{
			addContent(new Button(34, y, 330, 56, truncated ? "Read more on GameBanana" : "Open on GameBanana", Theme.YELLOW, FlxColor.BLACK,
				() -> System.openURL(details.url), 22));
			y += 80;
		}
		var leftBottom = y;

		var sy = 14.0;
		var name = Theme.text(SIDE_X, sy, SIDE_W, details.name, 34);
		addContent(name);
		sy += name.height + 6;
		var author = Theme.text(SIDE_X, sy, SIDE_W, 'by ${details.author}', 22, Theme.MUTED, LEFT, false);
		addContent(author);
		sy += author.height + 6;
		var meta = [details.category, details.version].filter(s -> s.length > 0).join("  ·  ");
		if (meta.length > 0)
		{
			var metaText = Theme.text(SIDE_X, sy, SIDE_W, meta, 20, Theme.CYAN, LEFT, false);
			addContent(metaText);
			sy += metaText.height + 6;
		}
		var stats = Theme.text(SIDE_X, sy, SIDE_W,
			'Downloads ${Theme.formatCount(details.downloads)}   Likes ${Theme.formatCount(details.likes)}   Views ${Theme.formatCount(details.views)}', 20,
			FlxColor.WHITE, LEFT, false);
		addContent(stats);
		sy += stats.height + 22;

		addContent(Theme.text(SIDE_X, sy, SIDE_W, "Files", 30, Theme.YELLOW));
		sy += 46;

		#if !ios
		if (!ModInstaller.canInstall())
		{
			var warn = Theme.text(SIDE_X, sy, SIDE_W, "Pick your mods folder in Settings to install mods.", 20, Theme.YELLOW, LEFT, false);
			addContent(warn);
			sy += warn.height + 8;
			addContent(new Button(SIDE_X, sy, 220, 52, "Settings", Theme.CYAN, FlxColor.BLACK, () -> switchTo(() -> new SettingsState())));
			sy += 70;
		}
		#end

		if (details.files.length == 0)
		{
			var none = Theme.text(SIDE_X, sy, SIDE_W, "This mod has no downloadable files.", 20, Theme.MUTED, LEFT, false);
			addContent(none);
			sy += none.height + 10;
		}
		for (file in details.files)
			sy = addFileRow(file, sy);

		progress = new ProgressBar(SIDE_X, sy + 4, SIDE_W, 30);
		progress.visible = false;
		addContent(progress);
		progressText = Theme.text(SIDE_X, sy + 42, SIDE_W, "", 20, FlxColor.WHITE, LEFT, false);
		addContent(progressText);
		playButton = new Button(SIDE_X, sy + 110, 240, 60, "Play FNF", Theme.GREEN, FlxColor.BLACK, () ->
		{
			var error = GameRunner.launch();
			if (error != null)
				showToast(error, Theme.RED);
			else
				Sfx.stopMusic();
		});
		playButton.visible = false;
		addContent(playButton);
		sy += 200;

		contentHeight = Math.max(leftBottom, sy) + 40;
	}

	function addFileRow(file:ModFile, y:Float):Float
	{
		var row = Theme.panel(SIDE_W, 112, Theme.PANEL, 14, 3);
		row.setPosition(SIDE_X, y);
		addContent(row);
		var name = file.name.length > 34 ? file.name.substr(0, 33) + "…" : file.name;
		addContent(Theme.text(SIDE_X + 16, y + 12, SIDE_W - 32, name, 20, FlxColor.WHITE, LEFT, false));
		var info = [Theme.formatBytes(file.size), '${Theme.formatCount(file.downloads)} downloads'];
		if (file.description.length > 0)
			info.push(file.description.length > 28 ? file.description.substr(0, 27) + "…" : file.description);
		addContent(Theme.text(SIDE_X + 16, y + 40, SIDE_W - 32, info.join("  ·  "), 16, Theme.MUTED, LEFT, false));

		#if ios
		var button = new Button(SIDE_X + SIDE_W - 196, y + 62, 180, 40, "Download", Theme.CYAN, FlxColor.BLACK, () -> System.openURL(file.url), 20);
		#else
		var supported = ModInstaller.isSupported(file);
		var button = new Button(SIDE_X + SIDE_W - 196, y + 62, 180, 40, supported ? "Install" : "Open", supported ? Theme.GREEN : Theme.CYAN,
			FlxColor.BLACK, () -> supported ? startInstall(file) : System.openURL(file.url), 20);
		button.enabled = !supported || ModInstaller.canInstall();
		installButtons.push(button);
		#end
		addContent(button);
		return y + 126;
	}

	function showImage(index:Int):Void
	{
		if (details.images.length == 0)
			return;
		imageIndex = (index + details.images.length) % details.images.length;
		if (image != null)
			image.load(details.images[imageIndex]);
		if (imageCounter != null)
			imageCounter.text = '${imageIndex + 1} / ${details.images.length}';
	}

	function startInstall(file:ModFile):Void
	{
		if (task != null && !task.finished)
			return;
		taskFile = file;
		for (button in installButtons)
			button.enabled = false;
		playButton.visible = false;
		progress.visible = true;
		progress.value = 0;
		progressText.color = FlxColor.WHITE;
		progressText.text = "Downloading...";
		task = ModInstaller.install(file, details.name);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (image != null && !typing() && details != null && details.images.length > 1)
		{
			if (FlxG.keys.justPressed.LEFT)
				showImage(imageIndex - 1);
			if (FlxG.keys.justPressed.RIGHT)
				showImage(imageIndex + 1);
		}
		if (task == null)
			return;
		task.mutex.acquire();
		var stage = task.stage;
		var value = task.progress;
		var error = task.error;
		var unsupported = task.unsupported;
		var folders = task.folders.copy();
		task.mutex.release();
		progress.value = value;
		switch (stage)
		{
			case Downloading:
				progressText.text = 'Downloading... ${Math.round(value * 100)}%';
			case Extracting:
				progressText.text = 'Installing... ${Math.round(value * 100)}%';
			case Done:
				task = null;
				Sfx.play("confirmMenu");
				progressText.color = Theme.GREEN;
				progressText.text = 'Installed to mods/${folders.join(", mods/")}';
				playButton.visible = GameRunner.supported();
				for (button in installButtons)
					button.enabled = true;
			case Failed:
				task = null;
				Sfx.play("cancelMenu");
				progress.visible = false;
				progressText.color = Theme.RED;
				progressText.text = error;
				for (button in installButtons)
					button.enabled = true;
				if (unsupported && taskFile != null)
				{
					var url = taskFile.url;
					showToast("Opening the download in your browser", Theme.YELLOW);
					System.openURL(url);
				}
		}
	}
}
