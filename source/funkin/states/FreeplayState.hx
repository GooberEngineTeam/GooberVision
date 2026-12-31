package funkin.states;

import funkin.input.TurboControl;
import funkin.input.TurboControl.TurboControlGroup;
import funkin.backend.FallbackState;
import funkin.states.editors.ChartConverterState;
import funkin.data.Chart.ChartFormat;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import flixel.util.FlxStringUtil;
import flixel.addons.display.FlxBackdrop;

import funkin.game.shaders.AngleMask;

import funkin.backend.Difficulty;
import funkin.Mods;
import funkin.data.SongMetaData;
import funkin.states.editors.ChartEditorState;
import funkin.data.WeekData;
import funkin.states.*;
import funkin.states.substates.*;
import funkin.data.*;
import funkin.objects.*;
import funkin.objects.freeplay.DifficultyStuff;
import funkin.objects.freeplay.*;

class FreeplayState extends MusicBeatState
{
	public static var vocals:Null<FlxSound> = null;
	
	public var debugBG:FlxSprite;
	public var debugTxt:FlxText;
	
	public var songs:Array<FreeplaySong> = [];
	
	public var freeplayTabs:Array<FreeplayTab> = [];
	
	public static var currentTab:Int = 0;
	
	public var selector:FlxText;
	
	public static var curSelected:Int = 0;
	
	public var curDifficulty:Int = -1;
	
	public static var lastDifficultyName:String = '';
	
	public var scoreText:FreeplayScore;
	public var ratingText:AtlasText;
	public var tabText:FlxText;
	public var tabHint:FlxText;
	public var lerpScore:Int = 0;
	public var lerpRating:Float = 0;
	public var intendedScore:Int = 0;
	public var intendedRating:Float = 0;
	
	public var grpSongs:FlxTypedGroup<SongMenuItem>;

	var diffSelLeft:DifficultySelector;
	var diffSelRight:DifficultySelector;
	
	public var pinkBack:FlxSprite;
	public var arrowloop:FlxBackdrop;
	var colorTween:FreeplayColorTweener;
	
	var sprDifficulty:DifficultySprite;

	var bgDad:FlxSprite;

	var mayGoToChartConverter:Bool = false;
	
	var canFixMusic:Bool = true;

	var turboGroup:TurboControlGroup;
	var turboDown:TurboControl;
	var turboUp:TurboControl;
	
	override function create()
	{
		FunkinAssets.cache.clearStoredMemory();
		
		persistentUpdate = true;
		PlayState.isStoryMode = false;
		WeekData.reloadWeekFiles(false);
		
		colorTween = new FreeplayColorTweener(this);
		
		DiscordClient.changePresence("In the Menus");
		
		turboGroup = new TurboControlGroup();
		add(turboGroup);
		
		turboDown = TurboControl.fromAction('ui_down');
		turboGroup.add(turboDown);
		
		turboUp = TurboControl.fromAction('ui_up');
		turboGroup.add(turboUp);
		
		loadFreeplayData();
		
		if (freeplayTabs.length == 0)
		{
			CoolUtil.setTransSkip(true, false);
			persistentUpdate = false;
			FlxG.switchState(() -> new FallbackState('Cannot load Freeplay as there are no tabs loaded.', () -> FlxG.switchState(new MainMenuState())));
			return;
		}
		
		initStateScript();
		
		scriptGroup.set('SongMetadata', FreeplaySong); // backwards compat bs ig
		scriptGroup.set('FreeplaySong', FreeplaySong);
		scriptGroup.set('WeekData', WeekData);

		pinkBack = new FlxSprite().loadGraphic(Paths.image('menus/freeplay/pinkBack'));
		pinkBack.color = 0xFFFFD4E9; // sets it to pink!
		add(pinkBack);
		
		arrowloop = new FlxBackdrop(Paths.image('editors/noteSkinEditor/arrowloop'), X);
		arrowloop.setGraphicSize(1280 * 2);
		arrowloop.updateHitbox();
		arrowloop.screenCenter();
		arrowloop.scrollFactor.set();
		arrowloop.alpha = 0.75;
		add(arrowloop);

		bgDad = new FlxSprite(pinkBack.width * 0.74, 0).loadGraphic(Paths.image('menus/freeplay/freeplayBGdad'));
		bgDad.setGraphicSize(0, FlxG.height); // this makes the texture sizes consistent, for the angle shader
		bgDad.updateHitbox();
		bgDad.shader = new AngleMask();
		add(bgDad);
		
		grpSongs = new FlxTypedGroup<SongMenuItem>();
		add(grpSongs);
		
		sprDifficulty = new DifficultySprite(90, 80);
		add(sprDifficulty);

		var overhangStuff:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 64, FlxColor.BLACK);
		add(overhangStuff);

		var fnfFreeplay:FlxText = new FlxText(8, 8, 0, 'FREEPLAY', 48);
		fnfFreeplay.font = Paths.DEFAULT_FONT;
		add(fnfFreeplay);

		tabText = new FlxText(8, 8, FlxG.width - 8 - 8, '', 24);
		tabText.setFormat(fnfFreeplay.font, 24, FlxColor.WHITE, RIGHT);
		add(tabText);

		tabHint = new FlxText(tabText.x, tabText.y + 28, FlxG.width - 8 - 8, "Press TAB to switch tabs.", 24);
		tabHint.setFormat(tabText.font, 24, FlxColor.GRAY, RIGHT);
		add(tabHint);
		
		if (freeplayTabs.length <= 1) tabHint.kill();
		
		if (freeplayTabs.length == 0) tabText.kill();
		
		var textBG:FlxSprite = new FlxSprite(0, FlxG.height - 26).makeGraphic(FlxG.width, 26, 0xFF000000);
		textBG.alpha = 0.6;
		add(textBG);
		
		final leText:String = "Press SPACE to listen to the Song / Press CTRL to open the Gameplay Changers Menu / Press RESET to Reset your Score and Accuracy.";
		final size:Int = 16;
		
		var text:FlxText = new FlxText(textBG.x, textBG.y + 4, FlxG.width, leText, size);
		text.setFormat(Paths.DEFAULT_FONT, size, FlxColor.WHITE, RIGHT);
		text.scrollFactor.set();
		add(text);
		
		var fnfHighscoreSpr:FlxSprite = new FlxSprite(860, 70);
		fnfHighscoreSpr.frames = Paths.getSparrowAtlas('menus/freeplay/highscore');
		fnfHighscoreSpr.animation.addByPrefix('highscore', 'highscore small instance 1', 24, false);
		fnfHighscoreSpr.setGraphicSize(0, Std.int(fnfHighscoreSpr.height * 1));
		fnfHighscoreSpr.updateHitbox();
		add(fnfHighscoreSpr);

		new FlxTimer().start(FlxG.random.float(12, 50), function(tmr)
		{
			fnfHighscoreSpr.animation.play('highscore');
			tmr.time = FlxG.random.float(20, 60);
		}, 0);

		scoreText = new FreeplayScore(460, 60, 7, 100);
		add(scoreText);

		var clearBoxSprite:FlxSprite = new FlxSprite(1165, 65).loadGraphic(Paths.image('menus/freeplay/clearBox'));
		add(clearBoxSprite);

		ratingText = new AtlasText(1185, 87, '69', FREEPLAY_CLEAR);
		add(ratingText);

		diffSelLeft = new DifficultySelector(20, 70, false);
		add(diffSelLeft);

		diffSelRight = new DifficultySelector(325, 70, true);
		add(diffSelRight);

		debugBG = new FlxSprite().makeScaledGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		debugBG.alpha = 0;
		add(debugBG);
		
		debugTxt = new FlxText(25, 0, FlxG.width - 50, '', 32);
		debugTxt.setFormat(Paths.DEFAULT_FONT, 32, FlxColor.WHITE, CENTER, OUTLINE_FAST, FlxColor.BLACK);
		debugTxt.borderSize = 2;
		debugTxt.screenCenter(Y);
		add(debugTxt);
		
		scoreText.updateScore(0);

		intendedRating = 0;

		WeekData.setDirectoryFromWeek();
		
		changeTab();
		
		changeDiff();
		
		if (lastDifficultyName == '') lastDifficultyName = Difficulty.defaultDifficulty;
		curDifficulty = Math.round(Math.max(0, Difficulty.defaultDifficulties.indexOf(lastDifficultyName)));
		
		super.create();
		scriptGroup.call('onCreate', []);
	}
	
	override function closeSubState()
	{
		changeSelection();
		persistentUpdate = true;
		super.closeSubState();
	}
	
	function createSongs()
	{
		for (i in 0...songs.length)
		{
			var songText:SongMenuItem = grpSongs.recycle(SongMenuItem); 

			songText.init(FlxG.width, 0, songs[i]);
			songText.y = songText.intendedY(i + 1) + 10;
			songText.targetPos.x = songText.x;
			songText.ID = i;
			songText.capsule.alpha = 0.5;
			songText.songText.visible = false;

			songText.checkClip();
			songText.forcePosition();

			grpSongs.add(songText);
			
			Mods.currentModDirectory = songs[i].folder;
		}
		
		changeSelection();
	}
	
	public function addSong(songName:String, ?info:Array<Dynamic>, weekName:String = "")
	{
		var displayName:String = songName;
		var icon:String = "face";
		var color:String = "#8DA399";
		var iconFrames:Int = 2;

		var capsuleStyle:String = "default";
		var capsuleColor:String = "#00CCFF";
		
		final meta = getSongMeta(songName);
		
		if (meta == null && info != null)
		{
			if (info[0] != null) displayName = info[0];
			if (info[1] != null) icon = info[1];
			if (info[2] != null) color = FlxColor.fromInt(info[2]).toHexString();
		}
		else if (meta != null)
		{
			if (meta.displayName != null) displayName = meta.displayName;
			if (meta.freeplayIcon != null) icon = meta.freeplayIcon;
			if (meta.freeplayIconFrames != null) iconFrames = meta.freeplayIconFrames;
			if (meta.freeplayColor != null) color = meta.freeplayColor;

			if (meta.fpCapsuleStyle != null) capsuleStyle = meta.fpCapsuleStyle;
			if (meta.fpCapsuleColor != null) capsuleColor = meta.fpCapsuleColor;
		}
		
		songs.push(new FreeplaySong(songName, displayName, weekName, icon, iconFrames, FlxColor.fromString(color), capsuleStyle, capsuleColor));
	}
	
	function weekIsLocked(name:String):Bool
	{
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		if (leWeek == null) return false;
		
		return (!leWeek.startUnlocked
			&& leWeek.weekBefore.length > 0
			&& (!StoryMenuState.weekCompleted.exists(leWeek.weekBefore) || !StoryMenuState.weekCompleted.get(leWeek.weekBefore)));
	}
	
	var busy:Bool = false;
	var instPlaying:Int = -1;
	var arrowSpeed:Float = 0;
	
	override function update(elapsed:Float)
	{
		if ((FlxG.sound.music != null && FlxG.sound.music.volume < 0.7) && canFixMusic)
		{
			FlxG.sound.music.volume += 0.5 * FlxG.elapsed;
		}
		
		if (freeplayTabs.length == 0) return;
		
		lerpScore = Math.floor(FlxMath.lerp(lerpScore, intendedScore, FlxMath.bound(elapsed * 24, 0, 1)));
		lerpRating = FlxMath.lerp(lerpRating, intendedRating, FlxMath.bound(elapsed * 12, 0, 1));
		
		if (Math.abs(lerpScore - intendedScore) <= 10) lerpScore = intendedScore;
		if (Math.abs(lerpRating - intendedRating) <= 0.01) lerpRating = intendedRating;
		
		scoreText.updateScore(lerpScore);

		ratingText.text = '${Math.floor(lerpRating * 100)}';

		switch (ratingText.text.length)
		{
			case 3: ratingText.offset.x = 10;
			case 2: ratingText.offset.x = 0;
			case 1: ratingText.offset.x = -24;
			default: ratingText.offset.x = 0;
		}

		if (arrowloop != null) arrowloop.x += 0.25 * (arrowSpeed * 240);
		
		if (!busy)
		{
			arrowSpeed = (elapsed * 2);
			
			var shiftMult:Int = 1;
			if (FlxG.keys.pressed.SHIFT) shiftMult = 3;
			
			if (freeplayTabs.length > 1)
			{
				if (FlxG.keys.justPressed.TAB)
				{
					if (FlxG.keys.pressed.SHIFT) changeTab(-1);
					else changeTab(1);
					
					changeDiff();
					changeSelection();
				}
			}
			
			if (songs.length > 1)
			{
				if(FlxG.keys.justPressed.HOME)
				{
					curSelected = 0;
					changeSelection();
				}
				else if(FlxG.keys.justPressed.END)
				{
					curSelected = songs.length - 1;
					changeSelection();	
				}
				if (turboDown.PRESSED || turboUp.PRESSED)
				{
					changeSelection((controls.UI_UP ? -shiftMult : shiftMult));
					changeDiff();
				}

				if(FlxG.mouse.wheel != 0)
				{
					changeSelection(-shiftMult * FlxG.mouse.wheel);
					changeDiff();
				}
			}
			
			if (mayGoToChartConverter)
			{
				if (controls.ACCEPT)
				{
					FlxG.switchState(() -> new funkin.states.editors.ChartConverterState());
					ChartConverterState.goToFreeplay = true;
				}
				if (controls.BACK)
				{
					mayGoToChartConverter = false;
					changeSelection();
				}
				
				super.update(elapsed);
				return;
			}
			
			if (FlxG.keys.justPressed.SEVEN)
			{
				persistentUpdate = false;
				openSubState(new funkin.states.editors.SongMetaEditor(songs[curSelected].songName));
				return;
			}
			
			if (controls.UI_LEFT_P)
			{
				changeDiff(-1);
				diffSelLeft.moveShitDown();
			}
			else if (controls.UI_RIGHT_P)
			{
				changeDiff(1);
				diffSelRight.moveShitDown();
			}
			else if (controls.UI_UP_P || controls.UI_DOWN_P) changeDiff();
			
			if (controls.BACK)
			{
				busy = true;
				FlxTween.globalManager.clear();
				FlxTimer.globalManager.clear();

				persistentUpdate = false;
				if (colorTween != null) colorTween.cancelTween();
				
				FlxG.sound.play(Paths.sound('cancelMenu'));
				FlxG.switchState(new MainMenuState());
			}
			
			if (FlxG.keys.justPressed.CONTROL)
			{
				persistentUpdate = false;
				openSubState(new GameplayChangersSubstate());
			}
			else if (FlxG.keys.justPressed.SPACE)
			{
				if (instPlaying != curSelected)
				{
					destroyFreeplayVocals();
					if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
					Mods.currentModDirectory = songs[curSelected].folder;
					PlayState.SONG = Chart.fromSong(songs[curSelected].songName, curDifficulty);
					
					// ??? why would you ever to do rewrite this
					if (PlayState.SONG.needsVoices) vocals = new FlxSound().loadEmbedded(Paths.voices(PlayState.SONG.song));
					else vocals = new FlxSound();
					
					FlxG.sound.list.add(vocals);
					FunkinSound.playMusic(Paths.inst(PlayState.SONG.song), 0.7);
					vocals.play();
					vocals.persist = true;
					vocals.looped = true;
					vocals.volume = 0.7;
					instPlaying = curSelected;
				}
			}
			else if (controls.ACCEPT)
			{
				busy = true;

				persistentUpdate = false;
				
				final songName = Paths.sanitize(songs[curSelected].songName.toLowerCase());
				
				final songRet = PlayState.prepareForSong(songName, curDifficulty, false);
				
				if (songRet != null)
				{
					var error = songRet.toString();
					
					if (error.contains('incompatible format') && !error.contains(ChartFormat.UNKNOWN)) // scuffed method...
					{
						error += "\n\nIf you'd like to enter the chart converter press Accept.\nOtherwise, press Cancel to go back";
						mayGoToChartConverter = true;
					}
					
					final message = 'Failed to load song.\nException: $error';
					debugBG.alpha = 0.7;
					debugTxt.text = message;
					debugTxt.screenCenter(Y);

					busy = false;
					
					FlxG.sound.play(Paths.sound('cancelMenu'));
					
					super.update(FlxG.elapsed);
					return;
				}
				
				colorTween?.cancelTween();
				
				if (FlxG.keys.pressed.SHIFT) FlxG.switchState(new ChartEditorState());
				else
				{
					FlxG.sound.play(Paths.sound('confirmMenu'));

					canFixMusic = false;

					grpSongs.members[curSelected].forcePosition();
					grpSongs.members[curSelected].confirm();

					FlxTween.color(pinkBack, 0.33, 0xFFFFD0D5, 0xFF171831, {ease: FlxEase.quadOut});
					FlxTween.num(arrowSpeed, 0, 0.33, {ease: FlxEase.quadOut}, shitshitfuckfuck -> arrowSpeed = shitshitfuckfuck);

					new FlxTimer().start(1, function(tmr:FlxTimer)
					{
						persistentUpdate = false;
						Mods.currentModDirectory = songs[curSelected].folder;
						
						PlayState.chartingMode = false;
						FlxG.switchState(new PlayState());
					});
				}
				
				if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;
				
				destroyFreeplayVocals();
			}
			else if (controls.RESET)
			{
				persistentUpdate = false;
				openSubState(new ResetScoreSubState(songs[curSelected].displayName, curDifficulty, songs[curSelected].songCharacter));
				FlxG.sound.play(Paths.sound('scrollMenu'));
			}
		}
		
		super.update(elapsed);
	}
	
	public static function destroyFreeplayVocals()
	{
		if (vocals != null)
		{
			vocals.stop();
			vocals.destroy();
		}
		vocals = null;
	}
	
	function loadFreeplayData()
	{
		var mods:Array<{folder:String, enabled:Bool}> = Mods.getListAsArray();
		
		for (i in mods)
		{
			if (!i.enabled) continue;
			
			var freeplayData = getFreeplayData(i.folder);
			Mods.currentModDirectory = i.folder;
			
			var tabs = freeplayData?.tabs ?? null;
			
			if (tabs == null)
			{
				var dir = FunkinAssets.readDirectory('content/${i.folder}/data/weeks');
				
				var fromWeeks = [];
				for (week in dir)
				{
					final sanitizedWeek = Paths.sanitize(week).replace('.json', '');
					fromWeeks.push(sanitizedWeek);
				}
				
				tabs = [];
				tabs.push(
					{
						title: i.folder,
						directory: i.folder,
						fromWeeks: fromWeeks,
						songs: [],
					});
			}
			
			for (tab in tabs)
			{
				tab.directory = i.folder;
				freeplayTabs.push(tab);
			}
		}
	}
	
	function getSongMeta(song:String):Null<SongMetaData>
	{
		var path = SongMeta.getFromPath(Paths.json('$song/data/meta'));
		
		if (path == null) path = SongMeta.getFromPath(Paths.json('$song/meta'));
		
		return path;
	}
	
	function getFreeplayData(modFolder:String):Null<FreeplayData>
	{
		final freeplayDataPath = Paths.getPath('data/freeplay.json', modFolder, true);
		
		return FunkinAssets.exists(freeplayDataPath) ? FunkinAssets.parseJson5(FunkinAssets.getContent(freeplayDataPath)) : null;
	}
	
	function loadTab(tab:Int):Void
	{
		var tab = freeplayTabs[tab];
		if (tab.songs == null) tab.songs = [];
		
		if (tab.fromWeeks != null)
		{
			for (weekName in tab.fromWeeks)
			{
				if (weekIsLocked(weekName)) continue;
				
				var week:WeekData = WeekData.weeksLoaded[weekName];
				
				WeekData.setDirectoryFromWeek(week);
				
				// if week is null go to next item in loop
				if (week == null || (week.songs == null || week.songs.length <= 0)) continue;
				
				for (song in week.songs)
				{
					final name = Paths.sanitize(song[0]);
					final icon = song[1];
					final color = song[2];
					
					addSong(name, [name, icon, color]);
				}
			}
		}
		else Mods.currentModDirectory = tab.directory;
		for (song in tab.songs) addSong(song);
	}
	
	function changeDiff(change:Int = 0)
	{
		debugBG.alpha = 0;
		debugTxt.text = '';
		
		curDifficulty = FlxMath.wrap(curDifficulty + change, 0, Difficulty.difficulties.length - 1);
		
		sprDifficulty.change(Difficulty.difficulties[curDifficulty]);
		lastDifficultyName = Difficulty.difficulties[curDifficulty];
		
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
		
		PlayState.storyMeta.difficulty = curDifficulty;
	}
	
	function changeSelection(diff:Int = 0)
	{
		debugBG.alpha = 0;
		debugTxt.text = '';
		
		if (diff != 0) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		
		curSelected = FlxMath.wrap(curSelected + diff, 0, songs.length - 1);
		
		var newColor:Int = songs[curSelected].color;
		colorTween.tweenColor(newColor);
		
		for (idx => item in grpSongs.members)
		{
			idx += 1;
			
			item.targetPos.y = item.intendedY(idx - curSelected);
			
			item.selected = false;
			
			if (idx == curSelected + 1) item.selected = true;
			
			item.targetPos.x = 270 + (60 * (Math.sin(idx - curSelected)));
		}
		
		Mods.currentModDirectory = songs[curSelected].folder;
		
		Difficulty.reset();
		
		var songMeta = getSongMeta(songs[curSelected].songName);
		
		var weekDiffs:Array<String> = [];
		var songWeek = WeekData.weeksLoaded[songs[curSelected].week];
		if (songWeek != null) weekDiffs = songWeek.difficulties;
		
		if (songMeta != null && songMeta.difficulties != null) Difficulty.difficulties = songMeta.difficulties;
		else if (weekDiffs != null && weekDiffs.length > 0) Difficulty.difficulties = weekDiffs;
		
		if (Difficulty.difficulties.contains(Difficulty.defaultDifficulty))
		{
			curDifficulty = Math.round(Math.max(0, Difficulty.defaultDifficulties.indexOf(Difficulty.defaultDifficulty)));
		}
		else curDifficulty = 0;
		
		var newPos:Int = Difficulty.difficulties.indexOf(lastDifficultyName);
		if (newPos > -1) curDifficulty = newPos;
		
		intendedScore = Highscore.getScore(songs[curSelected].songName, curDifficulty);
		intendedRating = Highscore.getRating(songs[curSelected].songName, curDifficulty);
	}
	
	function changeTab(diff:Int = 0)
	{
		if (diff != 0) FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		
		var len = freeplayTabs.length - 1;
		if (len < 0) len = 0;
		
		currentTab = FlxMath.wrap(currentTab + diff, 0, len);
		tabText.text = "[ " + (freeplayTabs[currentTab].title ?? 'Unknown') + " ]";

		for (cap in grpSongs.members)
		{
			cap.songText.resetText();
			cap.kill();
		}
		
		clearSongs();
		
		loadTab(currentTab);
		
		createSongs();
	}
	
	function clearSongs()
	{
		songs = [];
		
		if (grpSongs != null)
		{
			grpSongs.forEach(song -> song?.destroy());
			
			grpSongs.clear();
		}
	}
}

class FreeplaySong
{
	public var displayName:String = "";
	public var songName:String = "";
	public var week:String = "";
	public var songCharacter:String = "";
	public var iconFrames:Int = 2;
	public var color:Int = -7179779;
	public var folder:String = "";

	public var capsuleStyle:String = "default";
	public var capsuleColor:String = "#00CCFF";
	
	public function new(song:String, displayName:String, week:String, songCharacter:String, iconFrames:Int, color:Int, capsuleStyle:String, capsuleColor:String)
	{
		this.songName = song;
		this.displayName = displayName;
		this.week = week;
		this.songCharacter = songCharacter;
		this.iconFrames = iconFrames;
		this.color = color;
		this.folder = Mods.currentModDirectory;
		if (this.folder == null) this.folder = '';
		this.capsuleStyle = capsuleStyle;
		this.capsuleColor = capsuleColor;
	}
}

typedef FreeplayData =
{
	var tabs:Array<FreeplayTab>;
}

typedef FreeplayTab =
{
	var title:String;
	
	// if you load a mod freshly without any week jsons the currentModDirectory isn't set
	// you dont have to define this in the mod folder but like you can i guess
	var directory:String;
	
	var ?fromWeeks:Array<String>;
	var ?songs:Array<String>;
}
