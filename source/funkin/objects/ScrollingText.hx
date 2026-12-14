package funkin.objects;

import flixel.text.FlxText;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxRect;
import flixel.tweens.FlxEase;
import flixel.util.FlxTimer;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

// Most of the code is from https://github.com/FunkinCrew/Funkin/blob/e75f82589909d62188e17f2f8f67a52e7ded96e2/source/funkin/ui/freeplay/CapsuleText.hx

@:nullSafety
class ScrollingText extends FlxSpriteGroup
{
	var whiteText:FlxText;
    
    public var text(default, set):Null<String>;
	public var clipWidth(default, set):Int = 145;
	public var tooLong:Bool = false;

	public var delay:Float = 1.5;

	public function new(x:Float, y:Float, textString:String, size:Float)
	{
		super(x, y);

		whiteText = initText(textString, size);
		text = textString;

		whiteText.color = 0xFFFFFFFF;
		add(whiteText);
	}

	override public function update(elapsed)
	{
		super.update(elapsed);

		whiteText.clipRect = new FlxRect(whiteText.offset.x, 0, clipWidth, whiteText.height);
	}

    public function setFormat(?Font:String, Size:Int = 8, Color:FlxColor = FlxColor.WHITE, ?Alignment:FlxTextAlign, ?BorderStyle:FlxTextBorderStyle,
        BorderColor:FlxColor = FlxColor.TRANSPARENT, EmbeddedFont:Bool = true)
    {
        whiteText.setFormat(Font, Size, Color, Alignment, BorderStyle, BorderColor, EmbeddedFont);
    }

	static function initText(textString:String, size:Float, font:String = "vcr.ttf"):FlxText
	{
		var text:FlxText = new FlxText(0, 0, 0, textString, Std.int(size));
		text.font = Paths.font(font);
		return text;
	}

	function set_clipWidth(value:Int):Int
	{
		resetText();
		checkClipWidth(value);
		return clipWidth = value;
	}

	function checkClipWidth(?wid:Int):Void
	{
		if (wid == null) wid = clipWidth;
		if (whiteText == null) return;

		if (whiteText.width > wid) tooLong = true;
		else tooLong = false;

		whiteText.clipRect = new FlxRect(0, 0, wid, whiteText.height);
	}

	function set_text(value:String):String
	{
		if (value == null) return value;
		if (whiteText == null) return text = value;

		whiteText.text = value;
		checkClipWidth();

		return text = value;
	}

	var moveTimer:FlxTimer = new FlxTimer();
	var moveTween:Null<FlxTween>;

	public function initMove():Void
	{
		moveTimer.start(delay, (timer) ->
		{
			moveTextRight();
		});
	}

	function moveTextRight():Void
	{
		var distToMove:Float = whiteText.width - clipWidth;
		moveTween = FlxTween.tween(whiteText.offset, {x: distToMove}, 2 * (0.0075 * whiteText.width), {onComplete: function(_)
			{
				moveTimer.start(delay, (timer) ->
				{
					moveTextLeft();
				});
			}
		});
	}

	function moveTextLeft():Void
	{
		moveTween = FlxTween.tween(whiteText.offset, {x: 0}, 2 * (0.0075 * whiteText.width), {onComplete: function(_)
			{
				moveTimer.start(delay, (timer) ->
				{
					moveTextRight();
				});
			}
		});
	}

	public function resetText():Void
	{
		if (moveTween != null) moveTween.cancel();
		if (moveTimer != null) moveTimer.cancel();
		whiteText.offset.x = 0;
		whiteText.clipRect = new FlxRect(whiteText.offset.x, 0, clipWidth, whiteText.height);
	}
}