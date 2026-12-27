# Forged Forever Pet Companion

A small window with your pet's stats for World of Warcraft Forever. For hunters and warlocks.

- **Pet:** level, family and name.
- **Hunter pets:** loyalty, unspent training points (green when you have some, red when negative)
  and an experience bar. The bar says *Max Level* while your pet is at your level, since it can't
  gain experience then.
- **Armor**
- **Damage** per hit
- **Attack power**
- **Critical strike**
- **Haste**

Armor, damage and attack power are green while something raises them; damage and attack power are
red while something lowers them. Hover a stat for more: damage reduction, attack speed and damage
per second, base and bonus attack power, and melee and spell values for critical strike and haste.

The values are the ones on the pet page of the character window, and update as they change. If
the game hides them from addons for a while, the window keeps the last ones it could read.

## Pet buffs

Your pet's buffs are drawn in a row below the pet frame, with the time left and the number of
stacks on each icon. Hover one for its tooltip. The row moves, scales and hides with the pet
frame, and works in combat. Longer lists continue on the next row, up to 15 buffs.

## Install

Copy the `Forged_ForeverPetCompanion` folder into the Forever client's `Interface\AddOns` folder
and enable it on the character select screen.

## Use

Drag the window with the left mouse button. Click the question mark to open the pet page of the
character window.

- `/fpet show`, `/fpet hide`: show or hide the window.
- `/fpet lock`, `/fpet unlock`: a locked window can't be dragged, and clicks go through it.
- `/fpet reset`: put the window back in its first position.
- `/fpet pet`: open the pet page of the character window.

Each character remembers its own window position, lock and visibility.

## Author

Developed by Chromag316.

## License

MIT. See [LICENSE](LICENSE).
