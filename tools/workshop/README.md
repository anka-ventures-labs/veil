# Workshop

What the game was built with, beside the game. None of it is needed to play.

| File | For |
| --- | --- |
| `lint.sh` | Parse errors in all scripts |
| `suites.sh` | Many suites of tests at once, in the greybox or the real city |
| `draw.sh` | Pictures on a machine without a graphics card |
| `bones.gd`, `bones.py` | A motion as bones from the side |
| `sheet.py` | One sheet of many pictures |

## Building in several folders at once

Acts, horses, riding and places were built side by side. What made it work:

- A `git worktree` and a local branch for each part, and a list of whose files are whose. `game/main.gd` and `game/state.gd` take hooks of a
  few lines only.
- One page that all of them read first: what the owner has asked for again and again, the rules, the tools, and what two parts agree on
  before either is built. The horse part committed a plain stand-in within minutes, so that riding could begin.
- Nobody but the one who merges pushes. After each merge all suites run, in both worlds: every merge so far broke something that no part
  had broken by itself.
- One machine draws one picture at a time. Four parts waiting for it was the slowest thing of all.
- When a label or a key changes, look for it in the tests of the other folders too.
