package funkin.objects.freeplay;

class FreeplayColorTweener
{
	var targetState:FreeplayState;
	var intendedColor:FlxColor;
	var tweens:List<FlxTween>;

	public function new(state:FreeplayState)
	{
		targetState = state;
		tweens = new List<FlxTween>();
	}

	public function cancelTween()
	{
		for (tw in tweens) tw.cancel();
		tweens = new List<FlxTween>();
	}

	public function tweenColor(newColor:FlxColor)
	{
		if(newColor != intendedColor)
		{
			cancelTween();
			intendedColor = newColor;
			tweens.add(twnSprite(targetState.pinkBack,[0,0,0])); // DEF) FF D8 63 (255 216 99)
		}
	}

	private function twnSprite(sprite:FlxSprite,offset:Array<Int>)
	{
		var realColor = FlxColor.fromRGB(
			addClrComp(intendedColor.red,offset[0]),
			addClrComp(intendedColor.green,offset[1]),
			addClrComp(intendedColor.blue,offset[2]));
		return FlxTween.color(sprite, 1, sprite.color, realColor);
	}

	private function addClrComp(clr1:Int,clr2:Int)
	{
		var rawResult = clr1+clr2;
		//s if(!FlxMath.inBounds(0,255,rawResult)) rawResult = clr1-clr2;
		return Std.int(FlxMath.bound(0,255,rawResult));
	}
}