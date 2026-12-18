package;

import flixel.FlxGame;
import launcher.states.BootState;
import openfl.display.Sprite;

class Main extends Sprite
{
	public function new()
	{
		super();
		addChild(new FlxGame(1280, 720, BootState, 60, 60, true));
	}
}
