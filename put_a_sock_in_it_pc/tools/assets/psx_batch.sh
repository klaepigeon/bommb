#!/bin/bash
# Cut the Poly Haven models down to PlayStation props (tools/assets/psx_model.py).
# name  source-id  triangle-budget  page-size
B=${BLENDER:-~/tools/blender-4.2.23-linux-x64/blender}
while read -r name id tris size; do
  [ -z "$name" ] || [ "${name:0:1}" = "#" ] && continue
  [ -n "$ONLY" ] && [[ " $ONLY " != *" $name "* ]] && continue
  timeout 900 $B -b --python tools/assets/psx_model.py -- in=assets/models/$id/$id.gltf out=assets/psx_props/$name tris=$tris size=$size 2>&1 | grep -E '^PSX|Error'
done <<'LIST'
armchair       ArmChair_01              300 64
sofa           Sofa_01                  360 64
table          WoodenTable_01           160 64
chair          WoodenChair_01           160 64
dining_chair   dining_chair_02          200 64
cabinet        vintage_cabinet_01       260 64
sideboard      painted_wooden_cabinet   260 64
bookshelf      wooden_bookshelf_worn    260 64
tv             Television_01            220 64
chandelier     Chandelier_03            240 64
bulb_socket    pull_chain_light_socket   60 32
bed            old_bed_frame            300 64
nightstand     painted_wooden_nightstand 140 64
drawers        vintage_wooden_drawer_01 200 64
stove          electric_stove           240 64
kettle         vintage_electric_kettle  120 32
pot            pot_enamel_01            100 32
jug            jug_01                    80 32
tea_set        tea_set_01               200 64
cans           russian_food_cans_01     120 32
bottles        wine_bottles_01          140 32
box            cardboard_box_01          60 32
suitcase       vintage_suitcase         120 64
wall_clock     wall_clock                90 32
mantel_clock   mantel_clock_01          120 32
alarm_clock    alarm_clock_01            90 32
frame_a        hanging_picture_frame_01  40 32
frame_b        hanging_picture_frame_02  40 32
mirror         ornate_mirror_01         120 64
vase           ceramic_vase_01           70 32
plant          potted_plant_02          220 64
books          book_encyclopedia_set_01 120 64
cigarettes     cigarette_pack            24 32
flashlight     vintage_flashlight        90 32
basket         wicker_basket_01         120 32
pillows        throw_pillows_01         120 32
stool_b        wooden_stool_01           80 32
radio_b        vintage_radio_transceiver 160 64
LIST
