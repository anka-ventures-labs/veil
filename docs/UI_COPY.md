# Field hub copy

The hub keeps the campaign's numerical book leaves for the fieldbook lesson. The
system tab is the first pause destination, then Pause returns to the last tab.
The picture reader returns to Papers when opened there. Practice and the title
keep their restricted menus. Keyboard tab changes use Q and E, or the bumpers
on a controller. The fieldbook, touch and crafting checks passed.

## Navigation

Map · Missions · Inventory · People · Papers · Lessons · Controls · Settings · System

Back · Day %d · Q / E   Tabs · LB / RB   Tabs · Tap a tab · Tap to choose ·
Swipe to scroll · Tap an item to inspect it · Category · Use · Drop ·
Arrows   Move or adjust · Enter   Choose · Escape   Back · A   Select · B   Back

Papers uses Read paper. Lessons uses Sections and Search. Inventory uses Tab or X for Category and Delete or Y for Drop.

## Map and search

The map takes a single discovery snapshot per visit. Search lists known places, people on duty, objectives open now, and unlocked services. Selecting a person or mission follows it. A static place uses the existing Guide waypoint. Travel still asks Travel.refuses.

All · Places · People · Missions · Services · Search the map · Clear marker · Travel · lookout · Hiding place · Hay · Hiding place · Barrel · Space · Del · OK

WASD   Pan · + / −   Zoom · Arrows   Browse · /   Search · Space   Mark · Delete   Clear · Stick   Pan · LT / RT   Zoom · X   Search · D-pad   Browse · A   Go · R3   Mark · L3   Clear · Drag to move · Pinch to zoom · Tap to mark

## Missions, People and Inventory

All · Active · Available · Done · No missions here yet. · Completed · Tracking · Track mission · Show on map · Show on map   ·   %d m · Status · Track · Next way · Choose a way · Tap a name for details · View targets · Back to people · Stop tracking · Open business   ·   %s

Quick slot · In hand   ·   %s · %d loaded · First in slot %d · Use first in slot %d

Available means an untracked first step already opened by the mission engine. Section and choice changes do not unlock missions. A single still viewport uses the same role and seed as the named actor. Quick preferences use the existing wheel sectors and do not change the default order until chosen. Initial tests caught two inference errors and a stale return annotation, corrected before the second batch.

## Controls

Action · Keyboard / mouse · Gamepad · Change binding · Reset action · Reset all · Move binding · Cancel · All controls restored. · Default controls restored for this action.

Choose an action, then press a key, mouse button or gamepad control. Escape always opens the menu.

Press the new key, mouse button or gamepad control. Escape or B cancels.

%s is used for %s. Move it here? The old action will lose this binding.

Enter / A   Change · Delete / X   Reset action · Home / Y   Reset all · Escape / B   Cancel · Tap an action to change it · Swipe to scroll

LS left · LS right · LS up · LS down · RS left · RS right · RS up · RS down · Find a lesson · Choose an action to change it. · quick slots · {zoom_in} and {zoom_out} cycle weapons · Next · Fight again · Results · Try again · Tap Again to restart · Press A to restart

The saved key pairs keep the old format. The look_bindings flag distinguishes intentional removal from old implicit right-stick defaults. The original curve stays active until look is remapped. Touch and fieldbook passed 31 and 486 checks, crafting 49. The street search fixture now visits the two sites it expects to find.

## HUD and subtitles

HUD size · Size of the minimap, status bars and prompts. · Subtitle size · Conversations, passing voices and scenes. · Loading · Empty · Reload · Winding · Loaded · Throw · Nobody there now · %d / %d · %s   ·   %d m

The first Metal contact sheet exposed overlap between the touch stick and map and between touch actions and ammunition. The map now sits above the stick and the weapon readout is inset. Settings reload exposed a name collision with Godot Resource.changed. Save through saved_keys() and ignore the old signal value while keeping valid machine settings. The first captures are being replaced after inspection.

## Device-specific wording

The on-screen keyboard shows A–Z, Space, apostrophe, Del and OK. The
controller and touch editions of lesson text also use these substitutions.

- Tap Papers · Tap Back · Tap · Tap OK · by tapping it
- Turn to Papers with RB · A to choose · with Y
- Look around with the mouse or {look_left} {look_right} {look_up} {look_down}.
- Gamepad and touch lesson actions use X   Find a lesson and Tap   Follow %s.
- The weapon counter reads %d / %d, × %d, or %d bolts. Passing voices use
  %s   ·   %s. No dialogue or story files changed.

- Restored. Moved %s from %s. · Swipe to look around. · Tap a reply. ·
  Use the D-pad and A to reply. · Back returns to play. · B returns to play.
- Tap Wear. · Tap OK once. · Tap to confirm. · Tap Track mission to follow it.
  · Tap a route · Tap Check materials · Pinch to zoom.
- Press R3 to set a waypoint. Move the left stick to pan. Zoom with the triggers.

## Street-scale map and larger dossiers

The new map controls use Search map, Search the map, Map symbols, Legend,
Field, Clear marker, Travel, ×, + and −. Results use nearest %d m and %d m.
Field covers Ladder, Hay, Barrel and War drum. A hidden list leaves the map
open. Map help uses Tab   List, L   Legend and L3   List.

The first entry in People reads You · Standing. Dossiers use What you know,
Regard %+d and Open business · %s. Known roles use Trader, Merchant, Monk,
Farmer, Captain, Servant, Squad medic and Squadmate. The player's own page
keeps How the wards think of you, Feared and Known. Missions uses Next stop
and Reward · %d coins. Phone controls use Tap an action, then use a keyboard,
mouse or gamepad.

A desktop Medium comparison against 6ec4853 is underway with the same
1080p SubViewport and frame timing harness on both branches. The compatibility
run on this Mac reports compressed texture conversion and instance limits.
