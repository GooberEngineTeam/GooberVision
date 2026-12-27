package funkin.objects.freeplay;

class PixelatedIcon extends FlxSprite
{
	private inline static final ICON_FRAMERATE = 10;
	public var type:IconType;
	public function new(x:Float, y:Float)
	{
		super(x, y);
		this.makeGraphic(32, 32, 0x00000000);
		this.antialiasing = false;
		this.active = false;
	}

	public function setCharacter(char:String):Void
	{
		if (char.startsWith("icon-")) char = char.replace("icon-", "");

		type = IconType.DEFAULT;
		if(Paths.fileExists('images/menus/freeplay/icons/${char.replace("-pixel", "")}.png') &&
		   Paths.fileExists('images/menus/freeplay/icons/${char.replace("-pixel", "")}.xml')) type = PIXEL;
		else type = DEFAULT;

		switch (type)
		{
			case PIXEL:
				if (char.endsWith("-pixel")) char = char.replace("-pixel", "");

				frames = Paths.getSparrowAtlas('menus/freeplay/icons/$char');
				this.active = true;
				this.scale.x = this.scale.y = 2;
				this.updateHitbox();
				this.animation.addByPrefix('idle', 'idle0', ICON_FRAMERATE, true);
				this.animation.addByPrefix('confirm', 'confirm0', ICON_FRAMERATE, false);
				this.animation.addByPrefix('confirm-hold', 'confirm-hold0', ICON_FRAMERATE, true);

				//? If 'idle' has one frame, we don't want to loop over it
				var idleAnim = this.animation.getByName('idle');
				if(idleAnim?.numFrames == 1) idleAnim.looped = false;

				this.animation.finishCallback = function(name:String):Void {
					if (name == 'confirm') this.animation.play('confirm-hold');
				};
				this.origin.x = 25;
				if (char == "parents") this.origin.x = 50;
			case DEFAULT:
				// Legacy FNF icon (no freeplay one)
				var name:String = '${Paths.UI_PREFIX}icons/$char';
				if (!Paths.fileExists('images/' + name + '.png')) name = '${Paths.UI_PREFIX}icons/icon-' + char; // Older versions of psych engine's support
				if (!Paths.fileExists('images/' + name + '.png')) name = '${Paths.UI_PREFIX}icons/icon-face'; // Prevents crash from missing icon
				if (!Paths.fileExists('images/' + name + '.png')) name = 'UI/icons/icon-face'; // ultimate fallback incase icon-face doesnt exist in ur custom UI folder

				final image = Paths.image(name, null, false);

				this.loadGraphic(image, true, Math.floor(image.width / 2), Math.floor(image.height));
				animation.add("idle", [0], ICON_FRAMERATE, false);
				animation.add("confirm", [0], ICON_FRAMERATE, false);
				this.scale.x = this.scale.y = 0.58;
				this.updateHitbox();
				this.origin.x = 100;

				antialiasing = char.endsWith('-pixel') ? false : ClientPrefs.globalAntialiasing;
		}
		animation.play("idle");
		
	}
}
enum IconType
{
	DEFAULT;
	PIXEL;
}
