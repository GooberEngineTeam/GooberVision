package funkin.states.editors.ui;

import haxe.ui.containers.dialogs.CollapsibleDialog;
import haxe.ui.containers.menus.Menu;
import haxe.ui.containers.menus.MenuBar;

import funkin.data.CharacterData;
import funkin.data.Chart;

import funkin.states.substates.Prompt;
import funkin.backend.Difficulty;
import flixel.addons.transition.FlxTransitionableState;

using funkin.states.editors.ui.ToolKitUtils;

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/stageEditor/toolbars/top.xml"))
class TopToolBar extends MenuBar {}

@:build(haxe.ui.ComponentBuilder.build("assets/excluded/ui/stageEditor/toolbars/bottom.xml"))
class BottomToolBar extends MenuBar {}

@:access(funkin.states.editors.StageEditorState)
class StageEditorUI extends flixel.group.FlxSpriteContainer
{
	public var topToolBar:TopToolBar;
	public var bottomToolBar:BottomToolBar;
	
	public var stage:funkin.objects.Stage;
	public var stageEditor:StageEditorState;
	
	public function new(stageEditor:StageEditorState)
	{
		super();
		
		this.stageEditor = stageEditor;
		this.stage = StageEditorState.stage;
		
		topToolBar = new TopToolBar();
		add(topToolBar);

		bottomToolBar = new BottomToolBar();
		bottomToolBar.y = 680;
		add(bottomToolBar);
		
		bind();
	}
	
	public function bind():Void
	{
		if (stageEditor == null) return;
		
		// METADATA
		
		refreshCharacterDropdowns();
		refreshStageDropdown();
		
		topToolBar.bfDropdown.onChange = function(event) {
			if (!event.data.isDropDownItem()) return;
			
			stageEditor.changeCharacter(event.data.id, 0);
		}
		topToolBar.dadDropdown.onChange = function(event) {
			if (!event.data.isDropDownItem()) return;
			
			stageEditor.changeCharacter(event.data.id, 1);
		}
		topToolBar.gfDropdown.onChange = function(event) {
			if (!event.data.isDropDownItem()) return;
			
			stageEditor.changeCharacter(event.data.id, 2);
		}

		topToolBar.stageDropdown.onChange = function(event) {
			if (!event.data.isDropDownItem()) return;

			stageEditor.createStage(event.data.id);
		}
		
		// topToolBar.saveEventsButton.onClick = function(event) stageEditor.saveEvents();
		topToolBar.saveStageButton.onClick = function(event) stageEditor.saveStage();
		topToolBar.loadTemplateButton.onClick = function(event) stageEditor.createStage('stage');

		bottomToolBar.focusOnBoyfriend.onClick = function(event) stageEditor.focusCamera("player");
		bottomToolBar.focusOnGirlfriend.onClick = function(event) stageEditor.focusCamera("girlfriend");
		bottomToolBar.focusOnDad.onClick = function(event) stageEditor.focusCamera("opponent");
	}

	function refreshCharacterDropdowns():Void
	{
		var characterList:Array<String> = [];
		
		#if MODS_ALLOWED
		var dir = Paths.listAllFilesInDirectory('data/characters/');
		for (i in Paths.listAllFilesInDirectory('characters/'))
			dir.push(i);
			
		for (file in dir)
		{
			if (file.endsWith('.json') || file.endsWith('.xml'))
			{
				var charToCheck:String = file.withoutDirectory().withoutExtension();
				
				if (!characterList.contains(charToCheck)) characterList.push(charToCheck);
			}
		}
		#else
		characterList = CoolUtil.coolTextFile(Paths.txt('characterList'));
		#end
		
		for (dropdown in [topToolBar.bfDropdown, topToolBar.dadDropdown, topToolBar.gfDropdown])
		{
			dropdown.populateList([for (char in characterList) ToolKitUtils.makeSimpleDropDownItem(char)]);
			dropdown.dataSource.sort(null, ASCENDING);
		}
		
		topToolBar.bfDropdown.selectedItem = stageEditor.currentBF;
		topToolBar.dadDropdown.selectedItem = stageEditor.currentDad;
		topToolBar.gfDropdown.selectedItem = stageEditor.currentGF;
	}

	function refreshStageDropdown():Void
	{
		#if MODS_ALLOWED
		var directories:Array<String> = [
			Paths.mods('data/stages/'),
			Paths.mods(Mods.currentModDirectory + '/data/stages/'),
			Paths.getCorePath('data/stages/'),
			
			Paths.mods('stages/'),
			Paths.mods(Mods.currentModDirectory + '/stages/'),
			Paths.getCorePath('stages/')
		];
		for (mod in Mods.globalMods)
		{
			directories.push(Paths.mods('$mod/data/stages/'));
			directories.push(Paths.mods('$mod/stages/'));
		}
		
		var stages:Array<String> = ['stage'];
		#else
		var directories:Array<String> = [Paths.getCorePath('data/stages/'), Paths.getCorePath('stages/')];
		
		var stages:Array<String> = CoolUtil.coolTextFile(Paths.txt('stageList'));
		#end
		
		for (directory in directories)
		{
			if (!FunkinAssets.exists(directory)) continue;
			
			for (file in FunkinAssets.readDirectory(directory))
			{
				if (!FunkinAssets.isDirectory(directory + file) && file.extension() != 'json') continue;
				
				final stage:String = file.withoutExtension();
				
				if (!stages.contains(stage)) stages.push(stage);
			}
		}
		
		topToolBar.stageDropdown.populateList([for (stage in stages) ToolKitUtils.makeSimpleDropDownItem(stage)]);
		topToolBar.stageDropdown.dataSource.sort(null, ASCENDING);
		topToolBar.stageDropdown.selectedItem = stageEditor.stageName;
	}

}
