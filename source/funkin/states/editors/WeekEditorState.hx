package funkin.states.editors;

import haxe.Json;

import lime.system.Clipboard;

import openfl.net.FileFilter;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.transition.FlxTransitionableState;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;

import haxe.ui.backend.flixel.UIState;
import haxe.ui.containers.dialogs.CollapsibleDialog;
import haxe.ui.containers.menus.Menu;
import haxe.ui.containers.menus.MenuBar;

import funkin.data.WeekData;
import funkin.objects.*;
import funkin.data.*;

using StringTools;
using funkin.states.editors.ui.ToolKitUtils;

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/weekEditor/story/bottomBar.xml"))
class StoryToolBar extends MenuBar {}

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/weekEditor/story/mainDialog.xml"))
class StoryDialog extends CollapsibleDialog {}

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/weekEditor/freeplay/bottomBar.xml"))
class FreeplayToolBar extends MenuBar {}

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/weekEditor/freeplay/mainDialog.xml"))
class FreeplayDialog extends CollapsibleDialog {}

class WeekEditorState extends UIState
{
	var txtWeekTitle:FlxText;
	var bgSprite:FlxSprite;
	var lock:FlxSprite;
	var txtTracklist:FlxText;
	var grpWeekCharacters:FlxTypedGroup<MenuCharacter>;
	var weekThing:MenuItem;
	var missingFileText:FlxText;
	
	var weekFile:WeekFile = null;
	public static var loadedWeek:WeekFile = null;

	public var storyToolBar:StoryToolBar;
	public var storyDialog:StoryDialog;

	var isTextFieldFocused:Bool = false;
	
	public function new(weekFile:WeekFile = null)
	{
		super();
		this.weekFile = WeekData.createWeekFile();
		if (weekFile != null) this.weekFile = weekFile;
		else weekFileName = 'week1';
	}
	
	override function create()
	{
		txtWeekTitle = new FlxText(FlxG.width * 0.7, 10, 0, "", 32);
		txtWeekTitle.setFormat(Paths.DEFAULT_FONT, 32, FlxColor.WHITE, RIGHT);
		txtWeekTitle.alpha = 0.7;
		
		var ui_tex = Paths.getSparrowAtlas('menus/story/ui_elements');
		var bgYellow:FlxSprite = new FlxSprite(0, 56).makeGraphic(FlxG.width, 386, 0xFFF9CF51);
		bgSprite = new FlxSprite(0, 56);
		
		weekThing = new MenuItem(0, bgSprite.y + 396, weekFileName);
		weekThing.y += weekThing.height + 20;
		add(weekThing);
		
		var blackBarThingie:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 56, FlxColor.BLACK);
		add(blackBarThingie);
		
		grpWeekCharacters = new FlxTypedGroup<MenuCharacter>();
		
		lock = new FlxSprite();
		lock.frames = ui_tex;
		lock.animation.addByPrefix('lock', 'lock');
		lock.animation.play('lock');
		add(lock);
		
		missingFileText = new FlxText(0, 0, FlxG.width, "");
		missingFileText.setFormat(Paths.DEFAULT_FONT, 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		missingFileText.borderSize = 2;
		missingFileText.visible = false;
		add(missingFileText);
		
		var charArray:Array<String> = weekFile.weekCharacters;
		for (char in 0...3)
		{
			var weekCharacterThing:MenuCharacter = new MenuCharacter((FlxG.width * 0.25) * (1 + char) - 150, charArray[char]);
			weekCharacterThing.y += 70;
			grpWeekCharacters.add(weekCharacterThing);
		}
		
		add(bgYellow);
		add(bgSprite);
		add(grpWeekCharacters);
		
		var tracksSprite:FlxSprite = new FlxSprite(FlxG.width * 0.07, bgSprite.y + 435).loadGraphic(Paths.image('menus/story/Menu_Tracks'));
		add(tracksSprite);
		
		txtTracklist = new FlxText(FlxG.width * 0.05, tracksSprite.y + 60, 0, "", 32);
		txtTracklist.alignment = CENTER;
		txtTracklist.font = Paths.DEFAULT_FONT;
		txtTracklist.color = 0xFFe55777;
		add(txtTracklist);
		add(txtWeekTitle);
		
		addEditorStuff();
		
		FlxG.mouse.visible = true;
		
		super.create();
	}
	
	function addEditorStuff()
	{
		storyDialog = new StoryDialog();
		storyDialog.showDialog(false);
		storyDialog.scrollFactor.set();
		storyDialog.x = 980;
		storyDialog.y = 300;
		add(storyDialog);

		ToolKitUtils.bindDialogToView(storyDialog);

		handleOnChanges();

		storyToolBar = new StoryToolBar();
		storyToolBar.y = 680;
		storyToolBar.loadWeekButton.onClick = function(event) loadWeek();
		storyToolBar.freeplayButton.onClick = function(event) FlxG.switchState(() -> new WeekEditorFreeplayState(weekFile));
		storyToolBar.saveWeekButton.onClick = function(event) saveWeek(weekFile);
		add(storyToolBar);
	}
	
	public static var weekFileName:String = 'week1';
	
	function handleOnChanges()
	{
		inline function valToStringArray(v:Dynamic, trimToo:Bool = false)
		{
			var str:String = cast v;
			if (str.trim().length < 1) return [];
			
			return [for (value in str.split(',')) trimToo ? value.trim() : value];
		}
		
		// WEEK

		storyDialog.songsInputText.onChange = function(event) {
			var splittedText:Array<String> = valToStringArray(storyDialog.songsInputText.value, true);
			for (i in 0...splittedText.length) splittedText[i] = splittedText[i].trim();
			
			while (splittedText.length < weekFile.songs.length) weekFile.songs.pop();
			
			for (i in 0...splittedText.length)
			{
				if (i >= weekFile.songs.length) weekFile.songs.push([splittedText[i], 'dad', [146, 113, 253]]); // Add new song
				else // Edit song
				{
					weekFile.songs[i][0] = splittedText[i];
					if (weekFile.songs[i][1] == null || weekFile.songs[i][1])
					{
						weekFile.songs[i][1] = 'dad';
						weekFile.songs[i][2] = [146, 113, 253];
					}
				}
			}
			updateText();
		}

		storyDialog.opponentInputText.onChange = function(event) {
			weekFile.weekCharacters[0] = storyDialog.opponentInputText.value;
			updateText();
		}

		storyDialog.boyfriendInputText.onChange = function(event) {
			weekFile.weekCharacters[1] = storyDialog.boyfriendInputText.value;
			updateText();
		}

		storyDialog.girlfriendInputText.onChange = function(event) {
			weekFile.weekCharacters[2] = storyDialog.girlfriendInputText.value;
			updateText();
		}

		storyDialog.backgroundInputText.onChange = function(event) {
			weekFile.weekBackground = storyDialog.backgroundInputText.value;
			reloadBG();
		}

		storyDialog.displayNameInputText.onChange = function(event) {
			weekFile.storyName = storyDialog.displayNameInputText.value;
			updateText();
		}

		storyDialog.weekNameInputText.onChange = function(event) {
			weekFile.weekName = storyDialog.weekNameInputText.value;
		}

		storyDialog.weekFileInputText.onChange = function(event) {
			weekFileName = storyDialog.weekFileInputText.value;
			reloadWeekThing();
		}

		storyDialog.hideCheckbox.onChange = function(event) {
			weekFile.hideStoryMode = storyDialog.hideCheckbox.selected;
		}
		
		// OTHER
		
		storyDialog.lockedCheckbox.onChange = function(event) {
			weekFile.startUnlocked = !storyDialog.lockedCheckbox.selected;
			lock.visible = storyDialog.lockedCheckbox.selected;
		}

		storyDialog.hiddenUntilUnlockCheckbox.onChange = function(event) {
			weekFile.hiddenUntilUnlocked = storyDialog.hiddenUntilUnlockCheckbox.selected;
		}

		storyDialog.weekBeforeInputText.onChange = function(event) {
			weekFile.weekBefore = storyDialog.weekBeforeInputText.value;
		}

		storyDialog.difficultiesInputText.onChange = function(event) {
			var rawDiffString:String = storyDialog.difficultiesInputText.value;
			if (rawDiffString != null && rawDiffString.length > 0)
			{
				var diffs:Array<String> = rawDiffString.split(',');
				var i:Int = diffs.length - 1;
				while (i > 0)
				{
					if (diffs[i] != null)
					{
						diffs[i] = diffs[i].trim();
						if (diffs[i].length < 1) diffs.remove(diffs[i]);
					}
					--i;
				}
				
				if (diffs.length > 0 && diffs[0].length > 0) weekFile.difficulties = diffs;
			}
		}

		storyDialog.displayListInputText.onChange = function(event) {
			var splittedText:Array<String> = valToStringArray(storyDialog.displayListInputText.value, true);
			for (i in 0...splittedText.length) splittedText[i] = splittedText[i].trim();
			
			while (splittedText.length < weekFile.displayList.length) weekFile.displayList.pop();
			
			for (i in 0...splittedText.length)
			{
				if (i >= weekFile.displayList.length) weekFile.displayList.push(splittedText[i]); // Add new song
				else weekFile.displayList[i] = splittedText[i]; // Edit Song
			}
			updateText();
		}

		reloadAllShit();
	}
	
	// Used on onCreate and when you load a week
	function reloadAllShit()
	{
		var weekString:String = weekFile.songs[0][0];
		for (i in 1...weekFile.songs.length) weekString += ', ' + weekFile.songs[i][0];

		// WEEK
		
		storyDialog.songsInputText.value = weekString;
		storyDialog.backgroundInputText.value = weekFile.weekBackground;
		storyDialog.displayNameInputText.value = weekFile.storyName;
		storyDialog.weekNameInputText.value = weekFile.weekName;
		storyDialog.weekFileInputText.value = weekFileName;
		
		storyDialog.opponentInputText.value = weekFile.weekCharacters[0];
		storyDialog.boyfriendInputText.value = weekFile.weekCharacters[1];
		storyDialog.girlfriendInputText.value = weekFile.weekCharacters[2];
		
		storyDialog.hideCheckbox.selected = weekFile.hideStoryMode;
		
		// OTHER
		
		storyDialog.weekBeforeInputText.value = weekFile.weekBefore;
		
		storyDialog.difficultiesInputText.value = '';
		if (weekFile.difficulties != null) storyDialog.difficultiesInputText.value = weekFile.difficulties.join(',');

		if (weekFile.displayList != null && weekFile.displayList.length > 0) storyDialog.displayListInputText.value = weekFile.displayList.join(',');
		
		storyDialog.lockedCheckbox.selected = !weekFile.startUnlocked;
		lock.visible = storyDialog.lockedCheckbox.selected;
		
		storyDialog.hiddenUntilUnlockCheckbox.selected = weekFile.hiddenUntilUnlocked;
		
		reloadBG();
		reloadWeekThing();
		updateText();
	}
	
	function updateText()
	{
		for (i in 0...grpWeekCharacters.length) grpWeekCharacters.members[i].changeCharacter(weekFile.weekCharacters[i]);
		
		var stringThing:Array<String> = [];
		if (weekFile.displayList != null && weekFile.displayList.length > 0)
		{
			for (i in 0...weekFile.displayList.length) stringThing.push(weekFile.displayList[i]);
		}
		else
		{
			for (i in 0...weekFile.songs.length) stringThing.push(weekFile.songs[i][0]);
		}
		
		txtTracklist.text = '';
		for (i in 0...stringThing.length) txtTracklist.text += stringThing[i] + '\n';
		
		txtTracklist.text = txtTracklist.text.toUpperCase();
		
		txtTracklist.screenCenter(X);
		txtTracklist.x -= FlxG.width * 0.35;
		
		txtWeekTitle.text = weekFile.storyName.toUpperCase();
		txtWeekTitle.x = FlxG.width - (txtWeekTitle.width + 10);
	}
	
	function reloadBG()
	{
		bgSprite.visible = true;
		var assetName:String = weekFile.weekBackground;
		
		var isMissing:Bool = true;
		if (assetName != null && assetName.length > 0)
		{
			if (FunkinAssets.exists(Paths.getPath('images/menus/story/bgs/menu_$assetName.png', null, true)))
			{
				bgSprite.loadGraphic(Paths.image('menus/story/bgs/menu_$assetName'));
				isMissing = false;
			}
		}
		
		if (isMissing) bgSprite.visible = false;
	}
	
	function reloadWeekThing()
	{
		weekThing.visible = true;
		missingFileText.visible = false;
		var assetName:String = storyDialog.weekFileInputText.value;
		
		var isMissing:Bool = true;
		if (assetName != null && assetName.length > 0)
		{
			if (FunkinAssets.exists(Paths.getPath('images/menus/story/weeks/$assetName.png', null, true)))
			{
				weekThing.loadGraphic(Paths.image('menus/story/weeks/$assetName'));
				isMissing = false;
			}
		}
		
		if (isMissing)
		{
			weekThing.visible = false;
			missingFileText.visible = true;
			missingFileText.text = 'MISSING FILE: images/menus/story/weeks/' + assetName + '.png';
		}
		recalculateStuffPosition();
		
		// Updating Discord Rich Presence
		DiscordClient.changePresence("Week Editor", "Editting: " + weekFileName);
	}

	override function update(elapsed:Float)
	{
		if (loadedWeek != null)
		{
			weekFile = loadedWeek;
			loadedWeek = null;
			
			reloadAllShit();
		}
		
		super.update(elapsed);

		ToolKitUtils.update();

		isTextFieldFocused = (ToolKitUtils.currentFocus != null);

		if (!isTextFieldFocused)
		{
			FlxG.sound.muteKeys = ClientPrefs.muteKeys;
			FlxG.sound.volumeDownKeys = ClientPrefs.volumeDownKeys;
			FlxG.sound.volumeUpKeys = ClientPrefs.volumeUpKeys;
			
			if (FlxG.keys.justPressed.ESCAPE)
			{
				FlxG.switchState(new funkin.states.editors.MasterEditorMenu());
				FunkinSound.playMusic(Paths.music('freakyMenu'));
			}
		}
		else
		{
			FlxG.sound.muteKeys = [];
			FlxG.sound.volumeDownKeys = [];
			FlxG.sound.volumeUpKeys = [];
		}
		
		lock.y = weekThing.y;
		missingFileText.y = weekThing.y + 36;
	}
	
	function recalculateStuffPosition()
	{
		weekThing.screenCenter(X);
		lock.x = weekThing.width + 10 + weekThing.x;
	}
	
	public static function loadWeek()
	{
		function onSelect(path:String)
		{
			try
			{
				loadedWeek = cast FunkinAssets.parseJson(FunkinAssets.getContent(path));
				if (loadedWeek.weekCharacters != null && loadedWeek.weekName != null) // Make sure it's really a week
				{
					final cutName = path.withoutDirectory().withoutExtension();

					ToolKitUtils.makeNotification('Week File Loading', "Successfully loaded file: " + cutName, Success);
					FlxG.sound.play(Paths.sound('ui/success'));
					
					weekFileName = cutName;
					return;
				}
			}
			catch(e)
			{
				Logger.log('error loading events\nException: ${e.toString()}', ERROR, true);
				return;
			}
		}
		
		function onCancel()
		{
			ToolKitUtils.makeNotification('Week File loading', 'Cancelled file loading.', Info);
			FlxG.sound.play(Paths.sound('ui/warn'));
		}
		
		FileUtil.browseForFile({typeFilter: [new FileFilter('json', 'json')]}, onSelect, onCancel);
	}
	
	public static function saveWeek(weekFile:WeekFile)
	{
		function onSaveComplete(path:String)
		{
			ToolKitUtils.makeNotification('Week File Saving', 'Successfully saved file.', Success);
			FlxG.sound.play(Paths.sound('ui/success'));
		}

		function onSaveCancel()
		{
			ToolKitUtils.makeNotification('Week File Saving', 'File saving was canceled.', Info);
			FlxG.sound.play(Paths.sound('ui/warn'));
		}
		
		var data:String = Json.stringify(weekFile, "\t");
		if ((data != null) && (data.length > 0)) FileUtil.saveFile(data.trim(), weekFileName + '.json', onSaveComplete, onSaveCancel);
	}
}

class WeekEditorFreeplayState extends UIState
{
	var weekFile:WeekFile = null;

	public var freeplayToolBar:FreeplayToolBar;
	public var freeplayDialog:FreeplayDialog;

	var isTextFieldFocused:Bool = false;
	
	public function new(weekFile:WeekFile = null)
	{
		super();
		this.weekFile = WeekData.createWeekFile();
		if (weekFile != null) this.weekFile = weekFile;
	}
	
	var bg:FlxSprite;
	private var grpSongs:FlxTypedGroup<Alphabet>;
	private var iconArray:Array<HealthIcon> = [];
	
	var curSelected = 0;
	
	override function create()
	{
		bg = new FlxSprite().loadGraphic(Paths.image('menus/menuDesat'));		
		bg.color = FlxColor.WHITE;
		add(bg);
		
		grpSongs = new FlxTypedGroup<Alphabet>();
		add(grpSongs);
		
		for (i in 0...weekFile.songs.length)
		{
			var songText:Alphabet = new Alphabet(0, (70 * i) + 30, weekFile.songs[i][0], true);
			songText.isMenuItem = true;
			songText.targetY = i;
			grpSongs.add(songText);
			
			var icon:HealthIcon = new HealthIcon(weekFile.songs[i][1]);
			icon.sprTracker = songText;
			
			// using a FlxGroup is too much fuss!
			iconArray.push(icon);
			add(icon);
		}
		
		addEditorBox();
		changeSelection();
		super.create();
	}
	
	function addEditorBox()
	{
		freeplayDialog = new FreeplayDialog();
		freeplayDialog.showDialog(false);
		freeplayDialog.scrollFactor.set();
		add(freeplayDialog);

		freeplayDialog.x = 950;
		freeplayDialog.y = 350;

		ToolKitUtils.bindDialogToView(freeplayDialog);
		
		addFreeplayUI();

		freeplayToolBar = new FreeplayToolBar();
		freeplayToolBar.y = 680;
		freeplayToolBar.loadWeekButton.onClick = function(event) WeekEditorState.loadWeek();
		freeplayToolBar.storyModeButton.onClick = function(event) FlxG.switchState(() -> new WeekEditorState(weekFile));
		freeplayToolBar.saveWeekButton.onClick = function(event) WeekEditorState.saveWeek(weekFile);
		add(freeplayToolBar);
	}
	
	function addFreeplayUI()
	{
		freeplayDialog.bgColourPicker.onChange = function(event) {
			updateBG();
		}
		
		freeplayDialog.copyColor.onClick = function(event) {
			Clipboard.text = '${bg.color}';
		}

		freeplayDialog.pasteColor.onClick = function(event) {
			if (Clipboard.text != null)
			{
				final copiedColor = Std.parseInt(Clipboard.text);
				freeplayDialog.bgColourPicker.value = FlxColor.fromInt(copiedColor);
				updateBG();
			}
		}

		freeplayDialog.getIconColourButton.onClick = function(event) {
			final newColour = CoolUtil.dominantColor(iconArray[curSelected]);
			freeplayDialog.bgColourPicker.value = newColour;
			updateBG();
		}

		freeplayDialog.iconInputText.onChange = function(event) {
			weekFile.songs[curSelected][1] = freeplayDialog.iconInputText.value;
			iconArray[curSelected].changeIcon(freeplayDialog.iconInputText.value);
		}
		
		freeplayDialog.hideFreeplayCheckbox.selected = weekFile.hideFreeplay;
		freeplayDialog.hideFreeplayCheckbox.onChange = function(event) {
			weekFile.hideFreeplay = freeplayDialog.hideFreeplayCheckbox.selected;
		}
	}
	
	function updateBG()
	{
		weekFile.songs[curSelected][2] = Math.round(freeplayDialog.bgColourPicker.value);
		bg.color = FlxColor.fromInt(freeplayDialog.bgColourPicker.value);
	}
	
	function changeSelection(change:Int = 0)
	{
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		
		curSelected += change;
		
		if (curSelected < 0) curSelected = weekFile.songs.length - 1;
		if (curSelected >= weekFile.songs.length) curSelected = 0;
		
		var bullShit:Int = 0;
		for (i in 0...iconArray.length) iconArray[i].alpha = 0.6;
		
		iconArray[curSelected].alpha = 1;
		
		for (item in grpSongs.members)
		{
			item.targetY = bullShit - curSelected;
			bullShit++;
			
			item.alpha = 0.6;
			
			if (item.targetY == 0) item.alpha = 1;
		}

		freeplayDialog.iconInputText.value = weekFile.songs[curSelected][1];

		freeplayDialog.bgColourPicker.value = FlxColor.fromInt(weekFile.songs[curSelected][2]);
		updateBG();
	}
	
	override function update(elapsed:Float)
	{
		if (WeekEditorState.loadedWeek != null)
		{
			super.update(elapsed);
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			weekFile = WeekEditorState.loadedWeek;
			WeekEditorState.loadedWeek = null;
			FlxG.switchState(() -> new WeekEditorFreeplayState(weekFile));
			return;
		}

		ToolKitUtils.update();

		isTextFieldFocused = (ToolKitUtils.currentFocus != null);

		if (!isTextFieldFocused)
		{
			FlxG.sound.muteKeys = ClientPrefs.muteKeys;
			FlxG.sound.volumeDownKeys = ClientPrefs.volumeDownKeys;
			FlxG.sound.volumeUpKeys = ClientPrefs.volumeUpKeys;

			if (FlxG.keys.justPressed.ESCAPE)
			{
				FlxG.switchState(new funkin.states.editors.MasterEditorMenu());
				FunkinSound.playMusic(Paths.music('freakyMenu'));
			}
			
			if (controls.UI_UP_P) changeSelection(-1);
			if (controls.UI_DOWN_P) changeSelection(1);
		}
		else
		{
			FlxG.sound.muteKeys = [];
			FlxG.sound.volumeDownKeys = [];
			FlxG.sound.volumeUpKeys = [];
		}
		
		super.update(elapsed);
	}
}