Sprite rules pack
- SPRITE_RULES.md   : the rules to give any sprite generator
- check_sprites.py  : run before loading a sheet into the game

Quick use:
  python3 check_sprites.py my_sheet.png --cols 4 --rows 5
Exit 0 = PASS, 1 = FAIL. Warnings do not fail the check.

Requires: Python 3, numpy, Pillow  (pip install numpy pillow)
