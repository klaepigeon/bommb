"""Writes plugins/boards/Murderland/board.tscn (the spaces, their links, the players, the
controller) from MEAT PARTY's board layout (assets/data/murderland.json in the repository
root). The scenery is built at runtime by board.gd from the free assets.
Usage: python3 tools_mp/make_murderland_board.py <murderland.json> <party dir>"""
import json, sys
src, party = sys.argv[1], sys.argv[2]
d = json.load(open(src))
nodes = d['nodes']
SX, SZ = 96.0, 72.0
# MURDERLAND's kinds -> Super Tux Party's space types (0 BLUE, 1 RED, 2 GREEN, 3 YELLOW, 4 SHOP, 5 NOLOK, 6 GNU)
TYPE = {'start': 0, 'normal': 0, 'bad': 1, 'item': 3, 'duel': 3, 'battle': 3, 'minigame': 3,
        'shop': 4, 'black_market': 4, 'caller': 5, 'death': 5, 'trap': 5, 'poison': 5, 'roulette': 5,
        'bonus': 6}
rat = set(d.get('rat_spots', []))
name = lambda i: 'S%03d' % i
prev = {n['id']: [] for n in nodes}
for n in nodes:
    for e in n['next']:
        prev[e['to']].append(n['id'])
out = ['[gd_scene format=3]', '',
       '[ext_resource type="Script" path="res://plugins/boards/Murderland/board.gd" id="1"]',
       '[ext_resource type="PackedScene" path="res://common/scenes/board_logic/player_board/player_board.tscn" id="2"]',
       '[ext_resource type="PackedScene" path="res://common/scenes/board_logic/controller/controller.tscn" id="3"]',
       '[ext_resource type="PackedScene" path="res://common/scenes/board_logic/node/node.tscn" id="4"]', '',
       '[node name="Board" type="Node3D"]', 'script = ExtResource("1")', '']
p0 = nodes[0]['pos']
x0, z0 = p0[0] * SX - SX / 2, p0[1] * SZ - SZ / 2
for k, off in enumerate([(0, -0.75), (0.75, 0), (0, 0.75), (-0.75, 0)]):
    out += ['[node name="Player%d" parent="." instance=ExtResource("2")]' % (k + 1),
            'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, 0.25, %.3f)' % (x0 + off[0], z0 + off[1]), '']
out += ['[node name="Controller" parent="." instance=ExtResource("3")]', 'COOKIES_FOR_CAKE = 20',
        'start_node = NodePath("../Nodes/%s")' % name(0), '', '[node name="Nodes" type="Node3D" parent="."]', '']
kinds = {}
for n in nodes:
    x, z = n['pos'][0] * SX - SX / 2, n['pos'][1] * SZ - SZ / 2
    t = TYPE.get(n['type'], 2)
    kinds[name(n['id'])] = [n['type'], n['district']]
    nxt = ', '.join('NodePath("../%s")' % name(e['to']) for e in n['next'])
    prv = ', '.join('NodePath("../%s")' % name(i) for i in prev[n['id']])
    out += ['[node name="%s" parent="Nodes" instance=ExtResource("4")]' % name(n['id']),
            'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, 0, %.3f)' % (x, z)]
    if t:
        out.append('type = %d' % t)
    if n['id'] in rat:
        out.append('potential_cake = true')
    out += ['next = Array[NodePath]([%s])' % nxt, 'prev = Array[NodePath]([%s])' % prv, '']
out.append('[connection signal="trigger_event" from="Controller" to="." method="handle_event"]')
open(party + '/plugins/boards/Murderland/board.tscn', 'w').write('\n'.join(out) + '\n')
# what each space is, and the districts, for board.gd
meta = {'kinds': kinds, 'districts': {x['id']: x['name'] for x in d['districts']}, 'size': [SX, SZ]}
json.dump(meta, open(party + '/plugins/boards/Murderland/murderland_spaces.json', 'w'), indent=0)
print(len(nodes), 'spaces;', sum(1 for n in nodes if TYPE.get(n['type'], 2) == 2), 'event (green);', len(rat), 'Dead Rat spots')
