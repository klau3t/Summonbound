# Bid · Atomic

Atomic is Bid's 7.5-second ultimate for Summonbound. This standalone concept stays outside the game. Bid braces, lifts his sword through a ring of rising stone, pauses, then sweeps down through a violet seal. The camera pulls back as the shockwave spreads. The motion finishes at the starting pose.

[Watch the silent film](VioletOath.mp4) or download [Watch.html](Watch.html) and open it locally. The viewer includes a timeline, quarter speed, a fixed camera and an effects switch. **Bright flash at impact.**

![Sword held high before the downward cut](Windup.jpg)

## Choosing the clip

One performance with two joint bindings. Use only one per rig. Both files contain a non-looping Action KeyframeSequence with 168 time samples and 10 markers.

| Animation file | Intended joint layout |
| --- | --- |
| [VioletOath_R6.rbxmx](VioletOath_R6.rbxmx) | Standard Roblox R6. Shoulder pivots at (±1, 0.5, 0), hips at (±1, −1, 0), rotated joint bases. |
| [VioletOath_ShadowDummy.rbxmx](VioletOath_ShadowDummy.rbxmx) | The custom dummy inspected in Summonbound. Shoulders at (±1.5, 1, 0), hips at (±0.5, −1, 0), identity bases for root and limbs. |

The armored figure in the preview is a stand-in. The body motion is authored for a six-part rig with a separate HumanoidRootPart. Both exports use the same body transforms as the viewer, sampled for Roblox. The sword follows Right Arm with its grip 0.87 studs below the arm center and its tip 4.16 studs along local −Z from the grip. A different grip or sword length changes the arc.

For later testing, use a copy of the intended rig in an empty Studio place. Compare its Motor6D bind frames with the table. Insert the matching local RBXMX as a KeyframeSequence, inspect the shoulder and hip alignment, then preview with the weapon attached. Check floor contact during the downward cut. The final playable Bid rig still needs a fit test.

## Timing for the future effects pass

| Second | Marker | Visual cue |
| --- | --- | --- |
| 0.00 | Ready | Neutral stance |
| 1.05 | Seal | Weight shifts back and the ground seal forms |
| 1.91 | Draw | Sword rises and loose stones lift |
| 2.36 | Charge | Hold the blade high, gather violet light |
| 4.14 | Focus | Short backswing and concentrated glint |
| 4.47 | Release | Sword trail sweeps forward |
| 4.61 | Impact | Brief flash, violet columns and expanding rings |
| 5.23 | Recover | Hold the low pose as the rings and sparks fade |
| 6.57 | Settle | Weight recenters |
| 7.50 | End | Original pose |

The camera, armor, sword, environment and effects are visual references in the film and viewer. The Roblox clips carry body motion and markers only. There is no live integration, kill trigger, damage logic, sound, published animation ID or change to the Studio place.

## Editing

Edit the pose table in `motion.js` and the preview scene in `stage.html`. Run `node build.cjs` in this folder to regenerate both sequences and the self-contained viewer. The builder checks both neutral endpoints and reconstructs each exported joint against its source pose. The MP4 and still are review copies and do not regenerate with this command.

Both clips passed a local Rojo model round trip with 168 keyframes, 1,176 poses and 10 markers apiece. Studio playback has not been tested.
