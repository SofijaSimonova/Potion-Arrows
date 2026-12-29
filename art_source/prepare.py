"""Builds the game-sized sprites in game/assets/sprites from the originals in this folder.
Run from the repository root:  python art_source/prepare.py"""
from PIL import Image, ImageDraw, ImageFilter

OUT = "game/assets/sprites/"


def trim(image):
    return image.crop(image.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())


def liquid_mask(bottle, shoulder, inset):
    """White shape of the inside of a bottle, from just under the neck to the base."""
    w, h = bottle.size
    solid = bottle.getchannel("A").point(lambda v: 255 if v > 200 else 0)
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    for y in range(int(h * shoulder), int(h * 0.945)):
        box = solid.crop((0, y, w, y + 1)).getbbox()
        if box and box[2] - box[0] > w * 0.3:
            draw.line([(box[0] + w * inset, y), (box[2] - w * inset, y)], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(w / 200))
    white = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    white.putalpha(mask)
    return white


def save(image, name, scale):
    size = (round(image.width * scale), round(image.height * scale))
    image.resize(size, Image.LANCZOS).save(OUT + name, optimize=True)
    print(name, size)


# Round bottle for the potions on the board.
small = trim(Image.open("art_source/bottle_round.png").convert("RGBA"))
save(small, "potion.png", 300 / small.height)
save(liquid_mask(small, 0.36, 0.075), "potion_liquid.png", 300 / small.height)

# The three queue bottles share one scale, so their proportions are kept.
sheet = Image.open("art_source/bottles_by_size.png").convert("RGBA")
pieces = [trim(sheet.crop(box)) for box in ((0, 0, 516, 1024), (516, 0, 1008, 1024), (1008, 0, 1536, 1024))]
scale = 480 / pieces[2].height
for number, (piece, shoulder) in enumerate(zip(pieces, (0.34, 0.31, 0.29)), 1):
    save(piece, "bottle_%d.png" % number, scale)
    save(liquid_mask(piece, shoulder, 0.11), "bottle_%d_liquid.png" % number, scale)

# One arrow, pointing up; the game rotates it for the other directions.
S = 1024
arrow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
points = [(512, 70), (930, 500), (665, 500), (665, 930), (359, 930), (359, 500), (94, 500)]
draw = ImageDraw.Draw(arrow)
draw.line(points + points[:2], fill=(20, 16, 48, 255), width=104, joint="curve")
draw.polygon(points, fill=(255, 255, 255, 255))
draw.line(points + points[:2], fill=(20, 16, 48, 255), width=34, joint="curve")
save(arrow, "arrow.png", 160 / S)

Image.open("art_source/background.png").convert("RGB").save(OUT + "background.png", optimize=True)
