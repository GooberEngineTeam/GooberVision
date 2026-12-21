package funkin.data;

import funkin.FunkinAssets;
import funkin.objects.Character;
import funkin.states.PlayState;

using StringTools;

typedef VSliceEvent = {
    var t:Float;
    var e:String;
    var v:Dynamic;
}

typedef VSliceEvents = {
    var events:Array<VSliceEvent>;
}

class VSliceEventParser
{
    var eventsArray:Array<VSliceEvent> = [];

    var canUseEvents:Bool = true;

    var instance:PlayState;

    public function new(instance:PlayState, song:Song)
    {
        this.instance = instance;
        
        var jsonToUse:String = Paths.json('${Paths.sanitize(song.song)}/v-sliceEvents');
    
        if (FunkinAssets.exists(jsonToUse))
        {
            var parsedJson:VSliceEvents = FunkinAssets.parseJson(FunkinAssets.getContent(jsonToUse));
            eventsArray = parsedJson.events;
            if (eventsArray == null)
            {
                canUseEvents = false;
                Logger.log("JSON FILE WAS FOUND, BUT HAS NO EVENTS", WARN);
            }
            else Logger.log("Found JSON file with events", NOTICE);
        }
        else
        {
            canUseEvents = false;
            Logger.log("JSON file was not found");
        }
    }

    function triggerVSliceEvent(name:String, values:Dynamic, strumTime:Float):Void
    {   
        switch(name)
        {
            case "FocusCamera":
                instance.updateCamOffsets = false;

                var focusChar:String = "Player";

                switch (values.char)
                {
                    case 0, "0": focusChar = "player";
                    case 1, "1": focusChar = "opponent";
                    case 2, "2": focusChar = "girlfriend";
                    default: focusChar = "position";
                }

                var easeType:String = values.ease ?? "CLASSIC";
                if (easeType != "CLASSIC" && easeType != "INSTANT") easeType += values.easeDir ?? "";

                var time = Conductor.stepCrotchet * (values.duration ?? 4) / 1000;

                instance.focusCamera(focusChar, values.x ?? 0, values.y ?? 0, time, easeType, true);
            case "ZoomCamera":
                var easeType:String = values.ease ?? "CLASSIC";
                if (easeType != "CLASSIC" && easeType != "INSTANT") easeType += values.easeDir ?? "";

                instance.triggerEventNote("Zoom Camera", '${values.mode},A', '${values.zoom},${values.duration},$easeType');
            case "SetCameraBop":
                instance.triggerEventNote("Set Camera Bop", '${values.rate}', '${values.intensity}');
                if (values.offset != null) instance.beatOffset = values.offset ?? 0;
            case "BopCameraOnce":
                instance.triggerEventNote("Add Camera Zoom", '${0.015 * values.camGame}', '${0.03 * values.camHUD}');
            case "SetTargetBopSpeed":
                var target:Character = null;

                switch (values.target.toLowerCase())
                {
                    case 'boyfriend' | 'bf' | 'player': target = instance.boyfriend;
                    case 'dad' | 'opponent': target = instance.dad;
                    case 'girlfriend' | 'gf': target = instance.gf;
                    default: Logger.log('Unknown target to set dance rate: ${values.target}', WARN);
                }
                
                target.danceEveryNumBeats = values.rate ?? 1;
            case "PlayAnimation":
                var target:Character = null;

                switch (values.target.toLowerCase())
                {
                    case "dad" | "opponent": target = instance.dad;
                    case 'boyfriend' | 'bf' | 'player': target = instance.boyfriend;
                    case 'girlfriend' | 'gf': target = instance.gf;
                }

                target.playAnim(values.anim, values.force);
                target.specialAnim = true;
            case "ScrollSpeed", "ScrollVelocity", "SetHealthIcon":
                Logger.log('EVENT $name HAS NOT BEEN ADDED YET', WARN);
            default:
                Logger.log("UKNOWN EVENT WAS CALLED: " + name, WARN);
        }
    }

    public function update(elapsed:Float)
    {
        if (canUseEvents)
        {
            if (instance.endingSong) return;

            if (eventsArray[0] != null)
            {
                if (Conductor.songPosition >= eventsArray[0].t)
                {
                    triggerVSliceEvent(eventsArray[0].e, eventsArray[0].v, eventsArray[0].t);
                    eventsArray.remove(eventsArray[0]);
                }
            }
        }
    }

    public function removeEvents() eventsArray = [];
}