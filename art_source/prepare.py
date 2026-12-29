"""Builds the game-sized sprites in game/assets/sprites from the originals in this folder.
Run from the repository root:  python art_source/prepare.py"""
from PIL import Image, ImageChops, ImageDraw, ImageFilter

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


def solid_shape(bottle):
    """The bottle's silhouette with the see-through glass filled in."""
    w, h = bottle.size
    solid = bottle.getchannel("A").point(lambda v: 255 if v > 200 else 0)
    shape = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(shape)
    for y in range(h):
        box = solid.crop((0, y, w, y + 1)).getbbox()
        if box:
            draw.line([(box[0], y), (box[2] - 1, y)], fill=255)
    return shape


def label_band(bottle, top, bottom):
    """A wrap-around label: a curved band cut to the bottle's outline. White, so the game can tint it."""
    w, h = bottle.size
    inside = solid_shape(bottle).filter(ImageFilter.MinFilter(int(w * 0.04) | 1))  # inside the dark outline
    band = Image.new("L", (w, h), 0)
    trim_lines = Image.new("L", (w, h), 0)
    sag = h * 0.025

    def curve(at):
        return [(x, h * at + sag * (1 - (2 * x / w - 1) ** 2)) for x in range(-2, w + 3)]

    ImageDraw.Draw(band).polygon(curve(top) + curve(bottom)[::-1], fill=255)
    for at in (top + 0.014, bottom - 0.014):
        ImageDraw.Draw(trim_lines).line(curve(at), fill=255, width=max(3, int(h * 0.014)))
    image = Image.new("RGB", (w, h), (255, 255, 255))
    image.paste((150, 150, 150), (0, 0), trim_lines)
    image.putalpha(ImageChops.multiply(band, inside))
    return image


def frosted(bottle):
    """The same bottle behind frosted glass, for the one waiting in line."""
    w = bottle.width
    blurred = bottle.filter(ImageFilter.GaussianBlur(w / 45))
    milk = Image.new("RGB", bottle.size, (214, 222, 244))
    color = Image.blend(blurred.convert("RGB"), milk, 0.5)
    cover = solid_shape(bottle).point(lambda v: v * 225 // 255).filter(ImageFilter.GaussianBlur(w / 90))
    color.putalpha(ImageChops.lighter(blurred.getchannel("A"), cover))
    return color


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
scale = 550 / pieces[2].height
bands = ((0.53, 0.83), (0.50, 0.80), (0.49, 0.77))
for number, (piece, shoulder, band) in enumerate(zip(pieces, (0.34, 0.31, 0.29), bands), 1):
    save(piece, "bottle_%d.png" % number, scale)
    save(label_band(piece, *band), "bottle_%d_label.png" % number, scale)
    save(frosted(piece), "bottle_%d_frosted.png" % number, scale)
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
