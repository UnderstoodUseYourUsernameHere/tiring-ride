<img width="1228" height="627" alt="Truck4" src="https://github.com/user-attachments/assets/a6b51968-cfd3-425c-b951-1ff345346da1" />

Made in Godot 4

## TiriingRide
What it is:
* TiringRide is a game that i personally got inspiration from a recent event in my life, i know that makes it sound like something terrible, but it was just a pilgrimage trip, the bus ride itself with stops included took over 12 hours, then back 12 hours to home. (this also nuked my past weeks efforts in hours), and this is a game based on that. 

## How to use
Itch demo link: https://mustardmustard.itch.io/tiriingride

Or, you can run it yourself:
1. Open Godot 4.
2. Import the project's `project.godot` file.
3. Press Play (▶) at the top, or F5.

## How to Play
You start out already driving (no title screen i KNOW, i cant do this anymore, next week might be better.), and you have to manage your gears, bearings, and focus. You see stars out the window and the road with traffic whizzing past, and at the top is a forecast of whats coming next, descends or climbs essentially, with a golden marker at the end indicating that youve made it to the end.

Controls:
* 1 - 2 - 3 - 4 : Controls the gears in your bus.
* V: Toggles the vent button.
* B: Presses the brake, but doesnt toggle it. (I know the brake doesnt do much gameplay wise past slow you down, i had ideas for this that died out)
* A: Toggles the autopilot, which is limited to gear 3 and below
* Z: Toggles nap while the autopilot is on and recovers your focus but drains your bearing.
* P/E: P cracks a pomegranate and E eats it for extra focus.
* LMB/RMB/R: Click on stars to connect them to eachother and form constellations, right click to cancel and R to clear any unfinished business
* Enter: Restart after winning or losing
* F1: Skip the road segment
* F3: Open debug menu

You start with two pomegranates and get +1 pomegranate on every waystation which spawns each 250km.

## Gameplay loop
Manage your gears, bearing, and focus properly to get to the end before dawn catches up with you and you lose. Certain events like climbs or descents force you into different gears which may slow you down if you dont manage them properly.

Under 60% bearing your forecast doesnt work past 25km and you move slower than usual, which means you h ave to trace your bearings around constellations that may or may not be occluded by a mountain

Focus drains as you drive too, making you unable to focus and it jolts if it hits 0%, eat seeds or nap to get it up

## Features
* Side window bus view with 4 layers of mountain with parallax that actually block stars physically.
* A 1000km route with climbs and drops and "foggier" segments.
* 4 gears with engine heat, overheat limps, and cooling vents that actually look like they steam.
* A route forecast at the top, an inclinometer, and a clock that counts till dawn.
* Two constellations you can trace with their own cooldowns and buffs.
* Autopilot feature and a nap feature that restores your focus.
* One-use docks with shops and random upgrade offers.
* Oncoming traffic, only trucks and cars, that periodically pass by.
* A dawn sky before 5:00.
* Win/loss screen
* F3 debug menu
* I dont know what else, man.

## Credits
- Engine: Godot 4.
- Font: ATP-Pleasurize.
