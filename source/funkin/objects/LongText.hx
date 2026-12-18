package funkin.objects;

import flixel.text.FlxText;
import flixel.math.FlxRect;
import flixel.util.FlxColor;
import flixel.util.FlxDestroyUtil;

import extensions.funkincrew.group.FunkinGroup.FunkinSpriteGroup;

class LongText extends FunkinSpriteGroup
{
	public var scrollSpeed:Float = 34;

	public var loopGap:Float = 48;

	public var holdTime:Float = 1.4;

	public var centered:Bool = false;
	public var keepScrollOnChange:Bool = false;

	public var boxWidth(default, null):Float;
	public var boxHeight(default, null):Float;

	public var scrolling(default, set):Bool = false;

	function set_scrolling(value:Bool):Bool
	{
		if (scrolling && !value) resetScroll();

		scrolling = value;
		return scrolling;
	}

	public var text(default, set):String = '';

	function set_text(value:String):String
	{
		if (value == null) value = '';
		if (text == value) return text;

		text = value;
		rebuild();

		return text;
	}

	var fontPath:String;
	var fontSize:Int;

	public var textColor(default, set):FlxColor = FlxColor.WHITE;

	function set_textColor(value:FlxColor):FlxColor
	{
		if (textColor == value) return textColor;
		textColor = value;
		rebuild();
		return textColor;
	}

	var line:Null<FlxText> = null;
	var lineClip:Null<FlxRect> = null;

	var lineRepeat:Null<FlxText> = null;

	var repeatClip:Null<FlxRect> = null;

	var scrollOffset:Float = 0;

	var holdTimer:Float = 0;

	public function new(x:Float, y:Float, boxWidth:Float, boxHeight:Float, fontPath:String, fontSize:Int, textColor:FlxColor = FlxColor.WHITE)
	{
		super(x, y);

		this.boxWidth = boxWidth;
		this.boxHeight = boxHeight;
		this.fontPath = fontPath;
		this.fontSize = fontSize;
		this.textColor = textColor;
	}

	override public function update(elapsed:Float):Void
	{
		if (scrolling) advanceScroll(elapsed);

		layoutLine();

		super.update(elapsed);
	}

	override public function destroy():Void
	{
		clearLine();

		super.destroy();
	}

	function rebuild():Void
	{
		final hadText:Bool = line != null;

		clearLine();

		if (text == '') return;

		line = makeLine();
		lineClip = FlxRect.get(0, 0, boxWidth, boxHeight);
		line.clipRect = lineClip;

		lineRepeat = makeLine();
		repeatClip = FlxRect.get(0, 0, boxWidth, boxHeight);
		lineRepeat.clipRect = repeatClip;

		if (!hadText || !keepScrollOnChange) resetScroll();
		layoutLine();
	}

	function makeLine():FlxText
	{
		var copy:FlxText = new FlxText(0, 0, 0, text);
		copy.setFormat(fontPath, fontSize, textColor, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		copy.scrollFactor.copyFrom(scrollFactor);

		@:privateAccess
		copy.regenGraphic();

		add(copy);

		return copy;
	}

	function clearLine():Void
	{
		if (line != null)
		{
			line.clipRect = null;
			remove(line);
			line.destroy();
			line = null;
		}

		if (lineRepeat != null)
		{
			lineRepeat.clipRect = null;
			remove(lineRepeat);
			lineRepeat.destroy();
			lineRepeat = null;
		}

		lineClip = FlxDestroyUtil.put(lineClip);
		repeatClip = FlxDestroyUtil.put(repeatClip);
	}

	function resetScroll():Void
	{
		scrollOffset = 0;
		holdTimer = holdTime;
	}

	function advanceScroll(elapsed:Float):Void
	{
		if (line == null) return;

		if (line.frameWidth <= boxWidth)
		{
			scrollOffset = 0;
			return;
		}

		if (holdTimer > 0)
		{
			holdTimer -= elapsed;
			return;
		}

		scrollOffset += scrollSpeed * elapsed;

		// One full lap puts the trailing copy exactly where the text started, so it can sit there again.
		if (scrollOffset >= line.frameWidth + loopGap)
		{
			scrollOffset = 0;
			holdTimer = holdTime;
		}
	}

	function layoutLine():Void
	{
		if (line == null || lineClip == null) return;

		final start:Float = (centered && line.frameWidth <= boxWidth) ? (boxWidth - line.frameWidth) / 2 : 0;

		layoutCopy(line, lineClip, start - scrollOffset);

		if (lineRepeat == null || repeatClip == null) return;

		if (line.frameWidth <= boxWidth) lineRepeat.localVisible = false;
		else
			layoutCopy(lineRepeat, repeatClip, -scrollOffset + line.frameWidth + loopGap);
	}

	function layoutCopy(copy:FlxText, clip:FlxRect, position:Float):Void
	{
		var left:Float = Math.max(0, position);
		var right:Float = Math.min(boxWidth, position + copy.frameWidth);

		copy.localX = position;

		clip.x = Math.min(left - position, Math.max(0, copy.frameWidth - 1));
		clip.y = 0;
		clip.width = right - left;
		clip.height = Math.min(boxHeight, copy.frameHeight);

		copy.localVisible = clip.width >= 1 && clip.height >= 1;

		if (clip.width < 1) clip.width = 1;
		if (clip.height < 1) clip.height = 1;
	}
}