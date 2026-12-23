# People

Everyone in the city goes through `people/person.gd`. Nothing else in the game
knows how a body is made, so the bodies can be replaced (see the end).

## Using a person

```gdscript
const Person := preload("res://people/person.gd")
var p := Person.create("guard", 7)     # Node3D, feet at the origin, faces -Z
p.move(velocity, crouched)             # every frame, world space, m/s
p.act("thrust")                        # once; returns seconds; signal act_done(name)
p.pose("talk")                         # held until another pose
p.look_at_point(point)                 # Vector3 or null
p.fall(push)                           # dies; push points the way the blow goes
p.limp(true)                           # hangs over a shoulder; false lays it down
p.detail(0)                            # 0 near, 1, 2 far
p.head()                               # Vector3, middle of the head
```

Beyond `docs/ARCHITECTURE.md`:

- `p.wear("monk")` changes clothes and hat; the person stays the same.
- `p.hold("spear")` puts something in the hands, `""` empties them: spear,
  crossbow, sword (with scabbard), lantern (carries its own light), basket, pole,
  broom, fan, rifle.
- `p.grip("R")` is a node that follows a hand.
- `p.head()` and `p.grip()` are valid from `create()` on.

Roles, poses and acts are the constants `ROLES`, `POSES` and `ACTS` at the top
of `person.gd`. An unknown role becomes a townsman; unknown poses and acts are
ignored.

| Role | Wears |
| --- | --- |
| player | hooded jacket, plate carrier, combat trousers, boots, gloves, red scarf; `wear()` townsman, monk, servant or guard as a disguise |
| guard | studded brigandine over a robe, helmet with neck flaps |
| guard_captain | dark lamellar, shoulder plates, cloak |
| imperial | gilt lamellar, shoulder plates |
| monk | robe, patched kasaya, beads |
| merchant, trader, townsman, elder | long robe, knee robe or quilted vest over a robe; caps, felt, fur, scarves, topknots |
| servant, farmer | short jacket, bound shins; straw hat, scarf |
| townswoman (and some elders) | jacket and pleated skirt, dressed hair or scarf |
| noble_0 | official: round collar, rank badge, winged hat |
| noble_1 | abbess |
| noble_2 | rich merchant in a fur-edged coat |
| noble_3 | general |
| noble_4 | censor, a woman in official's dress |
| noble_5 | emperor: dragon roundels, crown |

The seed sets head, height, build, age, beard, dress, dyes, hat, wear and dirt.
The same role and seed give the same person every time.

### Placing two people

- `act("grab")` with `act("grabbed")`: the victim stands 0.42 m in front of the
  attacker, both facing the same way. The victim drops what they hold.
- Carrying: carrier `pose("carry_body")`, body `limp(true)` and
  `body.global_transform = carrier.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.18, 1.15, 0.12))`.
- `sit`: the origin is on the floor under the pelvis, not in front of the seat.

### First-person arms

`people/arms.gd` draws gloved forearms on any long gun: add it beside the
weapon and call `arms.follow(gun, doing, phase)` every frame, `doing` being
`""`, `"bolt"` or `"reload"`. Hands go to child nodes called `grip` and
`support`; `Bolt` and `Magazine` lead the hand that works them. Muzzle to -Z.

### Light

Skin and cloth can take the world's light field, as props do. The world has to
ask once: `load("res://people/stock.gd").bind(field.bind)`. It is then told of
every material people wear, now and later. **Not yet called from
`world/world.gd`** (which belongs to someone else).

## How it works

- `stock.gd` holds what is shared: meshes, materials, dyes, clips, and who
  wears what (`body()` and `look()`).
- `person.gd` picks a clip, matches its speed to the ground, and adds head, eyes,
  lids and jaw on top. The engine's AnimationPlayer does the rest.
- **Levels.** 0: dress, gear, head and hands apart, at most 35 000 triangles.
  1 and 2: one joined mesh each. The level 1 mesh also throws the shadow at
  level 0. Level 2 is only good when tiny, so `detail(2)` gives level 1 while the
  camera's field of view is under 30 degrees (the scope).
- **Pace.** Level 0 is posed every frame, 1 every second, 2 every fifth, and
  someone off screen every twelfth.
- **Skeleton.** Rocketbox's, with every bone unturned in the neutral stand. 60
  bones of body, face and fingers, and 14 for cloth (skirt, hem, sleeves, cuffs,
  cloak), whose swing is baked into the clips. Rocketbox hangs the collar bones
  on the neck and the thighs on the spine; `settle.py` moves them to the
  upper spine and the pelvis. Undo that and the feet slide.
- **Feet.** `Book.feet()` in `motion.py` pins the standing foot of every gait to
  the ground at the clip's own speed.
- **Hands.** +Y runs toward the thumb, +Z along the fingers. Props stand with the
  grip at the origin, long axis +Y, working side +Z.
- **Dress mesh.** UV is metres on the flat pattern. UV2 is
  (slot + 16 × stuff, badge). Colour is (openness to the sky, distance to the
  edge / 8 cm, sway, 1). Slots 0 to 9: main, under, trim, sash, legs, shoe, metal,
  extra, hat, band. A dye per slot makes the variety, not more meshes.

## Making it again

Needs Python with numpy, scipy and Pillow, a C compiler and Godot. WORK is any
empty folder; about 250 MB.

```bash
python3 people/make/fetch.py WORK avatars     # also: clips, cmu
tools/godot.sh --headless --script res://people/make/extract.gd -- WORK/fbx WORK/raw
python3 people/make/heads.py WORK art/people
python3 people/make/weave.py WORK art/people
python3 people/make/wardrobe.py WORK          # names of garments to do only those
python3 people/make/gear.py WORK
python3 people/make/player.py WORK art/people
python3 people/make/motion.py WORK
python3 people/make/settle.py WORK art/people
tools/godot.sh --headless --script res://people/make/pack.gd -- WORK/pack WORK/out
python3 people/make/imports.py art/people     # after new pictures
```

Clothes are cut flat, sewn and hung on the body by a small cloth solver
(`cloth.c`, driven by `cloth.py`), then bound to the skeleton. `weave.py` wants
the museum pictures of `docs/SOURCES_people.md` as WORK/met/lion.jpg, b.jpg (the
beast), peacock.jpg and dragon.jpg; `fetch.py` does not get them. Each step has
been run, but never all of them in one go from an empty folder.

## Checks

```bash
tools/godot.sh --headless --script res://tests/people.gd
tools/godot.sh --script res://tests/people_views.gd -- OUT_DIR line:guard,monk:sun face:elder.1:night
tools/godot.sh --script res://tests/people_cost.gd [-- 4x] [OUT.png]
```

The first tries every role, pose, act, level and prop, checks that nobody is
inside whoever takes them from behind, and measures how far a planted foot slides: 1 to 6 % of ground speed, 14 % for the guard's walk. The
second draws pictures; the shots are listed at its head.

## Cost

M2, 70 people alive, 25 on screen, 1920×1200, other work running on the Mac:

| | 2x (High, the game's default) | 4x (Ultra) |
| --- | --- | --- |
| Scripts and motion | 0.9 to 1.4 ms | 1.2 to 1.5 ms |
| Added to the whole frame's drawing | 4.5 to 4.8 ms | 5.5 to 5.7 ms |

Three runs at 2x, two at 4x. The engine has no GPU clock on Metal, so the drawing
figure is the time of a frame with the people less one without. The goal was
3 ms for the CPU and 5 ms for the GPU: met at 2x, missed by about 0.6 ms at 4x.
They draw in 210 calls and 1.06 million triangles, shadows included. Making 70
people takes 0.4 to 2.8 s, so make them while loading. `art/people` is 25 MB.

## Not good yet

- Level 2 looks torn from near, and has about 2 000 triangles, not 1 200.
- Women's dressed hair is a solid black shape; short beards look drawn on from 1 m.
- Several heads look more European than they should.
- The emperor's boots come through the hem in some stands; the edge of the
  inner collar shows small torn notches from 1 m.
- In the reload, `game/player/held.gd` rolls the gun so that its magazine side is
  hidden and the hands leave the picture. Rolling the other way would show them.
- Falls are recordings. Bodies do not bend to steps or walls.

## Replacing the bodies

Keep the methods above and the constants `ROLES`, `POSES`, `ACTS`. Outside
`people/` the game may use only those, `arms.gd`, and `Stock.bind`. The tests in
`tests/people.gd` also look at insides; the parts that do are plain to see and
would change with the bodies.
