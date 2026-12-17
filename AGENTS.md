# Silt & Sun development rules

Read this file every session. Preserve the existing browser prototype and recover Prototype 06 plus Prototype 07 upgrade before changing gameplay. GitHub is authoritative once imported. Never overwrite a newer source with an older prototype.

## Cost and verification
GitHub Free only. No paid services, Actions runs, Codespaces, hosted tests or automatic workflows. Any future workflow must be manual-only. Ordinary commits include [skip ci]. Static verification and regression fixtures are required; browser execution and playtesting are deferred until explicitly authorized.

## Product direction
Original browser-only isometric archaeological puzzle adventure; no combat, enemies or countdown. Proposed full-game targets: five sites, about forty chambers, sixty puzzles, fifty artifacts and eight to twelve hours (unvalidated targets). Build a polished vertical slice before scaling content. Keep rendering independent of puzzle state; use reusable data-driven puzzle definitions, persistence and room transitions. Evaluate detailed sprite stacking against procedural rendering; record limitations and avoid unmeasured performance claims.

## Recovery checkpoint
Library contains Silt-and-Sun-Prototype-06.zip and Silt-and-Sun-Prototype-07-upgrade.zip. Their contents and compatibility have not yet been inspected; recover both, inspect manifests and apply the upgrade only as documented. Preserve original assets and tests. The earlier Prototype 01 handoff is historical, not the current source baseline. No gameplay changes until source provenance is established.
