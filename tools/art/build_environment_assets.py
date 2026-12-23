"""Author the small development pixel-art kit. Python stdlib only; no game execution.

Run from repository root. Does not read or overwrite player/Leynard/custom assets.
The PNGs and Godot resources are committed source art, not generated at runtime.
"""
from pathlib import Path
import struct
import zlib


def rgba(color):
    if isinstance(color, tuple):
        return color
    color = color.lstrip('#')
    return tuple(int(color[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


class Pixels:
    def __init__(self, width, height, color=(0, 0, 0, 0)):
        self.width, self.height = width, height
        self.pixels = [rgba(color)] * (width * height)

    def dot(self, x, y, color):
        if 0 <= x < self.width and 0 <= y < self.height:
            self.pixels[y * self.width + x] = rgba(color)

    def rect(self, x, y, width, height, color):
        for py in range(y, y + height):
            for px in range(x, x + width):
                self.dot(px, py, color)

    def line(self, a, b, color):
        x, y = a
        end_x, end_y = b
        dx, dy = abs(end_x - x), -abs(end_y - y)
        sx, sy = (1 if x < end_x else -1), (1 if y < end_y else -1)
        error = dx + dy
        while True:
            self.dot(x, y, color)
            if (x, y) == b:
                break
            twice = 2 * error
            if twice >= dy:
                error += dy
                x += sx
            if twice <= dx:
                error += dx
                y += sy

    def poly(self, points, color):
        for y in range(max(0, min(p[1] for p in points)), min(self.height, max(p[1] for p in points) + 1)):
            crossings = []
            for a, b in zip(points, points[1:] + points[:1]):
                if (a[1] <= y < b[1]) or (b[1] <= y < a[1]):
                    crossings.append(a[0] + (y - a[1]) * (b[0] - a[0]) / (b[1] - a[1]))
            crossings.sort()
            for left, right in zip(crossings[::2], crossings[1::2]):
                self.rect(int(left), y, max(1, int(right) - int(left) + 1), 1, color)

    def paste(self, other, x, y):
        for py in range(other.height):
            for px in range(other.width):
                color = other.pixels[py * other.width + px]
                if color[3]:
                    self.dot(x + px, y + py, color)

    def save(self, path):
        def chunk(kind, data):
            return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
        data = b''.join(b'\0' + bytes(c for pixel in self.pixels[y * self.width:(y + 1) * self.width] for c in pixel) for y in range(self.height))
        Path(path).write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', self.width, self.height, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(data, 9)) + chunk(b'IEND', b''))


SLATE = ('#20252f', '#343b47', '#4b5260', '#697079')
WOOD = ('#292623', '#4b3e31', '#67523b', '#877052')
LEAF = ('#1c2924', '#2b3b2d', '#3d4b35', '#566044')
BRASS = '#9a8460'
PULSE = '#8fa8a4'


def make_tiles():
    atlas = Pixels(256, 176)
    palettes = [
        ('#292f3c', '#242a35', '#353d49'),
        ('#2c3638', '#252e30', '#3a4647'),
        ('#302d3c', '#282631', '#403c4c'),
        ('#343c30', '#2d352b', '#414936'),
        ('#363b2f', '#2e3429', '#444936'),
        ('#3c3d32', '#33362d', '#494b3b'),
    ]
    for row, (base, shade, light) in enumerate(palettes):
        for variant in range(8):
            tile = Pixels(16, 16, base)
            if row < 3:
                tile.line((0, 15), (15, 15), shade)
                tile.line((15, 0), (15, 15), shade)
                tile.line((1, 1), (13, 1), light)
                if variant in (3, 6):
                    tile.line((5, 0), (7, 6), shade)
                    tile.line((7, 6), (4, 9), shade)
                    tile.line((7, 6), (11, 9), shade)
                if variant == 7:
                    tile.rect(3, 11, 4, 1, light)
            else:
                # Sparse tufts/chips; not a repeating high-contrast noise field.
                x, y = 3 + variant % 4 * 2, 3 + variant % 3 * 3
                tile.rect(x, y, 2, 1, light)
                tile.dot(x + 1, y - 1, light)
                tile.rect(11 - variant % 3, 12, 2, 1, shade)
            atlas.paste(tile, variant * 16, row * 16)
    # Four-edge masks: missing N/E/S/W neighbors use bits 1/2/4/8.
    edges = [('#6c604b', '#494638', '#83755a'), ('#686659', '#43483e', '#7e7c69'), ('#344b50', '#263d40', '#526668'), ('#3b4333', '#293329', '#536048'), ('#605a4c', '#3f4037', '#78705b')]
    for row, (base, shade, light) in enumerate(edges, 6):
        for mask in range(16):
            tile = Pixels(16, 16, base)
            if row in (7, 10):
                tile.line((0, 7), (15, 7), shade)
                tile.line((7, 0), (7, 7), shade)
                tile.line((12, 8), (12, 15), shade)
                tile.line((1, 1), (6, 1), light)
            elif row == 8:
                tile.line((2, 5), (8, 5), light)
                tile.line((10, 12), (14, 12), light)
            else:
                tile.rect(4, 5, 3, 1, light)
                tile.dot(12, 11, shade)
                tile.dot(6, 13, light)
            if mask & 1:
                tile.rect(0, 0, 16, 2, shade)
                tile.line((2, 2), (12, 2), light)
            if mask & 2:
                tile.rect(14, 0, 2, 16, shade)
            if mask & 4:
                tile.rect(0, 14, 16, 2, shade)
            if mask & 8:
                tile.rect(0, 0, 2, 16, shade)
                tile.line((2, 3), (2, 12), light)
            atlas.paste(tile, mask * 16, row * 16)
    atlas.save('art/environment/tilesets/veyra_terrain.png')
    for name, palette in [('ruin_wall', SLATE), ('boundary_hedge', LEAF), ('wood_grain', WOOD)]:
        tile = Pixels(16, 16, palette[1])
        if name == 'wood_grain':
            for y in (3, 8, 13):
                tile.line((0, y), (15, y), palette[0])
                tile.line((2, y + 1), (9, y + 1), palette[2])
        else:
            tile.line((0, 7), (15, 7), palette[0])
            tile.line((0, 15), (15, 15), palette[0])
            tile.line((8, 0), (8, 7), palette[0])
            tile.line((3, 8), (3, 15), palette[0])
            tile.line((1, 1), (6, 1), palette[2])
            tile.line((5, 9), (13, 9), palette[2])
            if name == 'boundary_hedge':
                tile.rect(10, 2, 3, 2, palette[3])
                tile.rect(2, 10, 2, 2, palette[3])
        tile.save('art/environment/tilesets/' + name + '.png')


PROPS = {}


def prop(name, width, height):
    image = Pixels(width, height)
    PROPS[name] = image
    return image


def stone_box(image, x, y, width, height, palette=SLATE):
    image.rect(x, y, width, height, palette[0])
    image.rect(x + 1, y + 1, width - 2, height - 3, palette[1])
    image.line((x + 2, y + 1), (x + width - 3, y + 1), palette[2])
    image.line((x + 1, y + 2), (x + 1, y + height - 4), palette[2])


def make_props():
    image = prop('ruin_column', 32, 72)
    stone_box(image, 1, 62, 30, 10)
    stone_box(image, 5, 9, 22, 53)
    stone_box(image, 2, 3, 28, 9)
    for y in (22, 38, 53):
        image.line((7, y), (24, y), SLATE[0])
    image.line((19, 13), (16, 26), SLATE[0])
    image.line((16, 26), (21, 31), SLATE[0])
    image.rect(7, 57, 4, 5, LEAF[2])
    image = prop('broken_column', 64, 16)
    for x, w, h in [(1, 18, 11), (20, 28, 15), (49, 14, 9)]:
        stone_box(image, x, 16 - h, w, h)
    image = prop('timber_brace', 12, 52)
    stone_box(image, 2, 0, 8, 52, WOOD)
    for y in (3, 29, 47):
        image.rect(0, y, 12, 3, '#353637')
        image.dot(2, y + 1, BRASS)
    image = prop('tree', 36, 40)
    image.poly([(4, 39), (6, 30), (14, 27), (24, 30), (32, 39)], WOOD[0])
    image.rect(14, 20, 9, 18, WOOD[1])
    image.line((15, 21), (15, 37), WOOD[2])
    for points, color in [([(2, 25), (0, 18), (7, 10), (5, 7), (13, 1), (25, 2), (32, 9), (35, 22), (29, 28), (10, 29)], LEAF[0]), ([(3, 20), (7, 11), (14, 4), (25, 5), (30, 12), (31, 23), (22, 26), (9, 24)], LEAF[1]), ([(7, 14), (12, 7), (20, 6), (25, 10), (20, 15), (12, 18)], LEAF[2])]:
        image.poly(points, color)
    image.line((10, 10), (16, 8), LEAF[3])
    image.line((22, 21), (27, 19), LEAF[2])
    image = prop('bench', 56, 18)
    stone_box(image, 1, 1, 54, 11, WOOD)
    image.line((3, 5), (52, 5), WOOD[0])
    image.rect(7, 12, 6, 6, WOOD[0])
    image.rect(43, 12, 6, 6, WOOD[0])
    image = prop('fence', 96, 16)
    image.rect(0, 4, 96, 4, WOOD[1])
    image.line((0, 4), (95, 4), WOOD[2])
    for x in range(2, 96, 18):
        stone_box(image, x, 0, 6, 16, WOOD)
    image = prop('coupling', 32, 32)
    stone_box(image, 1, 19, 30, 13)
    stone_box(image, 4, 5, 24, 17)
    image.rect(8, 8, 16, 10, '#27343a')
    image.line((10, 10), (17, 10), PULSE)
    image.line((17, 10), (17, 15), PULSE)
    image.rect(0, 15, 6, 5, WOOD[2])
    image.rect(27, 15, 5, 5, WOOD[2])
    for name, roof in [('workshop', '#51413a'), ('house', '#5c4940')]:
        image = prop(name, 96, 56)
        stone_box(image, 6, 16, 84, 40, WOOD)
        image.poly([(0, 18), (11, 1), (82, 1), (95, 18)], WOOD[0])
        image.poly([(4, 15), (13, 3), (80, 3), (90, 15)], roof)
        for y in (6, 10, 14):
            image.line((13, y), (80, y), WOOD[0])
        stone_box(image, 12, 34, 18, 13)
        image.rect(15, 36, 12, 7, '#8b8059')
        image.line((21, 36), (21, 43), WOOD[0])
        image.line((15, 40), (26, 40), WOOD[0])
        stone_box(image, 42, 28, 21, 28, WOOD)
        image.rect(46, 32, 13, 22, WOOD[0])
        image.dot(56, 44, BRASS)
        image.rect(4, 51, 88, 5, SLATE[1])
        image.rect(75, 24, 5, 23, WOOD[2])
        image.line((72, 29), (83, 29), BRASS)
    image = prop('stall', 72, 40)
    stone_box(image, 2, 22, 68, 18, WOOD)
    image.rect(6, 9, 4, 13, WOOD[0])
    image.rect(62, 9, 4, 13, WOOD[0])
    image.poly([(0, 10), (8, 0), (63, 0), (71, 10)], '#66544b')
    for x in range(10, 67, 12):
        image.rect(x, 2, 5, 8, '#7d6a56')
    for x in (14, 23, 32):
        image.rect(x, 19, 6, 3, '#a59164')
    stone_box(image, 45, 14, 14, 9, SLATE)
    image = prop('crates', 80, 32)
    for x, y, w, h in [(0, 10, 26, 22), (24, 0, 28, 32), (54, 14, 25, 18)]:
        stone_box(image, x, y, w, h, WOOD)
        image.line((x + 3, y + 3), (x + w - 4, y + h - 4), WOOD[2])
        image.line((x + w - 4, y + 3), (x + 3, y + h - 4), WOOD[0])
    for name, lit in [('lamp', False), ('lamp_warm', True)]:
        image = prop(name, 16, 56)
        stone_box(image, 4, 47, 8, 9)
        image.rect(6, 15, 4, 34, WOOD[1])
        image.line((6, 15), (6, 46), BRASS)
        stone_box(image, 0, 3, 16, 14, WOOD)
        image.rect(3, 6, 10, 8, '#ad9363' if lit else '#374447')
        image.line((8, 6), (8, 13), WOOD[0])
        image.rect(3, 1, 10, 2, WOOD[0])
    image = prop('sign', 32, 32)
    image.rect(13, 14, 6, 18, WOOD[0])
    stone_box(image, 0, 1, 32, 17, WOOD)
    image.line((5, 9), (24, 9), '#b6a581')
    image.line((20, 5), (24, 9), '#b6a581')
    image.line((20, 13), (24, 9), '#b6a581')
    image = prop('notice', 32, 40)
    image.rect(4, 26, 5, 14, WOOD[0])
    image.rect(23, 26, 5, 14, WOOD[0])
    stone_box(image, 0, 0, 32, 29, WOOD)
    image.rect(5, 4, 20, 19, '#a2987b')
    for y in (8, 12, 16):
        image.line((8, y), (22 if y != 12 else 18, y), WOOD[1])
    image = prop('mat', 64, 24)
    stone_box(image, 0, 7, 64, 17, WOOD)
    for y in range(10, 22, 3):
        image.line((3, y), (60, y), WOOD[2])
    image.rect(8, 2, 25, 7, '#666a65')
    stone_box(image, 42, 1, 12, 11)
    image = prop('pedestal', 40, 32)
    image.poly([(0, 26), (6, 19), (32, 19), (39, 26), (33, 31), (6, 31)], SLATE[0])
    stone_box(image, 6, 8, 28, 17)
    image.poly([(4, 9), (12, 1), (29, 1), (35, 9), (26, 15), (12, 15)], SLATE[2])
    image.poly([(14, 7), (20, 3), (26, 7), (20, 11)], '#4f7376')
    image.line((20, 11), (20, 19), PULSE)
    image = prop('tablet', 32, 32)
    stone_box(image, 1, 10, 30, 22)
    image.poly([(5, 11), (7, 1), (23, 2), (28, 11)], SLATE[2])
    for y in (17, 21, 25):
        image.line((7, y), (24, y), '#808880')
    image.line((16, 1), (13, 10), SLATE[0])
    image = prop('basin', 48, 24)
    image.poly([(0, 10), (7, 2), (39, 2), (47, 10), (40, 23), (7, 23)], SLATE[0])
    image.poly([(3, 10), (10, 5), (37, 5), (44, 10), (37, 17), (10, 17)], SLATE[2])
    image.poly([(8, 10), (14, 7), (33, 7), (39, 10), (33, 14), (14, 14)], '#3c5b64')
    image.line((14, 9), (27, 9), '#6b8890')
    image = prop('mural', 128, 56)
    stone_box(image, 0, 0, 128, 56)
    stone_box(image, 5, 5, 118, 45)
    image.poly([(49, 17), (64, 7), (80, 17), (64, 29)], '#7c8986')
    for x in (35, 64, 93):
        image.rect(x - 3, 35, 6, 10, '#899082')
        image.rect(x - 2, 31, 4, 4, '#899082')
    image.line((17, 10), (21, 27), SLATE[0])
    image.line((21, 27), (16, 33), SLATE[0])
    image = prop('mural_covered', 128, 56)
    stone_box(image, 0, 0, 128, 56)
    image.rect(5, 6, 118, 44, '#383540')
    for x in (20, 53, 85, 110):
        image.line((x, 9), (x + 2, 46), '#2e2c35')
    image = prop('gate', 48, 40)
    stone_box(image, 0, 0, 10, 40)
    stone_box(image, 38, 0, 10, 40)
    stone_box(image, 6, 0, 36, 10)
    image.rect(17, 4, 14, 2, PULSE)
    closed = prop('gate_closed', 48, 40)
    closed.paste(image, 0, 0)
    stone_box(closed, 10, 10, 28, 30)
    closed.line((24, 12), (24, 37), '#567073')
    image = prop('shard', 24, 32)
    image.poly([(12, 0), (22, 17), (12, 30), (1, 17)], '#334e54')
    image.poly([(12, 3), (18, 16), (12, 25), (7, 17)], '#82a4a8')
    image.line((12, 4), (12, 23), '#b3c0b7')
    image = prop('conduit', 48, 16)
    stone_box(image, 0, 4, 48, 12)
    image.line((2, 8), (45, 8), '#647e7c')
    for x in (8, 31):
        image.rect(x, 2, 5, 14, WOOD[2])
        image.dot(x + 2, 4, BRASS)
    for name, image in PROPS.items():
        image.save('art/environment/props/' + name + '.png')
        frames = f'''[gd_resource type="SpriteFrames" format=3]
[ext_resource type="Texture2D" path="res://art/environment/props/{name}.png" id="1"]
[resource]
animations = [{{"frames": [{{"duration": 1.0, "texture": ExtResource("1")}}], "loop": true, "name": &"idle_down", "speed": 1.0}}]
'''
        Path('art/environment/props/' + name + '_frames.tres').write_text(frames, encoding='utf-8')


def make_residents():
    sheet = Pixels(96, 48)
    for index, coat in enumerate(['#7b6651', '#687471', '#656179']):
        npc = Pixels(32, 48)
        # Small horned monster with a broad head, visible muzzle, work clothes.
        npc.poly([(5, 16), (3, 8), (8, 10), (11, 7), (21, 7), (24, 10), (29, 8), (27, 16), (25, 23), (8, 23)], '#27272b')
        npc.poly([(7, 16), (8, 11), (14, 10), (22, 11), (25, 16), (23, 22), (10, 22)], '#8a897b')
        npc.rect(10, 17, 12, 6, '#b0a58c')
        npc.dot(11, 15, '#20242b')
        npc.dot(21, 15, '#20242b')
        npc.rect(14, 18, 4, 2, '#45403b')
        npc.rect(9, 24, 15, 15, '#27272b')
        npc.rect(10, 24, 13, 13, coat)
        npc.rect(5, 26, 5, 10, coat)
        npc.rect(23, 26, 4, 10, coat)
        npc.rect(5, 35, 5, 3, '#8a897b')
        npc.rect(23, 35, 4, 3, '#8a897b')
        npc.rect(10, 39, 5, 6, '#34353d')
        npc.rect(19, 39, 5, 6, '#34353d')
        npc.rect(9, 44, 7, 3, '#20242b')
        npc.rect(18, 44, 8, 3, '#20242b')
        if index == 0:
            npc.rect(13, 25, 7, 12, '#a79c7f')  # Stall apron.
        elif index == 1:
            npc.rect(8, 8, 18, 3, '#8a7c5c')  # Work cap.
            npc.rect(13, 24, 2, 13, '#9c906d')
        else:
            npc.line((11, 24), (22, 36), '#a0916f')  # Courier strap.
            npc.rect(23, 30, 6, 9, '#574939')
        sheet.paste(npc, index * 32, 0)
        name = ['apron', 'worker', 'courier'][index]
        Path('art/characters/monsters/generic_residents/' + name + '_frames.tres').write_text(f'''[gd_resource type="SpriteFrames" format=3]
[ext_resource type="Texture2D" path="res://art/characters/monsters/generic_residents/residents.png" id="1"]
[sub_resource type="AtlasTexture" id="Frame"]
atlas = ExtResource("1")
region = Rect2({index * 32}, 0, 32, 48)
[resource]
animations = [{{"frames": [{{"duration": 1.0, "texture": SubResource("Frame")}}], "loop": true, "name": &"idle_down", "speed": 1.0}}]
''', encoding='utf-8')
    sheet.save('art/characters/monsters/generic_residents/residents.png')


if __name__ == '__main__':
    make_tiles()
    make_props()
    make_residents()
    print('Authored terrain atlas, 25 reusable props and three generic resident variants.')
