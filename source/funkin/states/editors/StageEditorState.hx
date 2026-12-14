package funkin.states.editors;

import haxe.ui.backend.flixel.UIState;

import haxe.Json;

import flixel.FlxCamera;
import flixel.FlxObject;
import flixel.math.FlxPoint;
import flixel.group.FlxGroup;

import funkin.objects.Character;
import funkin.objects.CharacterGroup;
import funkin.objects.FunkinSprite;
import funkin.objects.Stage;
import funkin.data.StageData;

import funkin.states.editors.ui.StageEditorKit;

using funkin.states.editors.ui.ToolKitUtils;

class StageEditorState extends UIState
{
	public var boyfriendGroup:CharacterGroup;
	public var dadGroup:CharacterGroup;
	public var gfGroup:CharacterGroup;
	
	public var dad:Character;
	public var gf:Character;
	public var boyfriend:Character;
	
	public var boyfriendPosition:FlxPoint = new FlxPoint(770, 100);
	public var dadPosition:FlxPoint = new FlxPoint(100, 100);
	public var gfPosition:FlxPoint = new FlxPoint(400, 130);

	/**
	 * A container of where all sprites placed
	 */
	public static var stage:Stage;

	var camFollow:FlxObject;
	public var cameraSpeed:Float = 1;

	/**
	 * Default camera zoom the game will attempt to return to.
	 * 
	 * set via the Stage json
	 */
	public var defaultCamZoom:Float = 1.05;

	public var boyfriendCameraOffset:Array<Float> = [0, 0];
	public var opponentCameraOffset:Array<Float> = [0, 0];
	public var girlfriendCameraOffset:Array<Float> = [0, 0];

	public var camHUD:FlxCamera;

	// Editor Stuff
	public var uiElements:StageEditorUI;

	var isCameraDragging:Bool = false;
	var isTextFieldFocused:Bool = false;

	var goToPlayState:Bool = false;

	public var stageName:String = 'stage';

	public var currentBF:String = 'bf';
	public var currentDad:String = 'dad';
	public var currentGF:String = 'gf';

	public function new(stageName:String = 'stage', bfName:String = 'bf', dadName:String = 'dad', gfName:String = 'gf', goToPlayState:Bool = false)
	{
		super();
		this.stageName = stageName;

		currentBF = bfName;
		currentDad = dadName;
		currentGF = gfName;

		this.goToPlayState = goToPlayState;
	}

	function applyStageData(file:Null<StageFile>):Void
	{
		if (file == null) return;
		
		defaultCamZoom = file.defaultZoom;
		
		if (file.camera_speed != null) cameraSpeed = file.camera_speed;
		
		boyfriendPosition.x = file.boyfriend[0];
		boyfriendPosition.y = file.boyfriend[1];
		
		dadPosition.x = file.opponent[0];
		dadPosition.y = file.opponent[1];
		
		gfPosition.x = file.girlfriend[0];
		gfPosition.y = file.girlfriend[1];
		
		boyfriendCameraOffset = file.camera_boyfriend ?? [0, 0];
		
		opponentCameraOffset = file.camera_opponent ?? [0, 0];
		
		girlfriendCameraOffset = file.camera_girlfriend ?? [0, 0];
		
		if (boyfriendGroup != null) boyfriendGroup.setPosition(boyfriendPosition.x, boyfriendPosition.y);
		else boyfriendGroup ??= new CharacterGroup(boyfriendPosition.x, boyfriendPosition.y, BF);
		
		if (dadGroup != null) dadGroup.setPosition(dadPosition.x, dadPosition.y);
		else dadGroup ??= new CharacterGroup(dadPosition.x, dadPosition.y, DAD);
		
		if (gfGroup != null) gfGroup.setPosition(gfPosition.x, gfPosition.y);
		else gfGroup ??= new CharacterGroup(gfPosition.x, gfPosition.y, GF);
		
		boyfriendGroup.zIndex = file.bfZIndex ?? 0;
		dadGroup.zIndex = file.dadZIndex ?? 0;
		gfGroup.zIndex = file.gfZIndex ?? 0;
	}

	override function create()
	{
		super.create();
		
		FlxG.cameras.reset();
		FlxG.cameras.add(camHUD = new FunkinCamera(), false);
		camHUD.bgColor = 0x0;
		
		FlxG.mouse.visible = true;

		createStage(stageName);

		camFollow = new FlxObject(0, 0, 1, 1);
		add(camFollow);

		FlxG.camera.follow(camFollow, LOCKON, 0);
		FlxG.camera.snapToTarget();

		focusCamera("player");
		
		FlxG.camera.focusOn(camFollow.getPosition());
		
		buildUI();
	}

	public function createStage(name:String)
	{
		if (gf != null)
		{
			gfGroup.remove(gf);
			stage.remove(gfGroup);
		}

		if (dad != null)
		{
			dadGroup.remove(dad);
			stage.remove(dadGroup);
		}

		if (boyfriend != null)
		{
			boyfriendGroup.remove(boyfriend);
			stage.remove(boyfriendGroup);
		}

		if (stage != null) remove(stage);
		
		if (name == null || name.length == 0) stageName = 'stage';
		else stageName = name;

		Logger.log('loading stage "$stageName"', NOTICE);
		
		stage = new Stage(name);
		applyStageData(stage.stageData);
		stage.buildStage();

		add(stage);
		stage.add(gfGroup);
		stage.add(dadGroup);
		stage.add(boyfriendGroup);

		if (!stage.stageData.hide_girlfriend)
		{
			gf = new Character(currentGF);
			gf.scrollFactor.set(0.95, 0.95);
			
			gfGroup.addChar(gf);
			gfGroup.parent = gf;
			gfGroup.isEditor = true;
		}
		
		dad = new Character(currentDad);
		dadGroup.addChar(dad);
		dadGroup.parent = dad;
		dadGroup.isEditor = true;
		
		boyfriend = new Character(currentBF, true);
		boyfriendGroup.addChar(boyfriend);
		boyfriendGroup.parent = boyfriend;
		boyfriendGroup.isEditor = true;

		FlxG.camera.zoom = defaultCamZoom;

		refreshZ(stage);
	}

	function exitState()
	{
		// i want this to only show up on unsaved changes but i think id ahve to do a bit of refactoring for that to work nice
		ToolKitUtils.openPrompt('Are you sure you want to exit? There may be unsaved changes.', 'Exiting Menu', 'yesno', (button) -> {
			if (button.toString().contains('yes') || button.toString().contains('apply'))
			{
				if (goToPlayState) FlxG.switchState(new PlayState());
				else
				{
					FlxG.switchState(new funkin.states.editors.MasterEditorMenu());
					FunkinSound.playMusic(Paths.music('freakyMenu'));
				}
				FlxG.mouse.visible = false;
			}
		});
	}

	public function buildUI()
	{
		root.cameras = [camHUD];
		
		uiElements = new StageEditorUI(this);
		add(uiElements);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		ToolKitUtils.update();

		isTextFieldFocused = (ToolKitUtils.currentFocus != null);
		
		if (!isTextFieldFocused)
		{
			/* if (FlxG.keys.pressed.CONTROL) if (FlxG.keys.justPressed.S) saveCharToFile(FlxG.keys.pressed.SHIFT);
			else */ controlCamera(elapsed);
		}
		
		if ((ToolKitUtils.isHaxeUIHovered(camHUD) && FlxG.mouse.justPressed) || FlxG.mouse.justPressedRight)
		{
			FlxG.sound.play(Paths.sound('ui/mouseClick'));
		}

		if (!isTextFieldFocused)
		{
			FlxG.sound.muteKeys = ClientPrefs.muteKeys;
			FlxG.sound.volumeDownKeys = ClientPrefs.volumeDownKeys;
			FlxG.sound.volumeUpKeys = ClientPrefs.volumeUpKeys;
		}
		else
		{
			FlxG.sound.muteKeys = [];
			FlxG.sound.volumeDownKeys = [];
			FlxG.sound.volumeUpKeys = [];
		}

		uiElements.bottomToolBar.zoomTxt.text = 'Zoom: ${MathUtil.floorDecimal(FlxG.camera.zoom, 2)}x';
		
		if (FlxG.keys.justPressed.ESCAPE)
		{
			exitState();
		}
	}

	function controlCamera(elapsed:Float)
	{
		if (FlxG.keys.pressed.E && FlxG.camera.zoom < 3) FlxG.camera.zoom += elapsed * FlxG.camera.zoom;
		if (FlxG.keys.pressed.Q && FlxG.camera.zoom > 0.1) FlxG.camera.zoom -= elapsed * FlxG.camera.zoom;
		if (FlxG.keys.pressed.R) FlxG.camera.zoom = defaultCamZoom;

		if (isCameraDragging) FlxG.camera.followLerp = 1;
		else FlxG.camera.followLerp = (.04 * cameraSpeed);
		
		if (FlxG.mouse.justReleasedMiddle) isCameraDragging = false;

		if (ToolKitUtils.isHaxeUIHovered(camHUD) && !isCameraDragging) return;

		if (FlxG.mouse.justPressedMiddle)
		{
			isCameraDragging = true;
			FlxG.sound.play(Paths.sound('ui/mouseMiddleClick'));
		}

		if (FlxG.mouse.pressedMiddle && FlxG.mouse.justMoved)
		{
			camFollow.x -= FlxG.mouse.deltaViewX;
			camFollow.y -= FlxG.mouse.deltaViewY;
		}

		if (FlxG.mouse.wheel != 0) FlxG.camera.zoom += FlxG.mouse.wheel * (0.1 * FlxG.camera.zoom);
		
		FlxG.camera.zoom = FlxMath.bound(FlxG.camera.zoom, 0.1, 6);
	}

	public function saveStage()
	{
		final stageData:StageFile = stage.stageData;

		var data:String = Json.stringify(stageData, "\t");
		
		if ((data != null) && (data.length > 0)) FileUtil.saveFile(data.trim(), '$stageName.json', onSaveComplete, onSaveCancel);
	}

	function onSaveComplete(path:String):Void
	{
		ToolKitUtils.makeNotification('Stage File Saving', 'Stage ($stageName) was successfully saved.', Success);
		FlxG.sound.play(Paths.sound('ui/success'));
	}
	
	/**
	 * Called when the save file dialog is cancelled.
	 */
	function onSaveCancel():Void
	{
		ToolKitUtils.makeNotification('Stage File Saving', 'Stage saving was canceled.', Info);
		FlxG.sound.play(Paths.sound('ui/warn'));
	}

	public override function destroy():Void
	{
		FlxG.mouse.visible = false;
		
		super.destroy();
	}

	function changeCharacter(name:String, charType:Int):Void
	{
		switch (charType)
		{
			case 0:
				currentBF = name;
				boyfriend = boyfriendGroup.change(name);
			case 1:
				currentDad = name;
				dad = dadGroup.change(name);
			case 2:
				currentGF = name;
				gf = gfGroup.change(name);
		}
	}

	public function focusCamera(target:String = 'player')
	{
		if (camFollow == null) return; 
		
		var positionData:FlxPoint = FlxPoint.get(0, 0);
		positionData.put();
		
		switch (target.toLowerCase())
		{
			case 'player':
				positionData = getCharacterCameraPos(boyfriend);
				
			case 'opponent':
				positionData = getCharacterCameraPos(dad);
				
			case 'girlfriend':
				positionData = getGFCameraPos();
		}

		camFollow.setPosition(positionData.x, positionData.y);
	}

	public function getCharacterCameraPos(char:Null<Character>):FlxPoint
	{
		if (char == null) return FlxPoint.weak();
		
		final desiredPos = char.getMidpoint();
		
		final offsets = char.isPlayer ? boyfriendCameraOffset : opponentCameraOffset;
		
		desiredPos.y += -100 + char.cameraPosition[1] + offsets[1];
		
		if (char.isPlayer) desiredPos.x -= 100 + char.cameraPosition[0];
		else desiredPos.x += 100 + char.cameraPosition[0];
		
		desiredPos.x += offsets[0];
		
		return desiredPos;
	}
	
	public function getGFCameraPos():FlxPoint
	{
		if (gf == null) return FlxPoint.weak();
		
		final desiredPos = gf.getMidpoint();
		
		desiredPos.y += -100 + gf.cameraPosition[1] + girlfriendCameraOffset[1];
		
		if (gf.isPlayer) desiredPos.x -= 100 + gf.cameraPosition[0];
		else desiredPos.x += 100 + gf.cameraPosition[0];
		
		desiredPos.x += girlfriendCameraOffset[0];
		
		return desiredPos;
	}
}