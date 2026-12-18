package launcher;

import haxe.io.Path;
import sys.FileSystem;
import sys.io.Process;

using StringTools;

class GameRunner
{
	public static function supported():Bool
	{
		#if ios
		return false;
		#else
		return true;
		#end
	}

	public static function executable(?dir:String):Null<String>
	{
		#if (desktop && sys)
		var base = (dir != null ? dir : Config.gameDir).trim();
		if (base.length == 0 || !FileSystem.exists(base) || !FileSystem.isDirectory(base))
			return null;
		#if windows
		var candidates = ["Funkin.exe"];
		#elseif mac
		var candidates = ["Funkin.app", "Friday Night Funkin'.app", "Funkin"];
		#else
		var candidates = ["Funkin"];
		#end
		for (name in candidates)
		{
			var path = Path.join([base, name]);
			if (FileSystem.exists(path))
				return path;
		}
		#if windows
		for (name in FileSystem.readDirectory(base))
			if (name.toLowerCase().endsWith(".exe") && name.toLowerCase().indexOf("unins") < 0 && name.toLowerCase().indexOf("crash") < 0)
				return Path.join([base, name]);
		#end
		return null;
		#else
		return null;
		#end
	}

	public static function launch():Null<String>
	{
		#if android
		var pkg = Config.androidPackage.trim();
		if (pkg.length == 0)
			return "Set the FNF package name in Settings first";
		return AndroidBridge.launchPackage(pkg) ? null : 'Could not open $pkg. Is it installed?';
		#elseif ios
		return "Launching other apps is not possible on iOS";
		#elseif (desktop && sys)
		var exe = executable();
		if (exe == null)
			return "Funkin executable not found. Pick your game folder in Settings.";
		var dir = Path.directory(exe);
		try
		{
			#if windows
			new Process("cmd.exe", ["/c", "start", "", "/D", dir, exe]);
			#elseif mac
			if (exe.endsWith(".app"))
				new Process("open", [exe]);
			else
				new Process("sh", ["-c", 'cd ${quote(dir)} && nohup ${quote(exe)} >/dev/null 2>&1 &']);
			#else
			new Process("sh", ["-c", 'cd ${quote(dir)} && nohup ${quote(exe)} >/dev/null 2>&1 &']);
			#end
		}
		catch (e:Dynamic)
		{
			return 'Could not start the game: $e';
		}
		return null;
		#else
		return "Launching is not supported on this platform";
		#end
	}

	static function quote(value:String):String
	{
		return "'" + value.replace("'", "'\\''") + "'";
	}
}
