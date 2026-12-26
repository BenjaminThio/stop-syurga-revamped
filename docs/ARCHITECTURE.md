# How the game is built

## The map

```
Scenes/        one file for each screen. The game starts with boot.tscn
Instances/     parts that scenes are made of (bullets, menus, effects)
Locale/        all texts, one CSV file for each area
Scripts/
  Core/        used everywhere, knows nothing about battles or menus
    Touch/     direction pad and buttons for phones
    Leaderboard/  the online ranking: talks to LASMA
  Data/        what is saved, and shared numbers
  Components/  small reusable parts: Typewriter, ChoiceMenu, Health, Shaker ...
  Battle/      the fight: States, Events, Attacks, Projectiles, Soul
  Encounter/   the corridor
  Intro/  Menus/  Effects/
EasterEgg/     the museum
Tests/         automatic tests and the benchmark (not exported)
Unused/  Gimp/  Test/    not imported and not exported
```

**The one rule that keeps it tidy:** `Core`, `Data` and `Components` never use anything from `Battle`, `Encounter` or `Menus`. `Health` does not know there is a battle, so it works for the player and for the villain.

### The eight autoloads

| Name | Job | You will use |
|---|---|---|
| `Lang` | languages | `Lang.text(&"KEY", {"name": x})`, `Lang.lines("PREFIX")` |
| `Controls` | keys and their names | `Controls.describe(&"accept")` gives "Z or ENTER", or "Z" on a phone |
| `Touch` | direction pad and buttons on phones | `Touch.is_active` |
| `Audio` | music and sounds | `Audio.play(&"hurt")`, `Audio.play_music(MUSIC)` |
| `Save` | profile, settings and online record | `Save.profile.gold += 5`, `Save.write()` |
| `Scenes` | transitions and loading | `Scenes.change(Scenes.BATTLE, Scenes.Style.HEART)` |
| `Session` | what is remembered until the game closes | `Session.is_story_mode()` |
| `Leaderboard` | sends the highest EXP to the online ranking | `Leaderboard.report(Save.profile)` |

An autoload is a global variable, so there should be few. Everything else is handed over: a battle state gets its `battle`, an attack gets its `soul` and its `box`.

---

## The battle

`Battle` owns the parts. A **state machine** decides what happens, and only one state is active at a time.

```mermaid
flowchart LR
  Opening --> ActionSelect
  ActionSelect --> TargetSelect --> Fight & ActMenu
  ActionSelect --> ItemMenu & MercyMenu
  Fight & ActMenu & ItemMenu & MercyMenu --> Events --> EnemyTurn --> ActionSelect
  Fight --> Victory --> Leave
  MercyMenu --> Spared & Fled --> Leave
  EnemyTurn --> GameOver
```

The old version had many `bool` variables (`can_attack`, `is_speaking`, `is_in_menu` ...) and every script checked several of them. With ten switches there are 1024 combinations, and most of them are bugs. With a state machine there are 14 states, and each is a file of about 30 lines.

**What the villain says is a list, not a function.** An `EventSequence` is filled first and then played, one event after the other:

```gdscript
battle.play(EventSequence.new()
		.narrate(Lang.lines("HUG"))          # text in the box
		.speak(Lang.lines("HUG_REPLY"))      # the villain answers
		.do(func() -> void: battle.villain.attack -= 1)
		.then(Battle.ENEMY_TURN))            # and what follows
```

---

## Phones and tablets

The buttons on the screen send the same **actions** as the keyboard (`accept`, `left` ...). A script that asks `event.is_action_pressed(&"accept")` works on a phone without a change. A script that asks for a key (`KEY_Z`) does not, so never do that.

- `TouchTarget` is the base of `DirectionPad` and `TouchButton`. `touch_controls.gd` (the autoload) only remembers which finger holds which of them.
- **The pad is one circle**, not four buttons. `direction_pad.gd` takes the vector from the middle to the finger. Closer than 20% of the radius means nothing. Otherwise `angle()` (which is `atan2`) picks one of eight equal parts of 45°, and `SECTORS` says which actions belong to it: one, or two in the slanted parts. The cross is only a picture.
- **A border has a tolerance of 6°** (`STICKY_ANGLE`). A thumb is never still, and without it one "up" would become three.
- **Menus and the shield need exactly one direction**, but a tap is never exactly straight. When a finger lands in a slanted part, both actions are pressed, and the smaller one carries a mark. `DirectionPad.is_minor(event)` tells you. `ChoiceMenu` and the shield skip those, everything else can ignore it. When the finger is lifted, both are released one after the other, and `DirectionPad.is_lifted(event)` tells this apart from sliding on.
- `ScreenFit` makes room for the buttons. A computer shows black bars around the picture, and nothing can be drawn on them. On a phone the viewport is as large as the screen, and `global_canvas_transform` moves the picture into the middle. For your scenes nothing changes: (0, 0) is still the corner of the picture and it is still 1152 x 648.
- So a full-screen scene has the **fixed size** 1152 x 648 instead of "Full Rect". In code use `ScreenFit.GAME_SIZE`, not `get_viewport_rect()`.
- **Back button of Android:** it cancels, and in the main menu it leaves the game. If your screen opens *inside* another scene, set `Controls.way_back = _close` when it opens and `Controls.way_back = Callable()` when it closes.
- **A scene that needs long for its first picture** (3D) belongs in `SLOW_SCENES` in `scene_manager.gd`. Then a beating heart is shown while it loads.
- Is something below the buttons? Give it a child `TouchPlacement` with another position. For a whole menu on the left, add a `BesidePad`: it moves the menu to the right, only as far as the pad needs on this screen.

Try it on your computer: with a touch screen, touch the window. Without one, run the touch test below.

---

## The online leaderboard

```mermaid
flowchart LR
  VictoryState -- report --> Leaderboard
  Leaderboard -- "highest EXP, player id" --> Save
  Leaderboard --> LasmaClient
  LeaderboardPanel --> LasmaClient
  LasmaClient <-- HTTPS --> LASMA
```

| File | Job |
|---|---|
| `leaderboard_config.gd` | address, app id and **write key** |
| `lasma_client.gd` | sends one question, waits for the answer. Knows nothing about this game |
| `lasma_answer.gd`, `leaderboard_entry.gd` | turn the answer into typed objects, and errors into a `Problem` |
| `leaderboard.gd` (autoload) | decides *when* to send, and never twice |
| `Data/leaderboard_record.gd` | what is saved: `leaderboard_player_id`, `highest_exp` ... |
| `Menus/Leaderboard/` | the screen |

**Before players can send scores:**

1. Open `Scripts/Core/Leaderboard/leaderboard_config.gd` and replace `NO_WRITE_KEY` in the line `const WRITE_KEY: String = NO_WRITE_KEY` by your key in quotes: `"lsk_..."`.
2. Export all versions again. The key is inside of the game, so the files in `Builds/` do not have it.
3. **Do not commit the key** if other people can see your repository. `git update-index --skip-worktree Scripts/Core/Leaderboard/leaderboard_config.gd` tells git to ignore your change (the file has to be committed once without the key).

Everybody can take the key out of an exported game, above all out of the web version. That is not a mistake in the game: whatever a player's computer can send, the player can send, too. If somebody cheats, delete the line in your console, or make a new key and export again.

**What happens when something goes wrong**

- *No internet after a victory:* the record stays in the save file. It is sent after the next record, or when somebody opens the leaderboard.
- *The first answer gets lost* (the connection breaks, the player closes the game): the player may be on the board, but the game does not know the id. Next time it first looks for a line with this name, this score and this time. Otherwise there would be two lines.
- *You delete a player in the console:* the next record adds the player again.
- *Reset:* the player keeps the line and the highest EXP. The name on the board changes with the next record.

**More categories later** (perfect hits, victories ...): LASMA has one score for each app. So make one app for each category, give `LasmaClient` another `app_id`, and keep one `LeaderboardRecord` for each. The screen only needs to know which one to show.

**Do not switch on `HTTPRequest.use_threads`.** It looks faster, but a thread that waits for a silent server cannot be stopped. At the timeout the whole game would stand still. Without it the slowest frame was 10 ms.

**A long list needs few nodes.** `LeaderboardList` has 9 rows. The one that leaves at the top comes back at the bottom with the next player.

---

## Recipes

### A new attack

1. Create `Scripts/Battle/Attacks/fire_rain_attack.gd`:

```gdscript
class_name FireRainAttack
extends BattleAttack
## Fireballs rain into the box.

const FIREBALL: PackedScene = preload("res://Instances/Projectiles/fireball.tscn")


func _perform() -> void:
	for i: int in 30:
		var fireball: Fireball = FIREBALL.instantiate()
		fireball.position = Vector2(randf_range(450.0, 700.0), 280.0)
		add_child(fireball)
		fireball.fly_to(fireball.global_position + Vector2.DOWN)
		await wait(0.25)
	await wait(1.0)
```

2. Add it to the list in `attack_catalog.gd` (name, size of the box, kind of heart, seconds before it starts, how to create it):

```gdscript
		AttackSpec.new("FIRE_RAIN", WIDE, Soul.Form.DETERMINATION, 0.5,
				func() -> BattleAttack: return FireRainAttack.new()),
```

I tried exactly this, and it works. The story and the single attack menu read the same list. Use `wait()` of the attack and not `create_timer`: it stops when the player dies. Then run the attack test below.

### A new language

1. Add a column to each `Locale/*.csv`, with the language code in the first line (`credits.csv` is English only and needs none).
2. Let Godot import, then add the new `.translation` files in Project Settings > Localization.
3. Add the code to `LOCALES` in `language_manager.gd`, at the **end**: the save file stores the position. If the Undertale fonts cannot draw the language, add it to `CJK_LOCALES` too.
4. Optional: draw FIGHT, ACT, ITEM and MERCY for it and add the set to `PICTURES` in `action_bar.gd`. Without it the English pictures are shown.

Texts in scenes use `LocalizedLabel`, which changes by itself when the language changes.

### A new sound, shader, state, or screen

| New | Where to register it |
|---|---|
| Sound | `SOUNDS` in `audio_manager.gd` |
| Shader or particle effect | `ShaderWarmUp`, otherwise it freezes on first use |
| Battle state | a class that extends `BattleState`, a name in `battle.gd` and a line in `_add_states()` |
| Screen | a constant in `scene_manager.gd`, and the fixed size 1152 x 648. For the web also `LOAD_AHEAD` in `boot.gd` |
| Saved value | a typed variable with a default in `PlayerProfile` or `GameSettings`. Old save files still load |
| Test that wins battles or saves | start it with `SaveGuard.new()`. It protects your save file and the real leaderboard |

---

## Habits worth copying

- **Types everywhere.** `var speed: float = 3.0`. The editor then finds mistakes before you run the game. The project settings report untyped code as a warning.
- **`class_name` and small files.** If you cannot say in one sentence what a script does, it does two things.
- **Signals go up, calls go down.** A parent calls its child. A child only announces (`depleted.emit()`), and does not know who listens.
- **Resources of a scene are `preload` constants** at the top of the script.
- **Names instead of numbers.** `const GAP: float = 1.0` can be found and changed. A `1.0` in the middle of a function cannot.
- **Comments say why.** What the code does is already in the code.
- **Commit often, and add `.godot/` to `.gitignore`.** It is a cache that Godot can create again. At the moment it is part of your repository and makes every commit large. `git rm -r --cached .godot` removes it from git and keeps it on the disk.

---

## Tests

`GODOT` stands for the path of your Godot `_console.exe`. Run them in the project folder.

| Command | What it does |
|---|---|
| `GODOT --headless --path . res://Tests/check_all.tscn` | Compiles every script and loads every scene |
| `GODOT --path . res://Tests/attack_test.tscn` | Plays all 20 attacks |
| `GODOT --path . res://Tests/battle_flow_test.tscn` | Plays 16 battles: fight, items, mercy, death, very fast keys ... |
| `GODOT --headless --path . res://Tests/menu_test.tscn` | Settings, keys, saving, the secret, changing scenes |
| `GODOT --headless --path . res://Tests/leaderboard_test.tscn` | Ranking: sending, every error, lost answers, the screen. Uses its own small server, never the real one |
| `GODOT --headless --path . res://Tests/touch_test.tscn -- shape=844x390` | Plays with simulated fingers. Try `390x844` (upright) and `1024x768` (tablet) too |
| `GODOT --path . res://Tests/benchmark.tscn` | Nodes against RenderingServer, old typing against new |
| `GODOT --path . res://Tests/play.tscn -- scene=... steps=...` | Presses keys for you and takes pictures. See the top of `play.gd` |

The tests use their own save file, so yours is safe even if you close one in the middle.

## Export

Project > Export has five presets. They write to `Builds/`.

| Preset | Note |
|---|---|
| Web | Without threads, runs on any server. On itch.io upload the folder as ZIP and choose "This file will be played in the browser". It does not start by double-clicking `index.html`; test it with `python -m http.server` in the folder |
| Windows | One file |
| Linux | After downloading, players have to allow execution: `chmod +x "Stop Syurga.x86_64"` |
| macOS | Not signed by Apple, which needs a paid account. Players have to allow it under System Settings > Privacy & Security |
| Android | An APK for 64 and 32 bit phones. See below |

**Android needs two things on your computer**, in Editor > Editor Settings > Export > Android:

1. *Java SDK Path*: yours points to `jdk-21`, which does not exist. Set it to `C:/Program Files/Java/jdk-17`.
2. *A key.* Every app is signed, and an update must have the same key as the app before. The APK in `Builds/` is signed with a **test key** (`C:/Users/User/.android/debug.keystore`, password `android`), which is fine for your friends and for itch.io. For the Play Store create your own once, enter it in the export preset under *Keystore > Release*, and keep a copy in a safe place, never in git:

```
keytool -genkeypair -v -keystore stop-syurga.keystore -alias stopsyurga -keyalg RSA -keysize 2048 -validity 10000
```

An app with another key cannot replace the old one. It has to be uninstalled first, and that deletes the save.

If you ever make the Android preset again, tick *Permissions > Internet*. Without it the leaderboard says "cannot be reached" on every phone.

**iPhone:** an app can only be exported on a Mac with a paid Apple account. The web version is the way for iPhones.
