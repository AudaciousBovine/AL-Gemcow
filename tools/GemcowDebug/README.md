# GemcowDebug

A private testing tool for the Gemcow mods. Not for release.

It only writes to `UE4SS.log` and changes nothing in the game. The log is wiped each time the game starts, so read it before restarting.

- **Pause/Break** writes a numbered mark: the time, where you are, what's open, and what's in your hand. Search the log for `MARK`.
- **Hatch Logger** watches for the delivery hatch only letting you select the top commission. Search the log for `STUCK`.

Each part can be turned off in `config.lua`.
