package launcher;

class Paths
{
	public static inline final ASSETS:String = "https://raw.githubusercontent.com/FunkinCrew/funkin.assets/main/";
	public static inline final PLAYTEST:String = "https://raw.githubusercontent.com/FunkinCrew/funkin.assets/preview/public-playtest/";

	public static inline function image(key:String):String
		return '${ASSETS}preload/images/$key.png';

	public static inline function xml(key:String):String
		return '${ASSETS}preload/images/$key.xml';

	public static inline function sound(key:String):String
		return '${ASSETS}preload/sounds/$key.ogg';

	public static inline function music(key:String):String
		return '${ASSETS}preload/music/$key/$key.ogg';

	public static inline function uiFont(file:String):String
		return '${PLAYTEST}ui/fonts/$file';
}
