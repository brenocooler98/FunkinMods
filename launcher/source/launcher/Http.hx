package launcher;

import haxe.Json;
import haxe.io.Bytes;
import lime.net.HTTPRequest;

class Http
{
	public static inline final USER_AGENT:String = "FunkinModsLauncher/1.0";

	public static function getText(url:String, onDone:String->Void, onFail:String->Void):Void
	{
		var request = new HTTPRequest<String>();
		request.userAgent = USER_AGENT;
		request.followRedirects = true;
		request.timeout = 30000;
		request.load(url).onComplete(onDone).onError(error -> onFail(describe(error)));
	}

	public static function getJson(url:String, onDone:Dynamic->Void, onFail:String->Void):Void
	{
		getText(url, text ->
		{
			var data:Dynamic = null;
			try
			{
				data = Json.parse(text);
			}
			catch (e:Dynamic)
			{
				onFail("GameBanana sent an invalid response");
				return;
			}
			onDone(data);
		}, onFail);
	}

	public static function getBytes(url:String, onDone:Bytes->Void, onFail:String->Void, ?onProgress:Int->Int->Void, timeout:Int = 120000):Void
	{
		var request = new HTTPRequest<Bytes>();
		request.userAgent = USER_AGENT;
		request.followRedirects = true;
		request.timeout = timeout;
		var future = request.load(url);
		if (onProgress != null)
			future.onProgress(onProgress);
		future.onComplete(onDone).onError(error -> onFail(describe(error)));
	}

	static function describe(error:Dynamic):String
	{
		if (error == null)
			return "Network error";
		var inner:Dynamic = Reflect.field(error, "error");
		var text = Std.string(inner != null ? inner : error);
		return text.length > 0 ? text : "Network error";
	}
}
