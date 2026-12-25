# Gemcow: rules for Claude

Read this before changing anything. Where things stand is in the LIFE AND WORK project, in `claude/gemcow-status.md`. The plan for states, contexts, menus and keys is in `claude/gemcow-state.md`.

## Decisions are Evelyna's
- Explain the plan in plain words and wait for her yes. A yes covers what was described, not extras.
- Say what a feature costs as part of the plan: what runs on each key press, click or frame.
- Say so when taking a shortcut, and what the better way is, so she can pick. Don't leave it for her to find.
- End every plan with three lines: what it costs, any shortcuts, and anything you're unsure about.
- Tell her which files are being edited and which are new, even when one wasn't in the plan.
- If something already built turns out slow, risky or not what was described, tell her right away.
- A key does one specific, named action. Don't add actions she hasn't named. The rules by kind of window, below, are the only exception.
- **One key press does one thing:** whatever's on top of the stack. Read the stack once, when the key goes down.

## Rules by kind of window
State says what kind of window is open, so a new one works without being added to a list.
- **Get Up closes any menu on top,** the same way Escape does. The Get Up list in `config.lua` is for the ones to leave alone.
- **In a list of items nobody has looked at,** Shift + Space presses the button for what's selected. With more than one button it presses none, and writes their names in the log.
- **In any other new window,** Space does nothing.
- When she says what a key should do in a window, that goes by the window's name and comes first.

## Keeping it organized
- **Where things go:** `QualityOfLife` is for things that should already be in the game, `Features` is for new things, and `Framework` is for code that more than one file uses.
- **One job per file.** If describing a file needs "and", split it.
- **About 300 lines at most.** Past that, stop and suggest how to split it before adding more. Older files that are over get split when they're next worked on.
- **Look before writing.** Check `Framework` for something that already does it. If a second file needs the same code, move it to `Framework` instead of copying it.
- **Everything lives in one place:** the list of stations, how to find the player, whether a menu is open. Other files ask for it.
- **Ask `Framework/State` where you are and what's open.** Don't search for it. Only `State.lua` is for other files; the rest of that folder is its parts.
- **Features don't reach into each other.** They only share through `Framework`, so any one can be turned off or removed without breaking the rest.
- **One owner for each game hook.** One file follows the game's function and tells the others.
- **No leftovers.** When something's replaced, the old version goes in the same commit.
- **Cleaning up is its own commit,** apart from new features, and changes nothing the player would notice.
- **After each feature, review it** for copied code, slow code and anything in the wrong place. Give her the list before starting the next one.

## Speed
- It has to feel snappy. Time anything that runs often, before and after, and tell her the numbers.
- Don't search every loaded object (`FindAllOf`, `FindFirstOf`) on each press, click or frame. Find it once, keep it, and check `IsValid()` before using it.
- Don't make the same thing twice. Remember what doesn't change, and show or hide pieces instead of making them again.
- Check the cheap things first, such as which station or menu is open, and stop early.
- Nothing runs every frame unless it has to, and then only while it's needed.

## Safety
- Don't hook engine functions (`/Script/...`) in a mod that also listens for keys. It can crash the game. Use `Framework/State` to notice a new seat or save. The only exception is `Hold.lua`, which hooks one while you hold the key. Any other needs her yes, and only stays on while it's needed.
- Don't use `LoopAsync` or `ExecuteWithDelay`. Wait with `ExecuteInGameThreadAfterFrames`.
- Nothing may leave the player stuck or harm a save.
- Anything that loses an item or spends money needs Shift, or a hold.

## Testing and committing
- Build the smallest step she can test.
- Checks outside the game aren't a game test. Say which one it was.
- Read `UE4SS.log` before the game restarts, since it's wiped at launch.
- Commit only what she's tested in game. She pushes.
- Test code, such as stopwatches, never goes in the repo, except in `tools/GemcowDebug`.

## Code
- Every mod and every feature has its own on/off flag in `config.lua`. `Framework` doesn't need one.
- Words the player sees go in `Localization/en.json`.
- Comments are short and plain, and say why. Lines are 120 characters at most.
- She writes the readmes.
