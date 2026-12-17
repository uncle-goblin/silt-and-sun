# Silt & Sun · Expedition 09

Open index.html offline. Walk with WASD, rotate with Q/E, inspect with Space and use Enter on a doorway. Explore Amber Court and Jade Gallery to unlock the Sunstone Vault. The north-up map routes to reachable tiles. Optional keepsakes reward changes in viewpoint.

Slot 1 uses the original P05 key in the same browser storage area. Local file storage can vary by path or browser. Export a code before moving builds. Slots 2 and 3 are separate. Opt into autosave each session to record progress after state changes, including reset. Rotation alone does not trigger it. Choose Autosave and Load to resume. Loading a slot turns autosave off. Importing a code with autosave enabled updates autosave.

## Development

Run `python -B tools/assemble.py` with Python 3.10+ in UTF-8 mode. This rebuilds index-p06.html from src and assets, applies upgrade/apply_p07.py in memory to generate index-p07.html, then adds save controls to index.html. Edit the modules and assembler, leaving historical builds reproducible. See HANDOFF.md for status.

Movement interpolates between legal tiles in both draw modes. One extra direction can be buffered. Stop or Escape finishes the current step and cancels the route. Reduced motion follows the system setting. Economy skips idle animation. Saves record the committed tile.

## Project handoff

Development is paused pending explicit approval. Use [HANDOFF.md](HANDOFF.md) for the verified GitHub baseline, current build, and first approved checkpoint; [AGENTS.md](AGENTS.md) sets scope and cost rules; [GAME_DESIGN.md](GAME_DESIGN.md), [ROADMAP.md](ROADMAP.md), and [TESTING.md](TESTING.md) record the intended game, milestones and outstanding checks.

From a fresh authenticated checkout, select `codex/handoff` to read the transfer documents. No engine, npm install, package manager, or hosted service is required to build or open the current game. Once authorized to work, assemble from the repository root:

- Windows: `py -3 -X utf8 -B tools/assemble.py`
- macOS/Linux: `python3 -X utf8 -B tools/assemble.py`

Use Python 3.10 or newer. The current assembler inserts Expedition 09 motion after the Expedition 08 changes. Open `index.html` offline only when browser execution is authorized. See [TESTING.md](TESTING.md) for the optional local test tools.
