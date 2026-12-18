package launcher.ui;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.util.FlxColor;
import launcher.GameBanana.ModEntry;

class ModCapsule extends FlxSpriteGroup
{
	public static inline final WIDTH:Int = 590;
	public static inline final HEIGHT:Int = 164;

	public var entry(default, null):ModEntry;
	public var selected(default, set):Bool = false;

	var highlight:FlxSprite;

	public function new(x:Float, y:Float, entry:ModEntry, index:Int)
	{
		super(x, y);
		this.entry = entry;
		var accent = Theme.ACCENTS[index % Theme.ACCENTS.length];

		var shadow = Theme.panel(WIDTH, HEIGHT, FlxColor.BLACK, 20, 0);
		shadow.y = 6;
		add(shadow);
		highlight = Theme.panel(WIDTH, HEIGHT, Theme.PANEL, 20, 5, accent);
		highlight.visible = false;
		add(highlight);
		var face = Theme.panel(WIDTH, HEIGHT, Theme.PANEL, 20, 3);
		add(face);
		highlight.ID = 1;
		face.ID = 2;

		var thumbBack = Theme.panel(256, 144, Theme.PANEL_LIGHT, 12, 0);
		thumbBack.setPosition(10, 10);
		add(thumbBack);
		if (entry.rated)
		{
			var label = Theme.text(10, 70, 256, "Content rated", 20, FlxColor.WHITE, CENTER);
			add(label);
		}
		else
		{
			add(new RemoteImage(10, 10, 256, 144, entry.thumb));
		}

		var name = entry.name.length > 46 ? entry.name.substr(0, 45) + "…" : entry.name;
		var title = Theme.text(282, 10, WIDTH - 296, name, 26);
		add(title);
		var author = Theme.text(282, 10 + Math.min(title.height, 72) + 2, WIDTH - 296, 'by ${entry.author}', 19, Theme.MUTED, LEFT, false);
		add(author);
		var details = [entry.category, entry.version].filter(s -> s != null && s.length > 0).join("  ·  ");
		if (details.length > 0)
			add(Theme.text(282, author.y + author.height + 2, WIDTH - 296, details, 17, accent, LEFT, false));
		var stats = 'Likes ${Theme.formatCount(entry.likes)}' + (entry.views > 0 ? '   Views ${Theme.formatCount(entry.views)}' : "");
		add(Theme.text(282, HEIGHT - 34, WIDTH - 296, stats, 17, FlxColor.WHITE, LEFT, false));
	}

	function set_selected(value:Bool):Bool
	{
		selected = value;
		highlight.visible = value;
		for (member in members)
			if (member.ID == 2)
				member.visible = !value;
		return value;
	}
}
