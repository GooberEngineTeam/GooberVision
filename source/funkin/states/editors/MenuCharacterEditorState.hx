package funkin.states.editors;

import haxe.Json;

import openfl.net.FileFilter;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.text.FlxText;
import flixel.util.FlxColor;

import haxe.ui.backend.flixel.UIState;
import haxe.ui.containers.dialogs.CollapsibleDialog;
import haxe.ui.containers.menus.Menu;
import haxe.ui.containers.menus.MenuBar;

import funkin.objects.*;
import funkin.objects.MenuCharacter.MenuCharacterFile;

using funkin.states.editors.ui.ToolKitUtils;

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/weekCharacterEditor/typeBox.xml"))
class TypeBox extends CollapsibleDialog {}

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/weekCharacterEditor/mainBox.xml"))
class MainBox extends CollapsibleDialog {}

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/weekCharacterEditor/toolBar.xml"))
class ToolBar extends MenuBar {}

class MenuCharacterEditorState extends UIState
{
	var grpWeekCharacters:FlxTypedGroup<MenuCharacter>;
	var characterFile:MenuCharacterFile = null;
	var txtOffsets:FlxText;
	var defaultCharacters:Array<String> = ['dad', 'bf', 'gf'];

	var typeBox:TypeBox;
	var mainBox:MainBox;

	var isTextFieldFocused:Bool = false;
	
	override function create()
	{
		characterFile =
			{
				image: 'Menu_Dad',
				scale: 1,
				position: [0, 0],
				idle_anim: 'M Dad Idle',
				confirm_anim: 'M Dad Idle',
				flipX: false
			};
			
		// Updating Discord Rich Presence
		DiscordClient.changePresence("Menu Character Editor", "Editting: " + characterFile.image);
		
		grpWeekCharacters = new FlxTypedGroup<MenuCharacter>();
		for (char in 0...3)
		{
			var weekCharacterThing:MenuCharacter = new MenuCharacter((FlxG.width * 0.25) * (1 + char) - 150, defaultCharacters[char]);
			weekCharacterThing.y += 70;
			weekCharacterThing.alpha = 0.2;
			grpWeekCharacters.add(weekCharacterThing);
		}
		
		add(new FlxSprite(0, 56).makeGraphic(FlxG.width, 386, 0xFFF9CF51));
		add(grpWeekCharacters);
		
		txtOffsets = new FlxText(20, 10, 0, "[0, 0]", 32);
		txtOffsets.setFormat(Paths.DEFAULT_FONT, 32, FlxColor.WHITE, CENTER);
		txtOffsets.alpha = 0.7;
		add(txtOffsets);
		
		var tipText:FlxText = new FlxText(0, 540, FlxG.width, "Arrow Keys - Change Offset (Hold shift for 10x speed)
			\nSpace - Play \"Start Press\" animation (Boyfriend Character Type)", 16);
		tipText.setFormat(Paths.DEFAULT_FONT, 16, FlxColor.WHITE, CENTER);
		tipText.scrollFactor.set();
		add(tipText);
		
		addEditorBox();
		FlxG.mouse.visible = true;
		updateCharacters();
		
		super.create();
	}

	function addEditorBox()
	{
		buildUI();
	}
	
	var curTypeSelected:Int = 0; // 0 = Dad, 1 = BF, 2 = GF
	
	function buildUI()
	{		
		var toolBar:ToolBar = new ToolBar();
		toolBar.y = 680;
		add(toolBar);
		
		typeBox = new TypeBox();
		typeBox.showDialog(false);
		typeBox.scrollFactor.set();
		typeBox.x = 20;
		typeBox.y = 470;
		add(typeBox);

		mainBox = new MainBox();
		mainBox.showDialog(false);
		mainBox.scrollFactor.set();
		mainBox.x = 1000;
		mainBox.y = 460;
		add(mainBox);

		ToolKitUtils.bindDialogToView(mainBox);
		ToolKitUtils.bindDialogToView(typeBox);

		// TOOL BAR

		toolBar.loadButton.onClick = function(event) loadCharacter();
		toolBar.saveButton.onClick = function(event) saveCharacter();

		// TYPE BOX
		
		curTypeSelected = typeBox.typeDropdown.selectedIndex = 0;

		typeBox.typeDropdown.onChange = function(event) {
			curTypeSelected = typeBox.typeDropdown.selectedIndex;
			updateCharacters();

			mainBox.confirmInputText.disabled = (curTypeSelected != 1);
		}

		// MAIN BOX

		mainBox.imageInputText.value = characterFile.image;
		mainBox.scaleStepper.value = characterFile.scale;
		mainBox.idleInputText.value = characterFile.idle_anim;
		mainBox.confirmInputText.value = characterFile.confirm_anim;
		mainBox.confirmInputText.disabled = (curTypeSelected != 1);
		mainBox.flipXCheckbox.selected = characterFile.flipX;

		mainBox.imageInputText.onChange = function(event) {
			characterFile.image = mainBox.imageInputText.value;
		}

		mainBox.scaleStepper.onChange = function(event) {
			characterFile.scale = mainBox.scaleStepper.value;
			reloadSelectedCharacter();
		}

		mainBox.idleInputText.onChange = function(event) {
			characterFile.idle_anim = mainBox.idleInputText.value;
		}

		mainBox.confirmInputText.onChange = function(event) {
			characterFile.confirm_anim = mainBox.confirmInputText.value;
		}

		mainBox.flipXCheckbox.onChange = function(event) {
			grpWeekCharacters.members[curTypeSelected].flipX = mainBox.flipXCheckbox.selected;
			characterFile.flipX = mainBox.flipXCheckbox.selected;
		}
		
		mainBox.reloadImageButton.onClick = function(event) {
			reloadSelectedCharacter();
		}
	}
	
	function updateCharacters()
	{
		for (i in 0...3)
		{
			var char:MenuCharacter = grpWeekCharacters.members[i];
			char.alpha = 0.2;
			char.character = '';
			char.changeCharacter(defaultCharacters[i]);
		}
		reloadSelectedCharacter();
	}
	
	function reloadSelectedCharacter()
	{
		var char:MenuCharacter = grpWeekCharacters.members[curTypeSelected];
		
		char.alpha = 1;
		char.frames = Paths.getSparrowAtlas('menus/story/characters/' + characterFile.image);
		char.animation.addByPrefix('idle', characterFile.idle_anim, 24);
		if (curTypeSelected == 1) char.animation.addByPrefix('confirm', characterFile.confirm_anim, 24, false);
		char.flipX = (characterFile.flipX == true);
		
		char.setScale(characterFile.scale, characterFile.scale, true);
		char.animation.play('idle');
		
		updateOffset();
		
		// Updating Discord Rich Presence
		DiscordClient.changePresence("Menu Character Editor", "Editting: " + characterFile.image);
	}
	
	override function update(elapsed:Float)
	{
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
			
			var shiftMult:Int = 1;
			if (FlxG.keys.pressed.SHIFT) shiftMult = 10;
			
			if (FlxG.keys.justPressed.LEFT)
			{
				characterFile.position[0] += shiftMult;
				updateOffset();
			}
			if (FlxG.keys.justPressed.RIGHT)
			{
				characterFile.position[0] -= shiftMult;
				updateOffset();
			}
			if (FlxG.keys.justPressed.UP)
			{
				characterFile.position[1] += shiftMult;
				updateOffset();
			}
			if (FlxG.keys.justPressed.DOWN)
			{
				characterFile.position[1] -= shiftMult;
				updateOffset();
			}
			
			if (FlxG.keys.justPressed.SPACE && curTypeSelected == 1)
			{
				grpWeekCharacters.members[curTypeSelected].animation.play('confirm', true);
			}
		}
		else
		{
			FlxG.sound.muteKeys = [];
			FlxG.sound.volumeDownKeys = [];
			FlxG.sound.volumeUpKeys = [];
		}
		
		var char:MenuCharacter = grpWeekCharacters.members[1];
		if (char.animation.curAnim != null && char.animation.curAnim.name == 'confirm' && char.animation.curAnim.finished)
		{
			char.animation.play('idle', true);
		}
		
		super.update(elapsed);
	}
	
	function updateOffset()
	{
		var char:MenuCharacter = grpWeekCharacters.members[curTypeSelected];
		char.offset.set(characterFile.position[0], characterFile.position[1]);
		txtOffsets.text = '' + characterFile.position;
	}
	
	function loadCharacter()
	{
		function onSelect(path:String)
		{
			try
			{
				var loadedChar:MenuCharacterFile = cast FunkinAssets.parseJson(FunkinAssets.getContent(path));
				if (loadedChar.idle_anim != null && loadedChar.confirm_anim != null) // Make sure it's really a character
				{
					final cutName = path.withoutDirectory().withoutExtension();
					
					ToolKitUtils.makeNotification('Character File Loading', "Successfully loaded file: " + cutName, Success);
					FlxG.sound.play(Paths.sound('ui/success'));

					characterFile = loadedChar;
					reloadSelectedCharacter();
					mainBox.imageInputText.value = characterFile.image;
					mainBox.idleInputText.value = characterFile.idle_anim;
					mainBox.confirmInputText.value = characterFile.confirm_anim;
					mainBox.scaleStepper.value = characterFile.scale;
					updateOffset();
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
			ToolKitUtils.makeNotification('Character File loading', 'Cancelled file loading.', Info);
			FlxG.sound.play(Paths.sound('ui/warn'));
		}
		
		FileUtil.browseForFile({typeFilter: [new FileFilter('json', 'json')]}, onSelect, onCancel);
	}
	
	function saveCharacter()
	{
		inline function valToStringArray(v:Dynamic, trimToo:Bool = false)
		{
			var str:String = cast v;
			if (str.trim().length < 1) return [];
			
			return [for (value in str.split(',')) trimToo ? value.trim() : value];
		}

		function onSaveComplete(path:String)
		{
			ToolKitUtils.makeNotification('Character File Saving', 'Successfully saved file.', Success);
			FlxG.sound.play(Paths.sound('ui/success'));
		}

		function onSaveCancel()
		{
			ToolKitUtils.makeNotification('Character File saving', 'Cancelled file saving.', Info);
			FlxG.sound.play(Paths.sound('ui/warn'));
		}
		
		var data:String = Json.stringify(characterFile, "\t");
		if ((data != null) && (data.length > 0))
		{
			var splittedImage:Array<String> = valToStringArray(mainBox.imageInputText.value, true);
			var characterName:String = splittedImage[splittedImage.length - 1].toLowerCase().replace(' ', '');
			FileUtil.saveFile(data.trim(), characterName + '.json', onSaveComplete, onSaveCancel);
		}
	}
}
