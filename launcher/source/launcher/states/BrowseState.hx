package launcher.states;

import flixel.FlxG;
import flixel.text.FlxInputText;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import launcher.GameBanana;
import launcher.Sfx;
import launcher.ui.Button;
import launcher.ui.ModCapsule;
import launcher.ui.Pointer;
import launcher.ui.Theme;

using StringTools;

class BrowseState extends BaseState
{
	static inline final TOP_PADDING:Float = 104;
	static inline final GAP:Float = 26;
	static var lastFeed:Feed = VSLICE;
	static var lastQuery:String = "";

	var feed:Feed;
	var query:String;
	var page:Int = 0;
	var loading:Bool = false;
	var complete:Bool = false;
	var token:Int = 0;
	var capsules:Array<ModCapsule> = [];
	var seen:Map<Int, Bool> = [];
	var selected:Int = -1;
	var tabs:Map<String, Button> = [];
	var input:FlxInputText;
	var status:FlxText;

	override public function create():Void
	{
		super.create();
		setupBase("Browse");
		feed = lastFeed;
		query = lastQuery;

		var tabX = FlxG.width - 24.0;
		var tabList:Array<{id:Feed, label:String}> = [
			{id: UPDATED, label: "Updated"},
			{id: NEW, label: "New"},
			{id: TOP, label: "Top"},
			{id: VSLICE, label: "V-Slice"}
		];
		for (tab in tabList)
		{
			var width = Std.int(Math.max(110, tab.label.length * 17 + 40));
			tabX -= width + 12;
			var id = tab.id;
			var button = new Button(tabX, 32, width, 54, tab.label, Theme.PANEL_LIGHT, FlxColor.WHITE, () -> selectFeed(id), 24);
			tabs.set(tab.id, button);
			add(button);
		}

		input = new FlxInputText(34, 24, 760, query, 28, FlxColor.BLACK, FlxColor.WHITE);
		input.font = launcher.RemoteAssets.fontName;
		input.fieldBorderThickness = 3;
		input.fieldBorderColor = FlxColor.BLACK;
		input.maxChars = 80;
		input.onEnter.add(_ -> submitSearch());
		addContent(input);
		addContent(new Button(812, 18, 170, 56, "Search", Theme.CYAN, FlxColor.BLACK, submitSearch, 26));
		var clear = new Button(996, 18, 160, 56, "Clear", Theme.PANEL_LIGHT, FlxColor.WHITE, () ->
		{
			input.text = "";
			if (query.length > 0)
				selectFeed(feed == null ? VSLICE : feed);
		}, 24);
		addContent(clear);

		status = Theme.text(0, 0, FlxG.width, "", 24, Theme.MUTED, CENTER, true);
		addContent(status);

		if (query.length > 0)
			reset();
		else
			selectFeed(feed);
	}

	override function typing():Bool
	{
		return input != null && input.hasFocus;
	}

	function submitSearch():Void
	{
		var text = input.text.trim();
		if (text.length < 2)
		{
			showToast("Type at least 2 letters to search", Theme.YELLOW);
			return;
		}
		input.endFocus();
		query = text;
		lastQuery = text;
		reset();
	}

	function selectFeed(id:Feed):Void
	{
		feed = id;
		lastFeed = id;
		query = "";
		lastQuery = "";
		reset();
	}

	function reset():Void
	{
		token++;
		page = 0;
		complete = false;
		loading = false;
		selected = -1;
		for (capsule in capsules)
		{
			remove(capsule, true);
			capsule.destroy();
		}
		capsules = [];
		seen.clear();
		scrollY = 0;
		scrollVelocity = 0;
		for (id => button in tabs)
			button.alpha = query.length == 0 && id == (feed : String) ? 1 : 0.55;
		layoutStatus();
		loadPage();
	}

	function loadPage():Void
	{
		if (loading || complete)
			return;
		loading = true;
		var current = token;
		var next = page + 1;
		setStatus("Loading mods...");
		var done = (entries:Array<ModEntry>, isComplete:Bool) ->
		{
			if (current != token)
				return;
			loading = false;
			page = next;
			var added = 0;
			for (entry in entries)
			{
				if (seen.exists(entry.id))
					continue;
				seen.set(entry.id, true);
				addCapsule(entry);
				added++;
			}
			complete = isComplete || added == 0;
			if (capsules.length == 0)
				setStatus(query.length > 0 ? 'No mods found for "$query"' : "No mods found");
			else
				setStatus(complete ? '${capsules.length} mods' : "Scroll for more");
			if (selected == -1 && capsules.length > 0 && FlxG.keys.pressed.ANY == false)
				select(0, false);
		};
		var fail = (message:String) ->
		{
			if (current != token)
				return;
			loading = false;
			complete = true;
			setStatus('Could not reach GameBanana: $message');
		};
		if (query.length > 0)
			GameBanana.search(query, next, done, fail);
		else
			GameBanana.feed(feed, next, done, fail);
	}

	function addCapsule(entry:ModEntry):Void
	{
		var index = capsules.length;
		var col = index % 2;
		var row = Std.int(index / 2);
		var x = 34 + col * (ModCapsule.WIDTH + 32);
		var y = TOP_PADDING + row * (ModCapsule.HEIGHT + GAP);
		var capsule = new ModCapsule(x, y, entry, index);
		capsules.push(capsule);
		addContent(capsule);
		BaseState.easeIn(cast capsule, (index % 15) * 0.03);
		contentHeight = y + ModCapsule.HEIGHT + 110;
		layoutStatus();
	}

	function layoutStatus():Void
	{
		var rows = Math.ceil(capsules.length / 2);
		status.y = TOP_PADDING + rows * (ModCapsule.HEIGHT + GAP) + 10;
		contentHeight = status.y + 90;
	}

	function setStatus(text:String):Void
	{
		status.text = text;
	}

	function select(index:Int, sound:Bool = true):Void
	{
		if (capsules.length == 0)
			return;
		index = Std.int(Math.max(0, Math.min(capsules.length - 1, index)));
		if (selected >= 0 && selected < capsules.length)
			capsules[selected].selected = false;
		if (sound && index != selected)
			Sfx.play("scrollMenu");
		selected = index;
		var capsule = capsules[selected];
		capsule.selected = true;
		var row = Std.int(selected / 2);
		var top = TOP_PADDING + row * (ModCapsule.HEIGHT + GAP);
		ensureVisible(top, top + ModCapsule.HEIGHT);
	}

	function open(capsule:ModCapsule):Void
	{
		Sfx.play("confirmMenu");
		var entry = capsule.entry;
		switchTo(() -> new ModState(entry));
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (leaving)
			return;

		if (!loading && !complete && scrollY + contentCam.height > contentHeight - 400)
			loadPage();

		if (!typing() && capsules.length > 0)
		{
			if (FlxG.keys.justPressed.RIGHT)
				select(selected + 1);
			if (FlxG.keys.justPressed.LEFT)
				select(selected - 1);
			if (FlxG.keys.justPressed.DOWN)
				select(selected + 2);
			if (FlxG.keys.justPressed.UP)
				select(selected - 2);
			if (FlxG.keys.justPressed.ENTER && selected >= 0)
				open(capsules[selected]);
		}

		if (Pointer.clicked() && contentPointerActive())
		{
			var point = Pointer.world(contentCam);
			for (i in 0...capsules.length)
			{
				var capsule = capsules[i];
				if (point.x >= capsule.x && point.x <= capsule.x + ModCapsule.WIDTH && point.y >= capsule.y && point.y <= capsule.y + ModCapsule.HEIGHT)
				{
					select(i, false);
					open(capsule);
					break;
				}
			}
			point.put();
		}
	}
}
