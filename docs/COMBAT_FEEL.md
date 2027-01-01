# Making fights in Ghost in the Twelfth Year of Zhao read like a kung fu scene

**Give each hit a job.** Let a jab establish distance, a counter turn the exchange, and a finishing blow end it. In a crowd, the next attacker must still be visible when the player regains control. Aim a throw across the crowd to open an escape route, or into a second attacker to interrupt a wind-up.

## What the player sees in this build

| Moment | Camera and effects | What to watch |
| --- | --- | --- |
| Jab or ordinary redirect | A small bump. No ripple on a standard jab, arm trap or turning punch. | Can you follow the player’s hands into the next move? |
| Heavy strike or strong counter | A directional kick, one smaller rebound, a brief zoom and an expanding band of distortion at contact. | A hook should roll across the frame. A rising blow should lift it. The HUD stays still. |
| A defence opens during recoil | As the focus on the incoming strike rises, it reduces the previous hit’s rotation, zoom pulse and ripple. | Can you identify the incoming hand and read the button in time? |
| Finisher or last nearby knockout | A longer lens movement and a stronger wave. The practice restart message waits 0.75 seconds. | Can you see the other fighter fall before reading the prompt? |

[The combat controller](../game/player/fight.gd) confirms contact and supplies the world position and impulse. [The camera](../game/player/view.gd) projects that impulse into the view. The main turn peaks at 34 ms, reverses at 24% strength around 118 ms and settles by 216 ms. A finishing turn runs 22% longer. The zoom pulse peaks at 50 ms on an ordinary impact. The camera limits the combined approach and impact zoom to 20% of the base field of view and eases it away near walls.

[The shader](../ui/fight_light.gdshader) displaces a narrow ring of the scene before the HUD is drawn. It expands for 158 ms, or 205 ms at the finish. These are Ghost’s tuning values. The effects use real time so they can release during hit stop.

## What changed in the four-on-one replay

We ran the same scripted street fight against the build at `90b5125` and the new camera. Both runs used a 49° field of view, 60% shake and a 30 fps capture. The attack, threat and defence logs matched, including three counters, one dodge and the knockout on the same simulation tick. The first draft put a ripple on nine of ten contacts. The final version applies it to six. That count describes this exchange only.

| Approximate time at normal speed | What to look for |
| --- | --- |
| 1.7 s and 3.2 s | The two knee counters tip the view in opposite directions. The first rolls about 1° and rebounds about 0.2°. |
| 3.7–4.7 s | The turn, arm trap and return punch stay clear of distortion. Watch for the next red warning during the exchange. |
| 6.8 s | A new counter prompt reduces the previous blow’s ripple to 35% strength. The prompt stays still. |
| 8.1 s | The last cross gets the full ripple. The restart prompt waits for the fall. |

In [the attack scheduler](../game/people/melee.gd), bare-handed fighters share one melee turn. On Traveller and Marksman, armed melee attackers also take turns. On Ghost, two weapons can wind up from different angles with predicted contacts at least 310 ms apart, or 620 ms apart if either requires a dodge. Check that the camera shows the next threat before spending more time on a close-up. The four-person street fight alone cannot test that case.

## What the references tell us

| Source | Useful technique | Decision for Ghost |
| --- | --- | --- |
| Mix and Jam’s [attack selection][turns] and [enemy attack check][enemy] | The manager picks a ready attacker, waits for preparation to end and orders a retreat. The enemy checks what the player is doing before striking. | Keep the shared turn in [melee.gd](../game/people/melee.gd). Let the next attacker move into view while the first recovers. Preserve the need to interrupt a combo to defend. |
| Mix and Jam’s [combat script][mix] and [Unity Cinemachine impulses][unity] | The sample scales impulse gain with approach distance and gives the last hit its own half-speed camera. Cinemachine separates direction, strength and the shape of a pulse. | Derive the kick from the limb and strike. A short elbow can carry more weight than a long reaching jab. Keep the viewing axis steady during a switch. |
| Sloclap on [group fights and balance][sifu], [camera visibility][sifufix] and [replay controls][replay] | Stance breaks create opportunities. A throw can take a second opponent out of the exchange. Dynamic targeting and camera clearance help the player see that opportunity. | Test throws against two opponents and a wall. Use a wider view whenever a second attacker is close. Reserve the most dramatic framing for a clear finish. |
| [Squirrel Eiserloh’s GDC session][gdc], [Godot screen shake recipe][trauma] and [Phantom Camera’s 3D emitter][phantom] | Camera smoothing, decaying shake and nonlinear intensity give small and large events different visual weight. | Square the strength of the zoom pulse. Keep one predictable recoil curve for melee. Existing weapon and explosion shake stays separate. |
| [Riot’s visual clarity guidelines][clarity] and [Hitfeel’s comparison lab][lab] | Give the most consequential event the strongest visual emphasis. Compare identical actions and isolate one variable at a time. | Keep routine contact quiet. During tuning, a ripple on almost every contact made it harder to tell the strongest hits apart. |
| [Godot Hitstop][stop] | The implementation can freeze selected actors, extend overlapping freezes and restore their previous state. | Keep Ghost’s shared time control for now. Freezing only the pair could let a third attacker finish a wind-up while the player is unable to move. |

## Aiming the throw and staging the next attack

**Keep the arm.** During a combination the first **F** catches a wrist. The second **F** samples movement once in camera space. An empty direction still sends the other fighter over the hip at the old angle. A steered punch can switch targets. The learned uppercut replacement retains its automatic throw direction. The campaign hold from rest has its own controls.

**Load and release.** [Both characters](../people/fight.gd) use the same phase for the lift. The trapped wrist leads the guiding hand, the rear heel rises and the opponent folds over the hip. [The support leg](../people/footwork.gd) pivots around the ball of the foot during turns. A counter or an interruption releases both rigs. The follow-through has a low hand plant that can give way to a collision reaction.

**Check each step.** A standing opponent sent by a throw, driving technique or riposte uses [short knockback movement](../game/people/knockback.gd). The next body can move into or out of the lane. A nonparticipant stops travel without being attacked. Solid tables, benches and handcarts catch the legs. Tall surfaces stop the back. A cumulative descent of 30 cm produces a stumble. The scenery remains intact. If the first blow already knocks someone out, the normal fall animation and physics take over.

**Leave a lane.** A recovering attacker steps out diagonally while the next takes a shorter approach. A nearby fighter still on cooldown can shield their face and retreat slightly. The reaction cannot interrupt an attack, a runner headed to an alarm or someone in the intended path. Physical contact can interrupt an attacker.

**Keep threats visible.** The camera leads a throw, then gives the incoming attack priority. It can widen before the button appears. With two live weapons, the prompt chooses the main threat and the frame still includes room for the other. A blocked view can shift to a clear shoulder using the existing boom collision checks. Turning off Fight camera disables these adjustments.

## Further animation tests

[Motion warping][warp] aligns a move with a target over a bounded window. [Inertial blending][blend] carries outgoing movement into the next pose. Ghost already does parts of both in `_approach()` and [`_carry_pose()`](../people/person.gd). Test the wrist and foot against variations in height, travel and direction. [Godot Motion Matching][matching] becomes worth testing once there are enough distinct approach and recovery clips to search. For tight doorways, [Godot’s spring arm guide][arm] explains how to check the camera’s near plane as well as the centre ray.

## Repeat the comparison

Run `sh tools/play.sh --spar --brawl` for four opponents or `sh tools/play.sh --spar --pressure` for sixteen guards. Keep the same difficulty, field of view and camera shake. First toggle **Impact shockwave** alone. Then try **Camera shake** at zero and at 60%. Compare the same counter, switch and finishing blow. Finally, play with normal movement and count missed prompts, accidental target changes and moments when you lose sight of a fighter.

Run `bash tools/workshop/suites.sh flow brawls+ revision` from an imported checkout for automated coverage. The tests check direction, recovery, motion settings, combat timing and group turns. A scripted replay can show a visual change. Camera comfort and ease of play still need live input.

[turns]: https://github.com/mixandjam/Batman-Arkham-Combat/blob/644e96ddc54dbccaff1d4edb1ec9ddbaab5f4295/Assets/Scripts/EnemyManager.cs#L37-L66
[enemy]: https://github.com/mixandjam/Batman-Arkham-Combat/blob/644e96ddc54dbccaff1d4edb1ec9ddbaab5f4295/Assets/Scripts/EnemyScript.cs#L248-L270
[mix]: https://github.com/mixandjam/Batman-Arkham-Combat/blob/644e96ddc54dbccaff1d4edb1ec9ddbaab5f4295/Assets/Scripts/CombatScript.cs#L102-L162
[unity]: https://docs.unity3d.com/Packages/com.unity.cinemachine@3.1/manual/CinemachineImpulseSource.html
[sifu]: https://blog.playstation.com/2021/11/18/how-sifus-kung-fu-combat-works/
[sifufix]: https://www.sifugame.com/news/update-1-07-out-now
[replay]: https://www.sifugame.com/news/patch-1-15-fall-content-update
[gdc]: https://www.gdcvault.com/play/1023557/Math-for-Game-Programmers-Juicing
[trauma]: https://kidscancode.org/godot_recipes/4.x/2d/screen_shake/index.html
[phantom]: https://github.com/ramokz/phantom-camera/blob/83f3b1a780460bb484e0732dfede9a1f9f6f1e9f/addons/phantom_camera/scripts/phantom_camera/phantom_camera_noise_emitter_3d.gd#L122-L156
[clarity]: https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/
[lab]: https://github.com/villager-dusk/hitfeel/blob/56c37acbe7daa9169371a58345850928b31ffa8f/README.md#compare-two-builds
[stop]: https://github.com/Cobo-Makes-Games/godot-hitstop/blob/1c67ab730681cfb447fb918950d881f20b4369d2/addons/hitstop/hitstop.gd#L4-L78
[warp]: https://dev.epicgames.com/documentation/en-us/unreal-engine/motion-warping-in-unreal-engine
[blend]: https://dev.epicgames.com/documentation/en-us/unreal-engine/animation-blueprint-blend-nodes-in-unreal-engine
[matching]: https://github.com/GuilhermeGSousa/godot-motion-matching/tree/96805e30d89df4e4556fc296508b93d486b43671
[arm]: https://docs.godotengine.org/en/stable/tutorials/3d/spring_arm.html
