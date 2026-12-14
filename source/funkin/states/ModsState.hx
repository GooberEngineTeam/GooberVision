package funkin.states;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText;

import funkin.objects.ScrollingText;
import funkin.states.editors.ModMetaEditorState;
import funkin.states.editors.MasterEditorMenu;

typedef ModData =
{
	folder:String,
	enabled:Bool
}

class ModsState extends MusicBeatState
{
	final debugKeys:Array<FlxKey> = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));
	
	var bg:FlxSprite;
	var txtbox:FlxSprite;
	var listtxt:FlxTypedGroup<ScrollingText>;
	var box:FlxSprite;
	var description:FlxText;
	var checkbox:FlxSprite;
	var name:ScrollingText;
	var icon:FlxSprite;
	
	var selectorArrow:FlxText;
	var indicator:FlxText;
	var warnText:FlxText;
	
	var modList:Array<ModData> = [];
	var curDir:Int = 0;
	var reset:Bool = false;
	
	public static var topMod:String = '';
	
	var topModIndex:Int = 0;

	var goToMainMenu:Bool = true;

	public function new(goToMainMenu:Bool = true)
	{
		this.goToMainMenu = goToMainMenu;

		super();
	}
	
	override function create()
	{
		modList = [];
		if (FlxG.sound.music == null) FunkinSound.playMusic(Paths.music("freakyMenu"));
		
		for (i in CoolUtil.coolTextFile('modsList.txt'))
		{
			var name = StringTools.replace(StringTools.replace(i, '|1', ''), '|0', '');
			var e = StringTools.contains(i, '|1');
			
			var type = {folder: name, enabled: e};
			modList.push(type);
			
			if (modList.length == 1)
			{
				topMod = name;
				topModIndex = 0;
			}
		}
		// modList = Mods.getModDirectories();
		
		bg = new FlxSprite().loadGraphic(Paths.image("menus/menuDesat"));
		add(bg);
		
		txtbox = new FlxSprite(50).makeGraphic(200, 500, FlxColor.BLACK);
		txtbox.alpha = 0.4;
		txtbox.screenCenter(Y);
		add(txtbox);
		
		listtxt = new FlxTypedGroup<ScrollingText>();
		add(listtxt);

		for (i in 0...modList.length)
		{
			var modFolderName:ScrollingText = new ScrollingText(txtbox.x + 5, txtbox.y + 5 + (15 * i), modList[i].folder, 18);
			modFolderName.setFormat(Paths.DEFAULT_FONT, 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			modFolderName.ID = i;
			listtxt.add(modFolderName);
		}

		selectorArrow = new FlxText(205, 250, "<", 18);
		selectorArrow.setFormat(Paths.DEFAULT_FONT, 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(selectorArrow);
		
		box = new FlxSprite().loadGraphic(Paths.image("menus/mods/menubox"));
		// box.scale.set(1.3, 1.3);
		box.updateHitbox();
		box.screenCenter().x += 125;
		add(box);
		
		name = new ScrollingText(402, 135, 'Test Mod', 40);
		name.setFormat(Paths.DEFAULT_FONT, 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		name.clipWidth = 475;
		name.delay = 2;
		add(name);

		indicator = new FlxText(875, 135, 0, '[1/1]', 40);
		indicator.setFormat(Paths.DEFAULT_FONT, 40, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(indicator);
		
		description = new FlxText();
		description.setFormat(Paths.DEFAULT_FONT, 28, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		description.fieldWidth = box.width - 20;
		add(description);
		
		icon = new FlxSprite().loadGraphic(Paths.image('branding/icon/icon64'));
		add(icon);
		
		checkbox = new FlxSprite(1000, 110);
		checkbox.frames = Paths.getSparrowAtlas("menus/mods/checkbox");
		checkbox.animation.addByPrefix("enabled", "enabled");
		checkbox.animation.addByPrefix("disabled", "disabled");
		checkbox.scale.set(0.625, 0.625);
		checkbox.updateHitbox();
		add(checkbox);
		
		warnText = new FlxText(340, 565, box.width, "WARNING: Game will reset upon closing this menu!!!");
		warnText.setFormat(Paths.DEFAULT_FONT, 15, FlxColor.YELLOW, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		warnText.borderSize = 1.25;
		add(warnText);

		add(new FlxSprite().loadGraphic(Paths.image("menus/mods/menuborder1")));
		add(new FlxSprite(685, 645).loadGraphic(Paths.image("menus/mods/menuborder2")));
		
		changeDir(0);

		FlxG.mouse.visible = true;

		super.create();
	}
	
	override public function update(elapsed:Float)
	{
		warnText.visible = reset ? true : false;
		
		if (controls.UI_UP_P || controls.UI_DOWN_P)
		{
			FunkinSound.play(Paths.sound('scrollMenu'));
			changeDir(controls.UI_UP_P ? -1 : 1);
		}
		
		if (controls.ACCEPT) toggleMod();
		
		if (FlxG.keys.justPressed.TAB) makeTopMod(modList[curDir]);
		if (controls.BACK)
		{
			Mods.currentModDirectory = topMod;
			
			if (reset)
			{
				FlxG.sound.music.stop();
				correctTopMod();
				
				TitleState.initialized = false;
				TitleState.closedState = false;
				FlxG.switchState(() -> new Init());
			}
			else
			{
				if (goToMainMenu) FlxG.switchState(() -> new MainMenuState());
				else FlxG.switchState(() -> new MasterEditorMenu());
			}
		}

		if (FlxG.keys.anyJustPressed(debugKeys)) FlxG.switchState(() -> new ModMetaEditorState(modList[curDir].folder));

		super.update(elapsed);
	}
	
	function changeDir(change:Int = 0)
	{
		curDir += change;
		if (curDir > modList.length - 1) curDir = 0;
		if (curDir < 0) curDir = modList.length - 1;
		
		var pack = Mods.getPack(modList[curDir].folder);
		
		Mods.currentModDirectory = modList[curDir].folder;
		
		var iPath = pack == null ? Paths.image("branding/icon/fallback") : Paths.image(pack.iconFile);
		if (iPath == null) iPath = Paths.image("branding/icon/fallback");
		icon.loadGraphic(iPath);
		
		icon.setGraphicSize(45);
		icon.updateHitbox();
		icon.setPosition(box.x + 15, box.y);
		
		name.text = (pack == null ? modList[curDir].folder : pack.name);
		name.resetText();
		if (name.tooLong) name.initMove();

		indicator.text = '[${(curDir + 1)}/${modList.length}]';
		
		var text = (pack == null || (pack.description == null || pack.description == "")) ? "No description provided." : pack.description;
		
		description.text = text;
		description.setPosition(box.x + 10, box.y + 65);
		
		var daValue:String = isModEnabled(modList[curDir].folder) ? "enabled" : "disabled";
		checkbox.animation.play(daValue);

		handleListTxt();
	}
	
	function toggleMod()
	{
		var mod = modList[curDir];
		
		mod.enabled = !mod.enabled;
		
		var daValue:String = mod.enabled ? "enabled" : "disabled";
		checkbox.animation.play(daValue);
		
		if (!mod.enabled && mod.folder == topMod)
		{
			var index = curDir + 1;
			if (index > modList.length - 1) index = 0;
		}
		
		var fileStr:String = '';
		for (values in modList)
		{
			if (fileStr.length > 0) fileStr += '\n';
			fileStr += values.folder + '|' + (values.enabled ? '1' : '0');
		}
		
		FlxG.sound.play(Paths.sound("cancelMenu"));
		File.saveContent('modsList.txt', fileStr);
		handleListTxt();
	}
	
	function makeTopMod(tempMod)
	{
		var mod = tempMod;
		
		reset = true;
		Mods.currentModDirectory = mod.folder;
		Mods.updateModList(mod.folder);
		Mods.loadTopMod();
		
		topMod = mod.folder;
		topModIndex = curDir;
		
		if (!modList[curDir].enabled) toggleMod();
		
		FlxG.sound.play(Paths.sound('confirmMenu'));
		handleListTxt();
		// Logger.log('${modList[curDir]} is now prioritized');
	}
	
	function isModEnabled(mod:String = '')
	{
		var list = CoolUtil.coolTextFile('modsList.txt');
		
		for (i in list)
		{
			if (StringTools.contains(i, mod))
			{
				var e = StringTools.contains(i, '|1');
				return e;
			}
		}
		
		return true;
	}
	
	function correctTopMod()
	{
		if (!modList[topModIndex].enabled)
		{
			for (i in modList)
			{
				if (i.enabled) makeTopMod(i);
			}
		}
	}
	
	function handleListTxt()
	{
		selectorArrow.y = listtxt.members[curDir].y;
		
		for (i in 0...modList.length)
		{
			if (listtxt.members[i].text == topMod) listtxt.members[i].color = FlxColor.YELLOW;
			else listtxt.members[i].color = (listtxt.members[i].text == modList[i].folder && modList[i].enabled) ? FlxColor.LIME : FlxColor.WHITE;
		}
	}
}
