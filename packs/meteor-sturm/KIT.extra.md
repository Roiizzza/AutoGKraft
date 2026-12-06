
## Bilder dieses Spiels: res://assets/sprites/<name>.png (Breite x Hoehe in Pixeln)
- background (256x256)
- boss (97x84)
- comet (43x43)
- crystal (31x30)
- enemy_bomber (103x84)
- enemy_fighter (93x84)
- flame (14x31)
- laser_enemy (9x54)
- laser_player (9x54)
- meteor_big (101x84)
- meteor_medium (43x43)
- meteor_small (28x28)
- mine (91x91)
- player (99x75)
- player_damaged (99x76)
- powerup_bolt (34x33)
- powerup_shield (34x33)
- powerup_star (34x33)
- shield (133x108)

- player und flame: player zeigt nach OBEN, flame unter das Schiff zeichnen. shield ueber das Schiff.
- enemy_fighter, enemy_bomber, boss zeigen nach UNTEN. boss etwa 2.5-fach vergroessert zeichnen.
- mine folgt dem Spieler, comet ist schnell, meteor_big zerbricht in meteor_medium, dann meteor_small.
- player_damaged ist nur die Schadensschicht, nach einem Treffer UEBER player zeichnen.
- crystal gibt Punkte; powerup_* sind die Symbole fuer die Upgrade-Auswahl.
- background ist kachelbar (dunkler Weltraum), darueber Sterne in mehreren Ebenen zeichnen.

Zusaetzliche Sounds fuer Sfx.play: laser (leise, z. B. -12 dB), boss_laser, gameover, shield_up,
shield_down, zap, warning (vor dem Boss).
Zeichnen in _draw(): draw_texture_rect(TEXTUR, Rect2(pos - groesse / 2.0, groesse), false)
