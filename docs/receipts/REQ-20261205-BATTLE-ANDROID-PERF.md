# Battle inspection and Android frame pacing

The producer reported gold card faces on the battle inspection panel and slow Android combat. Baseline is `a88d64a`, Android `26120503`. The ready `REQ-20261205-BATTLE-ANDROID-PERF` context, current active scope, existing card art rules and battle performance checks were reviewed. Codex-primary owns this change. Art owns battle card face and selection drawing. Performance owns measured combat update/draw hotspots outside those functions. No other active write overlaps these scopes. Preserve user changes, card data, combat results, character animation, camera behaviour and the installed account.

Reproduce selection from battle, verify all four rarity faces, compare the same combat workload and device conditions before and after, and check the newly exported APK. The separately requested 40-animal comparison is an offline tool outside runtime. It uses only the existing formal rig data and illustrations. Its write scope is `tools/animal_rigs` and `output/animal_motion_compare`; its request-specific context is `REQ-20261205-ANIMAL-MOTION-WEB`. Verify shared playback and late-row rendering in a browser opened from disk.

## Battle presentation and animation

The selected battle card used the generic gold fill even when the unit or building card belonged to a different rarity. The battle panel now uses the card's rarity fill and a raised outline for selection. Four-rarity viewport input and sampled-face checks moved from nine failures in 74 checks to zero. The pictures in `output/qa/battle-android-r4/` come from the Godot battle renderer.

The game uses 40 supplied Rigby2D characters with four authored actions each. Battle units select idle, move or attack from their combat state. New-character reveals can use the separate reveal clip. Characters without an authored rig keep their previous motion. The roster check found 40 rigged characters and 20 fallbacks. The rabbit movement/attack captures and the bear fallback capture used the same normal unit drawing entry point. The exported Android game contains all 40 approved rig files byte-for-byte.

## Rendering changes

The board submits one persistent hex mesh with a per-cell colour lookup texture. Camera motion translates this mesh, while territory changes update its colours. The free-for-all HUD shares one owner-count pass between the rank badge and leaderboard. The unit renderer reuses card lookups, texture bounds and on-screen positions. It evaluates the procedural pose only when needed. Movement and attack still sample the same authored frames at the same action times.

An isolated 331-cell rendering probe on the desktop measured command generation with units and buildings suppressed. Its median fell from 10.275 to 4.226 ms, and its 95th percentile fell from 13.380 to 6.386 ms. The same mesh stayed live after a territory capture and a camera drag. These measurements cover this part of the frame only.

The camera regression passed on the five classic, two-side, team, free-for-all and tall free-for-all views. The background followed native drag input, the wallet held its screen position, all four camera limits retained full coverage, and returning to the original position restored the original image.

## Client packages

The Android export is `build/android/JungleLaw-battle-performance-r4.apk`, versionCode 26120504, versionName 1.0.20261205.4. The APK's v2/v3 signing certificate matches the previous version. Android installed the update over r3 and opened the same account through the ordinary launcher. The Windows executable is `build/windows/JungleLaw-battle-performance-r4.exe`, PE version 1.0.1205.4. It passed an isolated 180-frame headless startup.

MuMu Android 12 ran the shipping client at 1080 × 1920. SurfaceFlinger samples of the live six-player opening started at the displayed 05:52. R3 averaged 7.36 FPS and r4 averaged 25.56 and 30.07 FPS in two runs. The 95th-percentile presentation interval was 166.7 ms in r3 and 66.7 and 50.0 ms in r4. These randomly seeded matches are observations on one emulator. The initial r4 attempt displayed the lobby and was excluded. Additional measurements and artifact hashes are in [battle-android-r4-qa.json](battle-android-r4-qa.json).

Two independent launcher-based Android QA packages exercised the same 72-unit formation, six teams, 331 cells and seed. All 54 original and all 55 updated compiled game scripts, as well as all 40 rig assets, matched their corresponding player APK byte-for-byte. The QA script was identical across versions. The median Godot frame interval fell from 343.6 to 129.5 ms, and the 95th percentile from 422.6 to 195.9 ms. This remains a visibly slow dense case. The Android results directly recorded successful move and attack draws for rabbit and chicken and the ordinary unrigged draw for bear. A separate 107-check GPU regression covered deck slots, the battle panel and the lobby selection colour.

The shipping APK also ran through the ordinary six-player entry to the producer's 04:53 countdown. Over the next 15 seconds it averaged 16.57 FPS, with a 95th-percentile interval of 83.3 ms. This later-phase observation has no matching r3 sample. The formal account files retained their original hashes after the test.

## Offline comparison

`output/animal_motion_compare/index.html` is a self-contained local page generated by `tools/animal_rigs/build_compare.py` from the runtime poses and the original portraits. All 40 slots share the action, clock and controls. Desktop and mobile viewport tests in Edge passed 1,109 checks, including all 160 changing images, gesture scrolling, replay, pause and wrapping. The page made zero external requests. The APK excludes the page and QA fixture.
