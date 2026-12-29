# Forged Forever Pet Companion

A small window with your pet's stats for World of Warcraft Forever. For hunters and warlocks.

- **Pet:** name, level and family.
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

## Pet buffs and debuffs

Your pet's debuffs are drawn above the pet frame and its buffs below it. They run from
right to left, in the size of the target frame's icons, with the time left above debuffs and
below buffs. Debuffs have the game's border, with a symbol for their type (like a skull). Hover
one for its tooltip. They move, scale and hide with the pet frame, and work in combat. Longer
lists wrap, up to 15 buffs and 15 debuffs. They replace the pet frame's own debuff icons, which
leave some debuffs out.

## Install

Copy the `Forged_ForeverPetCompanion` folder into the Forever client's `Interface\AddOns` folder
and enable it on the character select screen.

## Use

Drag the window with the left mouse button. The pet frame's happiness icon
sits just outside its top right corner, and is back on the pet frame while the window is hidden.
Click it there to open or close the pet page of the character window (not in combat).

- `/fpet show`, `/fpet hide`: show or hide the window.
- `/fpet lock`, `/fpet unlock`: a locked window can't be dragged, and clicks go through it.
- `/fpet reset`: put the window back in its first position.

Each character remembers its own window position, lock and visibility.

## Author

Developed by Chromag316.

## License

MIT. See [LICENSE](LICENSE).
