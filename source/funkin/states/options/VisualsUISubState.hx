package funkin.states.options;

import flixel.FlxG;

class VisualsUISubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Visuals and UI';
		rpcTitle = 'Visuals & UI Settings Menu'; // for Discord Rich Presence
		
		var option:Option = new Option('Hide HUD', 'If checked, hides most HUD elements.', 'hideHud', BOOL, false);
		addOption(option);
		
		var option:Option = new Option('Show Ratings', 'If checked, rating graphics will appear on your HUD.', 'showRatings', BOOL, true);
		addOption(option);
		
		var option:Option = new Option('Health Bar Transparency:', 'How much transparent should the health bar and icons be.', 'healthBarAlpha', PERCENT, 1);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		var option:Option = new Option('Underlay Type:', "What should the lane underlay do?", 'underlayType', STRING, 'Lane Underlay', UnderlayType.toArray());
		addOption(option);
		
		var option:Option = new Option('Underlay Transparency:', 'How much transparent should the health bar and icons be.', 'underlayOpacity', PERCENT, 0);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		var option:Option = new Option('Time Bar:', "What should the Time Bar display?", 'timeBarType', STRING, 'Time Left', ['Time Left', 'Time Elapsed', 'Song Name', 'Disabled']);
		addOption(option);
		
		var option:Option = new Option('Score Text Zoom on Hit', "If unchecked, disables the Score text zooming\neverytime you hit a note.", 'scoreZoom', BOOL, true);
		addOption(option);
		
		var option:Option = new Option('Camera Zooms', "If unchecked, the camera won't zoom in on a beat hit.", 'camZooms', BOOL, true);
		addOption(option);
		
		var option:Option = new Option('Flashing Lights', "Uncheck this if you're sensitive to flashing lights!", 'flashing', BOOL, true);
		addOption(option);

		#if FEATURE_NOTE_FOLLOW
		/* var option:Option = new Option('Note Follow Intensity:',
			"[IS NOT FUNCTIONAL AS OF NOW]\nHow intense should the camera moving upon hitting a note be.\n[STILL EXPERIMENTAL AND PRONE TO ISSUES]",
			'noteCamIntensity',
			FLOAT,
			1);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1.5;
		option.changeValue = 0.1;
		option.decimals = 1;
		option.displayFormat = '%vx';
		addOption(option); */
		#end
		
		super();
	}
}
