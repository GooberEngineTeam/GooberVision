package funkin.objects.freeplay;

import flixel.graphics.FlxGraphic;

import funkin.backend.Difficulty;
import funkin.input.Controls;

class DifficultySelector extends FlxSprite
{
	var controls:Controls;

	public function new(x:Float, y:Float, flipped:Bool, controls:Controls)
	{
		super(x, y);

		this.controls = controls;

		frames = Paths.getSparrowAtlas('menus/freeplay/freeplaySelector');
		animation.addByPrefix('shine', 'arrow pointer loop', 24);
		animation.play('shine');

		flipX = flipped;
	}

	override function update(elapsed:Float):Void
	{
		if (flipX && controls.UI_RIGHT_P) moveShitDown();
		if (!flipX && controls.UI_LEFT_P) moveShitDown();

		super.update(elapsed);
	}

	function moveShitDown():Void
	{
		offset.y -= 5;

		scale.x = scale.y = 0.5;

		new FlxTimer().start(2 / 24, function(tmr)
		{
			scale.x = scale.y = 1;
			updateHitbox();
		});
	}
}

class DifficultySprite extends FlxSprite
{
	var difficultyId:String;

	var defaultY:Float = 0;

	public function new(x:Float, y:Float)
	{
		super(x, y);

		defaultY = y;
	}
	
	public function change(diffId:String)
	{
		if (diffId == difficultyId) return;

		difficultyId = diffId;
		
		var tex:FlxGraphic = null;
		if(Paths.fileExists('images/menus/freeplay/difficulties/' + Paths.sanitize(diffId) + '.xml'))
		{
			frames = Paths.getSparrowAtlas('menus/freeplay/difficulties/' + Paths.sanitize(diffId), false);
			animation.addByPrefix('idle', 'idle0', 24, true);
			if (ClientPrefs.flashing) this.animation.play('idle');
		}
		else
		{
			if (Difficulty.difficulties.contains(diffId)) tex = Paths.image('menus/freeplay/difficulties/' + Paths.sanitize(diffId));
			else tex = Paths.image('menus/story/difficulties/' + Paths.sanitize(diffId));
			
			this.loadGraphic(tex);
		}

		this.y -= 15;
		this.alpha = 0;
	}
	
	override function update(elapsed:Float)
	{
		super.update(elapsed);

		this.y = FlxMath.lerp(this.y, defaultY, 0.3);
		this.alpha = FlxMath.lerp(this.alpha, 1, 0.3);
	}
}