# Forever Lockboxes

A World of Warcraft: Forever addon. Footlockers, strongboxes and lockboxes in the world sparkle gold when
you come near.

It uses the same method as OneForAll's "Sparkle on herbs & ore", and the two can run together.

## Limits

These come from the game, and OneForAll's sparkle has them too:

- It only works close up, about 15 yards.
- One object at a time: the one the game's Interact key would use. A closer NPC or herb can win.
- No new sparkle starts during combat, and there is none while a controller is connected.

Boxes are recognised by object ID, by the lockpicking cursor, or by an English name containing "footlocker",
"strongbox" or "lockbox". That last rule means some quest boxes sparkle too. Ordinary chests don't.

## Commands

- `/flb on`, `/flb off` (off puts your game settings back)
- `/flb test` shows the sparkle in the middle of the screen for 5 seconds
- `/flb check` prints what the game says about the object next to you. If a box doesn't sparkle, add the
  number it prints to `Data.lua`.

## Install

Copy this folder to `World of Warcraft\_forever_\Interface\AddOns\ForeverLockboxes`. The folder must have
exactly that name. Restart the game if it was running.

## Tests

`pip install lupa`, then `python tests/test_addon.py`.

## Licence

GPL-3.0-or-later. Adapted from OneForAll and Lueur; see `THIRD_PARTY_LICENSES.txt`.
