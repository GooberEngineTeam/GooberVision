package funkin.objects.freeplay;

import funkin.states.FreeplayState;

import flixel.group.FlxGroup;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;

import flixel.math.FlxPoint;
import flixel.util.FlxTimer;
import openfl.display.BlendMode;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.addons.effects.FlxTrail;
import flixel.util.FlxColor;

class SongMenuItem extends FlxSpriteGroup
{
	public var capsule:FlxSprite;

	var pixelIcon:PixelatedIcon;

	public var songData(default, null):Null<FreeplaySong> = null;

	public var selected(default, set):Bool;

	public var songText:CapsuleText;

	public var targetPos:FlxPoint = new FlxPoint();
	public var doLerp:Bool = false;

	public function new(x:Float, y:Float)
	{
		super(x, y);

		capsule = new FlxSprite();
		capsule.frames = Paths.getSparrowAtlas('menus/freeplay/capsules/default');
		capsule.animation.addByPrefix('selected', 'mp3 capsule w backing0', 24);
		capsule.animation.addByPrefix('unselected', 'mp3 capsule w backing NOT SELECTED', 24);
		add(capsule);

		// doesn't get added, simply is here to help with visibility of things for the pop in!
		grpHide = new FlxGroup();

		songText = new CapsuleText(capsule.width * 0.26, 45, 'Unknown', Std.int(40 * realScaled));
		add(songText);
		grpHide.add(songText);

		pixelIcon = new PixelatedIcon(60, 14);
		add(pixelIcon);
		grpHide.add(pixelIcon);

		setVisibleGrp(false);
	}

	/**
	 * Checks whether the song is favorited, and/or has a rank, and adjusts the clipping
	 * for the scenario when the text could be too long
	 */
	public function checkClip():Void
	{
		var clipSize:Int = 290;

		songText.clipWidth = clipSize;
	}

	function setVisibleGrp(value:Bool):Void
	{
		for (spr in grpHide.members) spr.visible = value;

		updateSelected();
	}

	public function init(?x:Float, ?y:Float, songData:Null<FreeplaySong>):Void
	{
		if (x != null) this.x = x;
		if (y != null) this.y = y;
		this.songData = songData;

		capsule.frames = Paths.getSparrowAtlas('menus/freeplay/capsules/' + songData?.capsuleStyle ?? 'default');
		capsule.animation.addByPrefix('selected', 'mp3 capsule w backing0', 24);
		capsule.animation.addByPrefix('unselected', 'mp3 capsule w backing NOT SELECTED', 24);

		if (songData != null) songText.applyStyle(songData);
		songText.text = (songData?.displayName ?? songData?.songName) ?? 'Unknown';

		if (songData?.songCharacter != null)
		{
			pixelIcon.setCharacter(songData?.songCharacter);
			pixelIcon.visible = true;
		}
		else pixelIcon.visible = false;
		updateSelected();
	}

	var frameInTypeBeat:Int = 0;

	var xFrames:Array<Float> = [1.7, 1.8, 0.85, 0.85, 0.97, 0.97, 1];

	public var realScaled:Float = 0.8;

	var grpHide:FlxGroup;

	public function forcePosition():Void
	{
		visible = true;
		capsule.alpha = 1;
		updateSelected();
		doLerp = true;
		frameInTypeBeat = xFrames.length;

		capsule.scale.x = xFrames[frameInTypeBeat - 1];
		capsule.scale.y = 1 / xFrames[frameInTypeBeat - 1];

		x = targetPos.x;
		y = targetPos.y;

		capsule.scale.x *= realScaled;
		capsule.scale.y *= realScaled;

		setVisibleGrp(true);
	}

	override function update(elapsed:Float):Void
	{
		if (doLerp)
		{
			x = FlxMath.lerp(x, targetPos.x, 0.3);
			y = FlxMath.lerp(y, targetPos.y, 0.4);
		}

		super.update(elapsed);
	}

	override function destroy()
	{
		targetPos.put();
		super.destroy();
	}

	/**
	 * Play any animations associated with selecting this song.
	 */
	public function confirm():Void
	{
		if (songText != null) songText.flickerText();
		if (pixelIcon != null && pixelIcon.visible) pixelIcon.animation.play('confirm', true);
	}
	

	public function intendedY(index:Int):Float
	{
		return (index * ((height * realScaled) + 10)) + 120;
	}

	function set_selected(value:Bool):Bool
	{
		// cute one liners, lol!
		selected = value;
		updateSelected();
		return selected;
	}

	function updateSelected():Void
	{
		songText.alpha = this.selected ? 1 : 0.6;
		songText.blurredText.visible = this.selected ? true : false;
		capsule.offset.x = this.selected ? 0 : -5;
		capsule.animation.play(this.selected ? "selected" : "unselected");

		if (songText.tooLong) songText.resetText();

		if (selected && songText.tooLong) songText.initMove();
	}
}
