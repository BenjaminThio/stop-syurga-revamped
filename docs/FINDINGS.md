# What was wrong, why, and how to do it better

Measured on this PC (RTX 3050 laptop). How the new code is organised is in [ARCHITECTURE.md](ARCHITECTURE.md).

## 1. Your questions

### Why do Containers "update slower", and what is `await get_tree().process_frame`?

Containers are not slow. They **wait on purpose**. If you add 50 children, arranging them 50 times would be a waste. So `add_child()` only leaves a note, "sort me later", and Godot sorts once at the end of the frame. Until then all children sit at the same position. That is the tangle you saw.

`process_frame` is a signal which Godot sends at the start of every frame. `await` means "pause this function until the signal comes". One frame later the sorting is done, so your trick worked. But it shows one wrong frame, and it breaks if the node is deleted meanwhile.

Better, from best to last resort:

1. Do not read positions right after adding children. Let the container do its job.
2. Only need the size? `container.get_combined_minimum_size()` is correct immediately.
3. Need the positions? `await container.sort_children` waits for exactly the right thing.
4. The layout never changes? Then do not use a container.

### Should everything use the RenderingServer?

No. I measured it (`Tests/benchmark.tscn`), average time per frame:

| Moving pictures | Sprite2D nodes | RenderingServer | MultiMesh |
|---|---|---|---|
| 50 | 1.07 ms | 1.25 ms | 1.33 ms |
| 200 | 1.34 ms | 1.41 ms | 1.29 ms |
| 1000 | 1.95 ms | 2.05 ms | 1.75 ms |
| 5000 | 7.02 ms | 6.20 ms | 4.45 ms |

This game never shows more than about 300 nodes, so nodes are just as fast and much easier to use. The RenderingServer pays off with thousands of objects. **Measure first, then optimise.** (I could not watch the video itself, only read its description.)

The real cost was the text. The old code deleted and rebuilt one Label per letter, for every new letter:

| Typing a line of 90 letters | Average per letter | Slowest |
|---|---|---|
| Old: one Label per letter | 10.92 ms | 26.36 ms |
| New: one Label and `visible_characters` | 0.04 ms | 3.62 ms |

### Why did the game freeze when particles appeared, with the sound repeating?

A shader is a small program for the graphics card. It is compiled **when it is drawn for the first time**, and the game stands still until that is done. When the villain turned to dust, the old game stopped for **670 ms** the first time, and for 33 ms once the driver had the shader in its cache. On the web nothing is cached by the engine, so it happened on every visit. The sound started in the same moment, while the game could not continue. I did not trace exactly why it was heard repeating.

Now: `CPUParticles2D` (no extra shader), and `ShaderWarmUp` draws every effect once behind a black screen at the start.

### Why did the music continue in another browser tab?

A hidden tab gets no more frames, so `_process` and the intro stop. Sound runs in a separate part of the browser and continues. Two fixes:

- `WebTabGuard` listens to the browser event `visibilitychange` and pauses the whole sound system.
- The intro no longer counts its own time. It asks the music "where are you?" in every frame and shows the matching picture and text. **If two things must stay together, let one of them lead.** The measured difference is below 0.001 s.

## 2. What changed from Godot 4.2 to 4.7

| What you saw | Why | Now |
|---|---|---|
| The heart walks through the box | Since **4.7**, `polygon[3] = x` changes only a copy and the wall never hears about it ([GH-113228](https://github.com/godotengine/godot/pull/113228)) | Change a copy, then assign all of it: `polygon = points`. |
| `20.0 / 20.0` | Since **4.4**, a float is always printed with its `.0` ([GH-47502](https://github.com/godotengine/godot/pull/47502)) | Use `int` for whole numbers, or `roundi(x)` |
| `A - Physical` | The text was " (Physical)" and became " - Physical" in **4.6** ([GH-113418](https://github.com/godotengine/godot/pull/113418)), so your `replace()` found nothing | `Controls.key_name()` asks for the key, not for a text |
| Tapping Esc quits the game (you did not mention it) | Since **4.4** a tween also sends `finished` when its target was deleted ([GH-96216](https://github.com/godotengine/godot/pull/96216)). Yours was connected to `quit` | The tween is stopped first |
| Museum far too bright | The Compatibility renderer learned glow in **4.3** | Lights set again |
| Echo silent on the web | Since **4.3** the browser plays sounds itself, without effects | The echo is played as a stream |

The desktop version also ran with the Forward+ renderer, because only the mobile setting was changed. Now all versions use Compatibility and look the same.

**When you upgrade again:** read the page "Upgrading to Godot 4.x" for *every* version in between, and commit before you open the project.

## 3. The web version without threads

Godot cannot load in the background there. A "background" load of the battle stopped the picture for 520 ms, exactly when you pressed the button. Most of that was compiling scripts, not pictures. Now the scenes are loaded while "Click to start" is shown (about 3.4 s after opening the page). After the click, no frame took longer than 70 ms in my test, which went from the intro into a fight.

The download is smaller too: 90 MB became 49 MB, mainly by removing an unused light map and compressing the museum photos.

## 4. Old bugs that were fixed

**Battle**
- Level-up after a victory failed with a script error.
- A debug key was still active in the leg attack (`ui_accept`).
- Blue attacks hurt only at the moment of touching. Now they are checked all the time, so moving inside one really hurts. This makes them a bit harder.
- Falling pieces of the broken heart depended on the frame rate.
- Many nodes were created and never deleted.

**Menus**
- "Leaderboard" did nothing. Resetting also deleted the settings.
- The LED sign crashed in Malay: 5 colours for 6 letters.
- One wrong colour blocked the secret password until you reopened the menu.
- The sun was visible in every season. The version was still 2.1. The play time was never counted.
- The settings were saved on every mouse movement. Changing a key needed a second click.

**Story**
- Intro and credits drifted away from their music.
- The encounter loaded the complete battle only to read two positions, and never freed it.
- Timers (`create_timer`) continued after their scene was gone. Use a tween of the node, or `Wait.seconds(self, 1.0)`.
- Text errors such as "You're gonna to try" and "buisness", a doubled Chinese sentence, a stray space in Japanese.

## 5. New

- Transitions: curtain, diamonds, a closing heart, white flash.
- Sliding heart in menus, dust in the flashlight, screen shake, dissolving villain.
- Cancel (X) leaves settings, single attack and credits.
- A perfect hit needs 6 pixels or less to the middle.
- Old saves are read once and copied to a new file. The old file is not changed.

## 6. Phones

The game had no touch input. Now a direction pad (with diagonals) is on the left, and Z and X are on the right. F appears when there is a flashlight. How it works is in [ARCHITECTURE.md](ARCHITECTURE.md#phones-and-tablets). What I learned:

- **A button on the screen should press an action, not call a function.** Then the rest of the game does not have to know about it.
- **A finger is not a mouse.** There are several at once, they slide without being lifted, and Godot also reports the first one as a mouse, which would click on whatever is below the button.
- **One circle is better than four buttons.** Between four buttons there are gaps, and a thumb that slides falls into them. A circle has none: the angle of the finger decides. Eight equal parts of 45°, and in the slanted ones two directions at once.
- **Diagonals are not always good.** In a menu, a tap that is a bit off would press "down" and "right" together. So the smaller one of the two carries a mark, and menus and the green shield skip it.
- **A finger at the border between two directions trembles.** The direction only changes when the finger is 6° past the border. Without this the purple heart hopped two webs instead of one.
- **Look at the narrowest phone, too.** On a wide phone the pad is beside the picture. On an old 16:9 phone it was over the words of the main menu and the settings. Now both move aside (`BesidePad`). In the battle there is no room for that, so the pad covers the edge of the text box there, and you can see through it.
- **The back button of Android belongs to the innermost screen.** At first it closed the whole game from the leaderboard and from the name question. Now a screen inside another one sets `Controls.way_back`.
- **Do not trust every number of the engine.** In Godot's web version, `InputEventScreenDrag.relative` is wrong with two fingers: it is the distance to the *other* finger, and the view in the museum spun wildly. On Android, `DisplayServer.screen_get_scale()` returns less than the real density, so the buttons were much too small. The code now measures the way itself and uses `screen_get_dpi()`.
- **A phone can close a paused app at any moment** and tells nobody. So the game saves when it is paused.
- **Some settings make no sense there.** The list of keys waited for a key that a phone does not have, and there was no way out.
- **Some waits cannot be removed, only explained.** The first visit to the museum compiles its 3D shaders: 25 s on the slow emulator, 5.5 s once in a browser. During that time nothing can move. Now a heart is on the screen before it starts, so nobody thinks the game has crashed. The same heart is the start picture of the engine (Project Settings > Boot Splash), because Godot loads all autoloads, and everything they `preload`, **before** the first scene can draw anything.
- **Texture formats:** "VRAM Compressed" pictures need another format on phones than on computers. The museum pictures now use a format that works everywhere.

## 7. The online leaderboard

It replaces the old list of your own numbers (they are still saved, only not shown). How it works, and **where to put your write key**, is in [ARCHITECTURE.md](ARCHITECTURE.md#the-online-leaderboard). What I learned:

- **The internet is slow and sometimes not there.** So nothing in the game waits for it. The victory screen goes on, and the answer comes when it comes.
- **"No answer" does not mean "not done".** Your API adds a new line for every POST without an id. If the first answer gets lost and the game simply tries again, the player is there twice. So the game writes down *before* sending that it is going to, and looks for the lost line first.
- **Numbers from JSON are always `float`.** This is the `.0` you have seen, once more: `10100.0`. Convert them with `int()` before showing them.
- **Never trust text from the internet.** A name can be 30 letters long, contain line breaks, or characters that turn the text around. An answer can be the login page of a hotel. Everything is checked in one place (`LeaderboardEntry.parse`).
- **50 rows at once stopped the picture for 100 ms.** Creating nodes is expensive. Now 9 rows are used again and again, and opening the list takes 16 ms at most.
- **Every player starts with 10,000 EXP** (LV 16), so nobody on the board has less than 10,100. It is the number that the game itself uses for the level.
- **A test must never write to the real thing.** The tests have their own small server.

## 8. What the second look found

After the rewrite, independent reviewers searched the new code for mistakes. These were mine, not yours, and they are fixed. For most of them there is now a test that failed before and passes now.

- Spears flew **through** the green heart while it was blinking (22 in one attack).
- Dying in the very last moment of an attack opened the battle menu on top of "GAME OVER".
- A direction and Z pressed almost together left the heart on the wrong place.
- Long item names pushed the second column out of the box in Malay and Japanese.
- Bullets of the yellow heart flew on over the game over screen.
- A full disk could have destroyed the save file. A new file is now read back before it replaces the old one.
- Holding Esc and switching to another window closed the game.
- Leaving a screen while it was still opening made it flash.
- With the green heart, *lifting* the thumb from a slanted place turned the shield away.
- A server that accepts the connection and then says nothing would have frozen the whole game.
- A test that was closed too early left its data in your real save file. Now tests have their own.
- On Windows the old save file is removed a moment before the new one gets its name. If the computer stops right there, the game now finds the new one anyway.
- The ends of the bones were upside down. The names of the two pictures are swapped, and I trusted the names.
- The heart disappeared between the encounter and the battle. It was hidden until the villain had finished talking. Now it glides onto FIGHT, as in Undertale, and stays there. `change_scene_to_packed()` also leaves **one black frame** between two scenes, so `Scenes.cut()` exchanges them within one frame.
- Smaller: play time lost when closing a browser tab, volume changed with the mouse wheel not saved, a missing Chinese character, Ctrl chosen as a key by accident, Esc could not be chosen again.

**Why so many after a careful rewrite?** Each of them needs two things at the same time: a hit *and* another spear, a key *and* an animation. You do not find them by playing normally. Ask for each `await` and each tween: "what if something else happens before this ends?"

## 9. Files

Nothing of your pictures, music and sounds was deleted. What the game does not use is in `Unused/`. Pictures used from `Gimp/` are now in `Sprites/`. The replaced scripts and scenes are in your git history.

**Before you publish or sell it:** three fonts are FontStruct fonts for non-commercial use, and Papyrus is CC BY-SA, which requires naming the author. The music and characters of Undertale belong to Toby Fox.

## 10. Not checked

- **How it sounds.** I could only see that sounds start and stop, not hear them.
- **Linux and macOS.** Both files are built and complete, but were never started.
- **A really hidden browser tab.** I imitated it by stopping the frames and sending the event. Please switch tabs once during the intro.
- **A real phone.** The Android app was played on an emulator (Android phone, 1080 x 2400): intro, name, corridor, battle with two fingers, game over, rotation, back button, leaving the app, saving. The web version was played as a phone with simulated fingers. How it feels in the hand, and how fast it is, only a real phone can tell.
- **iPhone.** Not tried at all.
- **Sending a score to your real leaderboard.** I only read it (it is empty) and did not write to it, because everybody would see my test. Sending was tested on a computer, in a browser and on the Android emulator, against a copy of your API that follows your documentation.
- Slow computers, other browsers.
