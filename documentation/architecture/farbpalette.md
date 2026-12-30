# Farbpalette (automatisch erzeugt)

Nicht von Hand bearbeiten: Quelle ist `data/art/palette.tres`, erzeugt mit `tools/build_palette.gd`.
Regeln: [Produktionsstandards, Abschnitt 4](produktionsstandards.md#4-materialien-texturen-und-farbpalette).

![Palettenbild](../../assets/textures/palette_main.png)

Zeile = Farbgruppe, Spalte = Feld. Magenta = unbenutzt (Fehlerfarbe). «UV-Mitte» ist der Punkt, auf den
die UVs einer Fläche in Blender zeigen; in Godot genügt der Feldname (`PaletteMesh.swatch`).

| Nr. | Feldname | Gruppe | Farbe (Hex) | UV-Mitte |
|---|---|---|---|---|
| 0 | `holz_hell` | Holz | `#ad8552` | 0.03125, 0.03125 |
| 1 | `holz_mittel` | Holz | `#8c613d` | 0.09375, 0.03125 |
| 2 | `holz_dunkel` | Holz | `#523826` | 0.15625, 0.03125 |
| 3 | `holz_verwittert` | Holz | `#807566` | 0.21875, 0.03125 |
| 4 | `rinde` | Holz | `#5c402b` | 0.28125, 0.03125 |
| 5 | `rundholz_schnitt` | Holz | `#cca870` | 0.34375, 0.03125 |
| 16 | `stein_hell` | Stein und Boden | `#a8a69e` | 0.03125, 0.09375 |
| 17 | `stein` | Stein und Boden | `#858580` | 0.09375, 0.09375 |
| 18 | `stein_dunkel` | Stein und Boden | `#61615e` | 0.15625, 0.09375 |
| 19 | `kies` | Stein und Boden | `#9e9485` | 0.21875, 0.09375 |
| 20 | `erde` | Stein und Boden | `#73573d` | 0.28125, 0.09375 |
| 21 | `weg` | Stein und Boden | `#9e8561` | 0.34375, 0.09375 |
| 22 | `sand` | Stein und Boden | `#d1bd8c` | 0.40625, 0.09375 |
| 32 | `gras` | Gras | `#6b9e4d` | 0.03125, 0.15625 |
| 33 | `gras_dunkel` | Gras | `#4d7a38` | 0.09375, 0.15625 |
| 34 | `gras_trocken` | Gras | `#9e9e57` | 0.15625, 0.15625 |
| 35 | `moos` | Gras | `#5c7533` | 0.21875, 0.15625 |
| 48 | `laub_fruehling` | Laub | `#669e47` | 0.03125, 0.21875 |
| 49 | `laub_sommer` | Laub | `#2e6638` | 0.09375, 0.21875 |
| 50 | `laub_herbst` | Laub | `#c77329` | 0.15625, 0.21875 |
| 51 | `laub_winter` | Laub | `#6b5c42` | 0.21875, 0.21875 |
| 52 | `nadeln` | Laub | `#295233` | 0.28125, 0.21875 |
| 53 | `nessel` | Laub | `#4d8038` | 0.34375, 0.21875 |
| 64 | `wasser_tief` | Wasser und Schnee | `#1f4d6b` | 0.03125, 0.28125 |
| 65 | `wasser` | Wasser und Schnee | `#33738c` | 0.09375, 0.28125 |
| 66 | `wasser_flach` | Wasser und Schnee | `#5c9ea8` | 0.15625, 0.28125 |
| 67 | `eis` | Wasser und Schnee | `#cce6f2` | 0.21875, 0.28125 |
| 68 | `schnee` | Wasser und Schnee | `#f0f2f7` | 0.28125, 0.28125 |
| 80 | `ziegel` | Dächer | `#8c382b` | 0.03125, 0.34375 |
| 81 | `ziegel_dunkel` | Dächer | `#6b2b24` | 0.09375, 0.34375 |
| 82 | `schindel` | Dächer | `#665447` | 0.15625, 0.34375 |
| 83 | `blech` | Dächer | `#737a80` | 0.21875, 0.34375 |
| 84 | `stroh` | Dächer | `#c7a861` | 0.28125, 0.34375 |
| 96 | `stoff_rot` | Stoffe (Abteilungsfarben) | `#c7382e` | 0.03125, 0.40625 |
| 97 | `stoff_orange` | Stoffe (Abteilungsfarben) | `#e08029` | 0.09375, 0.40625 |
| 98 | `stoff_gelb` | Stoffe (Abteilungsfarben) | `#ebc738` | 0.15625, 0.40625 |
| 99 | `stoff_gruen` | Stoffe (Abteilungsfarben) | `#3d8047` | 0.21875, 0.40625 |
| 100 | `stoff_blau` | Stoffe (Abteilungsfarben) | `#335ca8` | 0.28125, 0.40625 |
| 101 | `stoff_violett` | Stoffe (Abteilungsfarben) | `#754794` | 0.34375, 0.40625 |
| 102 | `stoff_braun` | Stoffe (Abteilungsfarben) | `#7a5738` | 0.40625, 0.40625 |
| 103 | `stoff_grau` | Stoffe (Abteilungsfarben) | `#808080` | 0.46875, 0.40625 |
| 104 | `stoff_weiss` | Stoffe (Abteilungsfarben) | `#ebe8e0` | 0.53125, 0.40625 |
| 105 | `stoff_schwarz` | Stoffe (Abteilungsfarben) | `#242426` | 0.59375, 0.40625 |
| 106 | `hemd_beige` | Stoffe (Abteilungsfarben) | `#b89e6b` | 0.65625, 0.40625 |
| 107 | `halstuch` | Stoffe (Abteilungsfarben) | `#cc4d2e` | 0.71875, 0.40625 |
| 108 | `rucksack` | Stoffe (Abteilungsfarben) | `#3d6145` | 0.78125, 0.40625 |
| 109 | `zeltplane` | Stoffe (Abteilungsfarben) | `#61704d` | 0.84375, 0.40625 |
| 112 | `haut_1` | Haut | `#f5ccad` | 0.03125, 0.46875 |
| 113 | `haut_2` | Haut | `#dead85` | 0.09375, 0.46875 |
| 114 | `haut_3` | Haut | `#c2916b` | 0.15625, 0.46875 |
| 115 | `haut_4` | Haut | `#9e704d` | 0.21875, 0.46875 |
| 116 | `haut_5` | Haut | `#754f36` | 0.28125, 0.46875 |
| 117 | `haut_6` | Haut | `#523624` | 0.34375, 0.46875 |
| 128 | `haare_blond` | Haare | `#d9b873` | 0.03125, 0.53125 |
| 129 | `haare_hellbraun` | Haare | `#946b42` | 0.09375, 0.53125 |
| 130 | `haare_braun` | Haare | `#5c3d26` | 0.15625, 0.53125 |
| 131 | `haare_schwarz` | Haare | `#1f1a17` | 0.21875, 0.53125 |
| 132 | `haare_rot` | Haare | `#a84d24` | 0.28125, 0.53125 |
| 133 | `haare_grau` | Haare | `#adaba6` | 0.34375, 0.53125 |
| 144 | `eisen` | Metall | `#59595e` | 0.03125, 0.59375 |
| 145 | `stahl` | Metall | `#9ea1a6` | 0.09375, 0.59375 |
| 146 | `messing` | Metall | `#b8944d` | 0.15625, 0.59375 |
| 147 | `kupfer` | Metall | `#ad6642` | 0.21875, 0.59375 |
| 148 | `rost` | Metall | `#804729` | 0.28125, 0.59375 |
| 160 | `beere` | Natur-Akzente | `#b81f40` | 0.03125, 0.65625 |
| 161 | `blume_gelb` | Natur-Akzente | `#f2d140` | 0.09375, 0.65625 |
| 162 | `blume_weiss` | Natur-Akzente | `#f2f2eb` | 0.15625, 0.65625 |
| 163 | `blume_blau` | Natur-Akzente | `#738cd9` | 0.21875, 0.65625 |
| 164 | `pilz_rot` | Natur-Akzente | `#cc2e24` | 0.28125, 0.65625 |
| 165 | `seil` | Natur-Akzente | `#c2a875` | 0.34375, 0.65625 |
| 166 | `papier` | Natur-Akzente | `#ede6cc` | 0.40625, 0.65625 |
| 176 | `markierung_weiss` | Markierungen | `#f2f2ed` | 0.03125, 0.71875 |
| 177 | `markierung_rot` | Markierungen | `#cc2924` | 0.09375, 0.71875 |
| 178 | `wegweiser_gelb` | Markierungen | `#f5c71f` | 0.15625, 0.71875 |
| 179 | `bauzone` | Markierungen | `#d1bd8c` | 0.21875, 0.71875 |
