# Silt & Sun · Expedition 14

Open index.html offline. Walk with WASD, rotate with Q/E, inspect with Space and use Enter on a doorway. Explore Amber Court and Jade Gallery to unlock the Sunstone Vault. The north-up map routes to reachable tiles. Optional keepsakes reward changes in viewpoint.

Slot 1 uses the original P05 key in the same browser storage area. Local file storage can vary by path or browser. Export a code before moving builds. Slots 2 and 3 are separate. Opt into autosave each session to record progress after state changes, including reset. Rotation alone does not trigger it. Choose Autosave and Load to resume. Loading a slot turns autosave off. Importing a code with autosave enabled updates autosave.

## Development

Run `python -B tools/assemble.py` with Python 3.10+ in UTF-8 mode. This rebuilds index-p06.html from src and assets, applies upgrade/apply_p07.py in memory to generate index-p07.html, then adds save controls, movement and the pillar puzzle to index.html. Edit the modules and assembler, leaving historical builds reproducible. See HANDOFF.md for status.

Movement interpolates between legal tiles in both draw modes. One extra direction can be buffered. Stop or Escape finishes the current step and cancels the route. Reduced motion follows the system setting. Economy skips idle animation. Saves record the committed tile.


Optional challenge — select the Amber Court pillar. Follow the journal clues using the rotation slider or Q/E and inspect each alignment. Lit arcs show progress. The brooch survives saves and has no effect on the vault seal.

Expedition 11: finish the scarab puzzle to reveal a shortcut between Amber Court and Jade Gallery. The vault still requires both rubbings and the linked seal.


Expedition 14: the journal tracks the current objective, visited chambers and collected treasures. Recovering the Sunstone completes the expedition; optional treasure remains available afterward.

Godot greybox planning: see [port parity contract and reference commands](docs/GODOT_PORT.md).

The separate [Godot navigation foundation](godot_port/README.md) is source-only. The browser version remains the playable entry point.
