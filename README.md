# UEFN Scene Graph Digging

Dig tunnels and carve overhangs in Fortnite with Verse, Scene Graph and Marching Cubes. This experimental feature export includes the yellow test portal, terrain meshes and setup instructions. It requires a UEFN project.

![First cut](Preview/FirstCut.png)
![Trench](Preview/Trench.png)

## Playing the prototype

Hold primary fire to remove soil with a 70 cm radius, 500 cm reach and 0.2 seconds between cuts. The grid supports tunnels and overhangs. Preview images are offline renders. The Marching Cubes lookup data used to generate the shapes came from three.js r171, whose MIT notice is in ThirdParty.

## Project setup

This is a feature export from PRISON_TYCOON_LOL, UEFN compatibility version 44.10. It contains two Verse files, 277 project assets and the placement data. The island map, player spawning and Prison Tycoon systems stay in the original project.

1. Unzip into a working folder. For the original project, preserve the Content/FourWardens paths. Check any existing files before merging. For another project use UEFN asset migration from the source project to remap package references. A plain file copy across project IDs may leave broken references.
2. Enable Scene Graph and asset reflection. Keep the DigCells module under FourWardens. Build Verse, then place one dig_site_device device and the five static mesh actors below if absent. The device creates the terrain at runtime. Do not place the individual terrain pieces.
3. The source HUD activates RangedWeaponMapping. In a standalone island, activate that mapping for each player before listening for WeaponPrimary if the island does not already supply it. See /Verse.org/Input and /Fortnite.com/Input/Character.
4. Provide walkable paving near the entry and return at Z 91 cm. Portal triggers use world coordinates in dig_site.verse. Moving the meshes alone will not move the triggers. Test both exits, primary fire, and player collision before publishing.

## Layout in centimetres

| Outliner label | Asset or device | X, Y, Z | Yaw |
|---|---|---|---|
| DigTest_Foundation | SM_DigFoundation | 20000, 0, 1000 | 0 |
| DigTest_Controller | dig_site_device | 20000, 0, 400 | 0 |
| DigTest_Entry_P1 | SM_DigEntry | -6020, -3230, 93 | 0 |
| DigTest_Landing | SM_DigDeck | 20720, 0, 1840 | 0 |
| DigTest_Exit_Top | SM_DigReturn | 21250, 0, 1840 | 180 |
| DigTest_Exit_Lower | SM_DigReturn | 20885, 0, 1000 | 90 |

Full transforms and project dependencies are in Setup. Standard UEFN device visuals come from the editor. The shared foundation, deck, palette and two source textures are included in both exports.

## Source and verification

Source/Meshes.json maps each mesh name to triangles. Each entry contains three local XYZ positions in centimetres and a hex vertex color. Source/terrain_maps.py regenerates the included PNGs with Python and NumPy. The two uniform grid configurations need no geometry. SM_Cut001 through SM_Cut254 cover the remaining configurations, with SM_Cut255 through SM_Cut269 providing surface variants. M_DigStrata uses the original surface elevation for its grass transition.

SHA256SUMS.txt lists the SHA-256 digest of each other file.

## Credits and release notes

Developed with ChatGPT 6.3 Asta, starting from one prompt and refined through testing. The three.js notice is included in ThirdParty/three-LICENSE.txt.

Version 0.1.0 preserves the original portal test. The two terrain textures have anonymized source import paths. If reimporting, select the matching PNG under Source. This distribution has not been tested in a fresh island.
