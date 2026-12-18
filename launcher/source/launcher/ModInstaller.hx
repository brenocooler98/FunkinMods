package launcher;

import haxe.Json;
import haxe.io.Bytes;
import haxe.io.Path;
import haxe.zip.Entry;
import haxe.zip.Reader;
import launcher.GameBanana.ModFile;
import sys.FileSystem;
import sys.io.File;
import sys.thread.Mutex;
import sys.thread.Thread;

using StringTools;

enum InstallStage
{
	Downloading;
	Extracting;
	Done;
	Failed;
}

class InstallTask
{
	public var stage:InstallStage = Downloading;
	public var progress:Float = 0;
	public var error:Null<String> = null;
	public var unsupported:Bool = false;
	public var folders:Array<String> = [];
	public var mutex:Mutex = new Mutex();

	public function new() {}

	public var finished(get, never):Bool;

	inline function get_finished():Bool
	{
		return stage == Done || stage == Failed;
	}

	public function fail(message:String, isUnsupported:Bool = false):Void
	{
		mutex.acquire();
		error = message;
		unsupported = isUnsupported;
		stage = Failed;
		mutex.release();
	}
}

typedef InstalledMod =
{
	folder:String,
	title:String,
	version:String,
	description:String,
	path:String
}

class ModInstaller
{
	static final SUPPORTED:Array<String> = ["zip"];

	public static function modsDir():Null<String>
	{
		#if ios
		return null;
		#elseif android
		var dir = Config.androidModsDir.trim();
		return dir.length > 0 ? dir : null;
		#else
		var dir = Config.gameDir.trim();
		return dir.length > 0 ? Path.join([dir, "mods"]) : null;
		#end
	}

	public static function canInstall():Bool
	{
		#if ios
		return false;
		#else
		return modsDir() != null;
		#end
	}

	public static function extensionOf(fileName:String):String
	{
		return Path.extension(fileName).toLowerCase();
	}

	public static function isSupported(file:ModFile):Bool
	{
		return SUPPORTED.contains(extensionOf(file.name));
	}

	public static function install(file:ModFile, modName:String):InstallTask
	{
		var task = new InstallTask();
		var target = modsDir();
		if (target == null)
		{
			task.fail("Set your mods folder in Settings first");
			return task;
		}
		if (!isSupported(file))
		{
			task.fail('This mod is a .${extensionOf(file.name)} file. Open it in your browser and extract it into your mods folder.', true);
			return task;
		}
		Http.getBytes(file.url, bytes ->
		{
			if (bytes.length < 4 || bytes.get(0) != 0x50 || bytes.get(1) != 0x4B)
			{
				task.fail("The download is not a zip archive. Open it in your browser instead.", true);
				return;
			}
			var tempPath = RemoteAssets.cacheDir + 'download-${file.id}.zip';
			try
			{
				File.saveBytes(tempPath, bytes);
			}
			catch (e:Dynamic)
			{
				task.fail("Could not save the download");
				return;
			}
			task.mutex.acquire();
			task.stage = Extracting;
			task.progress = 0;
			task.mutex.release();
			Thread.create(() -> extractTask(task, tempPath, target, modName));
		}, message -> task.fail('Download failed: $message'), (loaded, total) ->
			{
				var size = total > 0 ? total : file.size;
				task.progress = size > 0 ? Math.min(1, loaded / size) : 0;
			}, 3600000);
		return task;
	}

	static function extractTask(task:InstallTask, zipPath:String, target:String, modName:String):Void
	{
		try
		{
			var folders = extract(zipPath, target, modName, value -> task.progress = value);
			task.mutex.acquire();
			task.folders = folders;
			task.progress = 1;
			task.stage = Done;
			task.mutex.release();
		}
		catch (e:Dynamic)
		{
			task.fail(Std.string(e));
		}
		try
		{
			FileSystem.deleteFile(zipPath);
		}
		catch (e:Dynamic) {}
	}

	public static function extract(zipPath:String, target:String, modName:String, ?onProgress:Float->Void):Array<String>
	{
		var input = File.read(zipPath, true);
		var entries:List<Entry>;
		try
		{
			entries = new Reader(input).read();
		}
		catch (e:Dynamic)
		{
			input.close();
			throw 'Could not read the zip archive ($e)';
		}
		input.close();

		var list = [for (entry in entries) entry];
		for (entry in list)
			entry.fileName = normalize(entry.fileName);

		var roots:Array<String> = [];
		for (entry in list)
			if (Path.withoutDirectory(entry.fileName) == "_polymod_meta.json")
				roots.push(Path.directory(entry.fileName));
		if (roots.length == 0)
			throw "This archive is not a V-Slice mod: no _polymod_meta.json was found inside it";
		roots.sort((a, b) -> a.length - b.length);
		var uniqueRoots:Array<String> = [];
		for (root in roots)
		{
			var nested = false;
			for (other in uniqueRoots)
				if (other == "" || root.startsWith(other + "/"))
					nested = true;
			if (!nested)
				uniqueRoots.push(root);
		}

		if (!FileSystem.exists(target))
			FileSystem.createDirectory(target);

		var installed:Array<String> = [];
		var total = list.length * uniqueRoots.length;
		var done = 0;
		for (root in uniqueRoots)
		{
			var folder = sanitize(root == "" ? modName : Path.withoutDirectory(root));
			if (folder.length == 0)
				folder = "mod";
			var destination = Path.join([target, folder]);
			if (FileSystem.exists(destination))
				deleteRecursive(destination);
			FileSystem.createDirectory(destination);
			var prefix = root == "" ? "" : root + "/";
			for (entry in list)
			{
				done++;
				if (onProgress != null && done % 8 == 0)
					onProgress(done / total);
				var name = entry.fileName;
				if (name.endsWith("/") || !name.startsWith(prefix))
					continue;
				var relative = name.substr(prefix.length);
				if (relative.length == 0 || !isSafe(relative))
					continue;
				var outPath = Path.join([destination, relative]);
				var dir = Path.directory(outPath);
				if (!FileSystem.exists(dir))
					FileSystem.createDirectory(dir);
				var data:Bytes = entry.compressed ? Reader.unzip(entry) : entry.data;
				File.saveBytes(outPath, data);
				entry.data = null;
			}
			installed.push(folder);
		}
		return installed;
	}

	public static function listInstalled():Array<InstalledMod>
	{
		var dir = modsDir();
		var result:Array<InstalledMod> = [];
		if (dir == null || !FileSystem.exists(dir) || !FileSystem.isDirectory(dir))
			return result;
		for (folder in FileSystem.readDirectory(dir))
		{
			var path = Path.join([dir, folder]);
			var metaPath = Path.join([path, "_polymod_meta.json"]);
			if (!FileSystem.isDirectory(path) || !FileSystem.exists(metaPath))
				continue;
			var meta:Dynamic = null;
			try
			{
				meta = Json.parse(File.getContent(metaPath));
			}
			catch (e:Dynamic) {}
			result.push({
				folder: folder,
				title: meta != null && meta.title != null ? Std.string(meta.title) : folder,
				version: meta != null && meta.mod_version != null ? Std.string(meta.mod_version) : "",
				description: meta != null && meta.description != null ? Std.string(meta.description) : "",
				path: path
			});
		}
		result.sort((a, b) -> Reflect.compare(a.title.toLowerCase(), b.title.toLowerCase()));
		return result;
	}

	public static function uninstall(mod:InstalledMod):Bool
	{
		try
		{
			deleteRecursive(mod.path);
			return true;
		}
		catch (e:Dynamic)
		{
			return false;
		}
	}

	static function normalize(name:String):String
	{
		var clean = name.replace("\\", "/");
		while (clean.startsWith("./"))
			clean = clean.substr(2);
		while (clean.startsWith("/"))
			clean = clean.substr(1);
		return clean;
	}

	static function isSafe(relative:String):Bool
	{
		if (relative.startsWith("/") || relative.indexOf(":") >= 0)
			return false;
		for (part in relative.split("/"))
			if (part == "..")
				return false;
		return true;
	}

	static function sanitize(name:String):String
	{
		var clean = ~/[<>:"\/\\|?*\x00-\x1F]/g.replace(name, "").trim();
		while (clean.endsWith("."))
			clean = clean.substr(0, clean.length - 1);
		return clean;
	}

	static function deleteRecursive(path:String):Void
	{
		if (!FileSystem.exists(path))
			return;
		if (FileSystem.isDirectory(path))
		{
			for (child in FileSystem.readDirectory(path))
				deleteRecursive(Path.join([path, child]));
			FileSystem.deleteDirectory(path);
		}
		else
		{
			FileSystem.deleteFile(path);
		}
	}
}
