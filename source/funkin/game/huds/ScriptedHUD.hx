package funkin.game.huds;

import funkin.scripting.FunkinScript;

import funkin.game.Rating;
import funkin.objects.note.Note;

class ScriptedHUD extends BaseHUD
{
    public var script:Null<FunkinScript> = null;

    public function new(parent:PlayState, scriptName:String = '', hscriptPath:String)
	{
		this.parent = parent;

		this.name = "SCRIPTED";
		
		script = FunkinScript.fromFile(hscriptPath, scriptName, true, PlayState.instance?.scripts?.scriptShareables);
		
		if (script == null || script.parsingFailed())
		{
			Logger.log('HUD script "$hscriptPath" could not be loaded', WARN);
			
			script = FlxDestroyUtil.destroy(script);
		}
		else @:privateAccess (cast script.interp : extensions.hscript.InterpEx).parent = this;

        // this.parent = parent;

		super(parent);

		init();

		if (script.exists('onLoad')) script.call('onLoad');
	}

	override public function callFunc(func:String, ?args:Array<Dynamic>):Null<Dynamic>
	{
		if (script == null) return null;
		return script.call(func, args).returnValue;
	}

    override public function onSongStart()
    {
        if (script.exists('onSongStart')) script.call('onSongStart');
    }

    override public function update(elapsed:Float)
	{
		if (script.exists('onUpdate')) script.call('onUpdate', [elapsed]);
        
        super.update(elapsed);

        if (script.exists('onUpdatePost')) script.call('onUpdatePost', [elapsed]);
	}
	
	override public function beatHit()
	{
		if (script.exists('onBeatHit')) script.call('onBeatHit');
	}
	
	override public function onCharacterChange()
	{
		if (script.exists('onCharacterChange')) script.call('onCharacterChange');
	}
	
	override public function onHealthChange(health:Float)
	{
		if (script.exists('onHealthChange')) script.call('onHealthChange', [health]);
	}

    override public function onUpdateScore(score:Int = 0, accuracy:Float = 0, misses:Int = 0, missed:Bool = false):Void
    {
        if (script.exists('onUpdateScore')) script.call('onUpdateScore', [score, accuracy, misses, missed]);
    }
	
	override public function popUpScore(daRating:Rating, combo:Int, note:Note)
	{
		if (script.exists('onPopUpScore')) script.call('onPopUpScore', [daRating, combo, note]);
		
		if (script.exists('onPopUpScorePost')) script.call('onPopUpScorePost', [daRating, combo, note]);
	}

	override public function onEvent(ev:String, v1:String, v2:String):Void
	{
		if (script.exists('onEvent')) script.call('onEvent', [ev, v1, v2]);
	}

	override public function onEventPush(event:EventNote):Void
	{
		if (script.exists('onEventPush')) script.call('onEventPush', [event]);
	}
	
	override public function cachePopUpScore()
	{
		if (script.exists('cachePopUpScore')) script.call('cachePopUpScore');
	}

	override public function onVSliceEvent(name:String, values:Dynamic)
	{
		if (script.exists('onVSliceEvent')) script.call('onVSliceEvent', [name, values]);
	}

    public override function destroy():Void
	{
		if (script.exists('onDestroy')) script.executeFunc('onDestroy');
		script.destroy();
		script = null;
		
		super.destroy();
	}
}