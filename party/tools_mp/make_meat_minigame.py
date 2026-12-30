#!/usr/bin/env python3
"""Write the Super Tux Party plugin files for a MEAT PARTY arena minigame:
minigame.json, minigame.tscn (Root + Player1..4) and translations/en.po. The game's
script (game.gd, a MeatArena) is written by hand.
  make_meat_minigame.py ID "TITLE" "FFA,Duel" "description" "action1 text"
"""
import json, os, sys

ID, TITLE, TYPES, DESC = sys.argv[1:5]
ACTION = sys.argv[5] if len(sys.argv) > 5 else "Shove"
ACTION2 = sys.argv[6] if len(sys.argv) > 6 else ""
root = os.path.join(os.path.dirname(__file__), "..", "plugins", "minigames", ID)
os.makedirs(os.path.join(root, "translations"), exist_ok=True)
res = "res://plugins/minigames/" + ID
controls = [{"actions": ["spacer", "up", "spacer", "left", "down", "right"], "text": "MINIGAME_ACTION_MOVE"}]
if ACTION:
    controls.append({"actions": ["action1"], "text": "MINIGAME_ACTION_1"})
if ACTION2:
    controls.append({"actions": ["action2"], "text": "MINIGAME_ACTION_2"})
json.dump({"name": "MINIGAME_NAME", "scene_path": res + "/minigame.tscn",
           "image_path": res + "/screenshot.png", "translation_directory": res + "/translations",
           "type": TYPES.split(","), "description": "MINIGAME_DESCRIPTION", "controls": controls},
          open(os.path.join(root, "minigame.json"), "w"), indent=2)
tscn = ['[gd_scene load_steps=3 format=3]', '',
        '[ext_resource type="Script" path="%s/game.gd" id="1"]' % res,
        '[ext_resource type="PackedScene" path="res://meat/minigame/arena_player.tscn" id="2"]', '',
        '[node name="Root" type="Node3D"]', 'script = ExtResource("1")', '']
for i in range(1, 5):
    tscn += ['[node name="Player%d" parent="." instance=ExtResource("2")]' % i, '']
open(os.path.join(root, "minigame.tscn"), "w").write("\n".join(tscn))
def q(s): return s.replace('\\', '\\\\').replace('"', '\\"').replace("\n", "\\n")
po = ['msgid ""', 'msgstr ""', '"Content-Type: text/plain; charset=UTF-8\\n"', '"Language: en\\n"', '',
      'msgid "MINIGAME_NAME"', 'msgstr "%s"' % q(TITLE), '',
      'msgid "MINIGAME_DESCRIPTION"', 'msgstr "%s"' % q(DESC), '',
      'msgid "MINIGAME_ACTION_MOVE"', 'msgstr "Move"', '']
if ACTION:
    po += ['msgid "MINIGAME_ACTION_1"', 'msgstr "%s"' % q(ACTION), '']
if ACTION2:
    po += ['msgid "MINIGAME_ACTION_2"', 'msgstr "%s"' % q(ACTION2), '']
open(os.path.join(root, "translations", "en.po"), "w").write("\n".join(po))
print("wrote", root)
