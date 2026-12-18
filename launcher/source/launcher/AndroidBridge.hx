package launcher;

#if android
import lime.system.JNI;
#end

class AndroidBridge
{
	#if android
	static function context():Dynamic
	{
		return JNI.createStaticField("org/haxe/extension/Extension", "mainContext", "Landroid/content/Context;").get();
	}

	static function sdkInt():Int
	{
		var value:Dynamic = JNI.createStaticField("android/os/Build$VERSION", "SDK_INT", "I").get();
		return value == null ? 0 : value;
	}

	static function startActivity(ctx:Dynamic, intent:Dynamic):Void
	{
		var start = JNI.createMemberMethod("android/content/Context", "startActivity", "(Landroid/content/Intent;)V");
		start(ctx, intent);
	}
	#end

	public static function launchPackage(packageName:String):Bool
	{
		#if android
		try
		{
			var ctx = context();
			if (ctx == null)
				return false;
			var getManager = JNI.createMemberMethod("android/content/Context", "getPackageManager", "()Landroid/content/pm/PackageManager;");
			var manager:Dynamic = getManager(ctx);
			var getIntent = JNI.createMemberMethod("android/content/pm/PackageManager", "getLaunchIntentForPackage",
				"(Ljava/lang/String;)Landroid/content/Intent;");
			var intent:Dynamic = getIntent(manager, packageName);
			if (intent == null)
				return false;
			startActivity(ctx, intent);
			return true;
		}
		catch (e:Dynamic)
		{
			return false;
		}
		#else
		return false;
		#end
	}

	public static function hasStorageAccess():Bool
	{
		#if android
		try
		{
			if (sdkInt() >= 30)
			{
				var check = JNI.createStaticMethod("android/os/Environment", "isExternalStorageManager", "()Z");
				return check() == true;
			}
			var ctx = context();
			var checkPermission = JNI.createMemberMethod("android/content/Context", "checkSelfPermission", "(Ljava/lang/String;)I");
			return checkPermission(ctx, "android.permission.WRITE_EXTERNAL_STORAGE") == 0;
		}
		catch (e:Dynamic)
		{
			return false;
		}
		#else
		return true;
		#end
	}

	public static function requestStorageAccess():Void
	{
		#if android
		try
		{
			var ctx = context();
			if (sdkInt() >= 30)
			{
				var getName = JNI.createMemberMethod("android/content/Context", "getPackageName", "()Ljava/lang/String;");
				var parse = JNI.createStaticMethod("android/net/Uri", "parse", "(Ljava/lang/String;)Landroid/net/Uri;");
				var create = JNI.createStaticMethod("android/content/Intent", "<init>", "(Ljava/lang/String;Landroid/net/Uri;)V");
				var uri:Dynamic = parse("package:" + getName(ctx));
				var intent:Dynamic = create("android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION", uri);
				startActivity(ctx, intent);
				return;
			}
			var request = JNI.createMemberMethod("android/app/Activity", "requestPermissions", "([Ljava/lang/String;I)V");
			request(ctx, ["android.permission.READ_EXTERNAL_STORAGE", "android.permission.WRITE_EXTERNAL_STORAGE"], 1);
		}
		catch (e:Dynamic) {}
		#end
	}
}
