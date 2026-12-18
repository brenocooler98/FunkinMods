package launcher;

using StringTools;

typedef ModEntry =
{
	id:Int,
	name:String,
	author:String,
	category:String,
	thumb:Null<String>,
	likes:Int,
	views:Int,
	version:String,
	tags:Array<String>,
	rated:Bool
}

typedef ModFile =
{
	id:Int,
	name:String,
	size:Float,
	downloads:Int,
	url:String,
	description:String
}

typedef ModDetails =
{
	id:Int,
	name:String,
	author:String,
	category:String,
	description:String,
	text:String,
	images:Array<String>,
	files:Array<ModFile>,
	downloads:Int,
	likes:Int,
	views:Int,
	url:String,
	version:String
}

enum abstract Feed(String) to String
{
	var TOP = "top";
	var NEW = "new";
	var UPDATED = "updated";
	var VSLICE = "vslice";
}

class GameBanana
{
	public static inline final GAME_ID:Int = 8694;
	public static inline final PER_PAGE:Int = 15;
	static inline final API:String = "https://gamebanana.com/apiv11";

	public static function feed(feed:Feed, page:Int, onDone:(Array<ModEntry>, Bool) -> Void, onFail:String->Void):Void
	{
		switch (feed)
		{
			case TOP:
				Http.getJson('$API/Game/$GAME_ID/TopSubs', data ->
				{
					var list:Array<Dynamic> = Std.isOfType(data, Array) ? data : [];
					onDone([for (r in list) if (str(r, "_sModelName") == "Mod") parseRecord(r)], true);
				}, onFail);
			case VSLICE:
				search("v-slice", page, onDone, onFail);
			default:
				var sort = feed == NEW ? "new" : "updated";
				Http.getJson('$API/Game/$GAME_ID/Subfeed?_nPage=$page&_sSort=$sort&_csvModelInclusions=Mod', data -> parseList(data, onDone), onFail);
		}
	}

	public static function search(query:String, page:Int, onDone:(Array<ModEntry>, Bool) -> Void, onFail:String->Void):Void
	{
		var url = '$API/Util/Search/Results?_sModelName=Mod&_sOrder=best_match&_idGameRow=$GAME_ID'
			+ '&_sSearchString=${query.urlEncode()}&_csvFields=name,description,article,attribs,studio,owner,credits&_nPage=$page';
		Http.getJson(url, data -> parseList(data, onDone), onFail);
	}

	public static function details(id:Int, onDone:ModDetails->Void, onFail:String->Void):Void
	{
		Http.getJson('$API/Mod/$id/ProfilePage', data ->
		{
			var images:Array<String> = [];
			var media:Dynamic = field(data, "_aPreviewMedia");
			var list:Array<Dynamic> = media != null ? field(media, "_aImages") : null;
			if (list != null)
				for (image in list)
					images.push(str(image, "_sBaseUrl") + "/" + str(image, "_sFile"));
			var files:Array<ModFile> = [];
			var rawFiles:Array<Dynamic> = field(data, "_aFiles");
			if (rawFiles != null)
				for (file in rawFiles)
					files.push({
						id: int(file, "_idRow"),
						name: str(file, "_sFile"),
						size: num(file, "_nFilesize"),
						downloads: int(file, "_nDownloadCount"),
						url: str(file, "_sDownloadUrl"),
						description: str(file, "_sDescription")
					});
			var category:Dynamic = field(data, "_aCategory");
			var submitter:Dynamic = field(data, "_aSubmitter");
			onDone({
				id: int(data, "_idRow"),
				name: str(data, "_sName"),
				author: submitter != null ? str(submitter, "_sName") : "Unknown",
				category: category != null ? str(category, "_sName") : "",
				description: str(data, "_sDescription"),
				text: stripHtml(str(data, "_sText")),
				images: images,
				files: files,
				downloads: int(data, "_nDownloadCount"),
				likes: int(data, "_nLikeCount"),
				views: int(data, "_nViewCount"),
				url: str(data, "_sProfileUrl"),
				version: str(data, "_sVersion")
			});
		}, onFail);
	}

	static function parseList(data:Dynamic, onDone:(Array<ModEntry>, Bool) -> Void):Void
	{
		var records:Array<Dynamic> = field(data, "_aRecords");
		var meta:Dynamic = field(data, "_aMetadata");
		var entries = records == null ? [] : [for (r in records) if (str(r, "_sModelName") == "" || str(r, "_sModelName") == "Mod") parseRecord(r)];
		var complete = (meta != null && field(meta, "_bIsComplete") == true) || entries.length < PER_PAGE;
		onDone(entries, complete);
	}

	static function parseRecord(r:Dynamic):ModEntry
	{
		var submitter:Dynamic = field(r, "_aSubmitter");
		var sub:Dynamic = field(r, "_aSubCategory");
		var root:Dynamic = field(r, "_aRootCategory");
		var thumb = str(r, "_sThumbnailUrl");
		if (thumb == "")
			thumb = str(r, "_sImageUrl");
		if (thumb == "")
		{
			var media:Dynamic = field(r, "_aPreviewMedia");
			var images:Array<Dynamic> = media != null ? field(media, "_aImages") : null;
			if (images != null && images.length > 0)
			{
				var first = images[0];
				var file = str(first, "_sFile220");
				if (file == "")
					file = str(first, "_sFile");
				thumb = str(first, "_sBaseUrl") + "/" + file;
			}
		}
		var tags:Array<String> = [];
		var rawTags:Array<Dynamic> = field(r, "_aTags");
		if (rawTags != null)
			for (tag in rawTags)
				tags.push(Std.isOfType(tag, String) ? tag : str(tag, "_sTitle") + ": " + str(tag, "_sValue"));
		return {
			id: int(r, "_idRow"),
			name: str(r, "_sName"),
			author: submitter != null ? str(submitter, "_sName") : "Unknown",
			category: sub != null ? str(sub, "_sName") : (root != null ? str(root, "_sName") : ""),
			thumb: thumb == "" ? null : thumb,
			likes: int(r, "_nLikeCount"),
			views: int(r, "_nViewCount"),
			version: str(r, "_sVersion"),
			tags: tags,
			rated: field(r, "_bHasContentRatings") == true
		};
	}

	public static function isVSlice(entry:ModEntry):Bool
	{
		var haystack = (entry.name + " " + entry.category + " " + entry.tags.join(" ")).toLowerCase();
		for (needle in ["v-slice", "vslice", "v slice", "base game", "(base)", "polymod"])
			if (haystack.contains(needle))
				return true;
		return false;
	}

	public static function stripHtml(html:String):String
	{
		if (html == null)
			return "";
		var text = ~/<br\s*\/?>/gi.replace(html, "\n");
		text = ~/<\/(p|div|h[1-6]|li|tr|blockquote)>/gi.replace(text, "\n");
		text = ~/<li[^>]*>/gi.replace(text, "• ");
		text = ~/<[^>]+>/g.replace(text, "");
		text = text.replace("&nbsp;", " ").replace("&quot;", "\"").replace("&#39;", "'").replace("&apos;", "'");
		text = text.replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&");
		text = ~/\n{3,}/g.replace(text, "\n\n");
		return text.trim();
	}

	static inline function field(o:Dynamic, name:String):Dynamic
	{
		return o == null ? null : Reflect.field(o, name);
	}

	static function str(o:Dynamic, name:String):String
	{
		var value:Dynamic = field(o, name);
		return value == null ? "" : Std.string(value);
	}

	static function int(o:Dynamic, name:String):Int
	{
		var value:Dynamic = field(o, name);
		if (value == null)
			return 0;
		if (Std.isOfType(value, Int))
			return value;
		var parsed = Std.parseInt(Std.string(value));
		return parsed == null ? 0 : parsed;
	}

	static function num(o:Dynamic, name:String):Float
	{
		var value:Dynamic = field(o, name);
		if (value == null)
			return 0;
		var parsed = Std.parseFloat(Std.string(value));
		return Math.isNaN(parsed) ? 0 : parsed;
	}
}
