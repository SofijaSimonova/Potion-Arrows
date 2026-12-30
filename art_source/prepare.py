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


def split_cork(bottle, lip_at):
    """(the glass with its mouth open, the cork) on canvases the size of the bottle."""
    w, h = bottle.size
    pixels = bottle.load()

    def orange(x, y):
        r, g, b, a = pixels[x, y]
        return a > 60 and r > g > b and r - b > 35

    def width(y):
        box = bottle.getchannel("A").crop((0, y, w, y + 1)).point(lambda v: 255 if v > 200 else 0).getbbox()
        return box[2] - box[0] if box else 0

    cork_width = width(int(h * 0.03))
    lip = int(h * lip_at)  # top of the glass lip
    inside = Image.new("L", (w, h), 0)  # cork seen through the neck
    for y in range(lip, int(h * 0.24)):
        for x in range(int(w * 0.2), int(w * 0.8)):
            if orange(x, y):
                inside.putpixel((x, y), 255)
    inside = inside.filter(ImageFilter.MaxFilter(3))
    whole = inside.copy()
    ImageDraw.Draw(whole).rectangle((0, 0, w, lip), fill=255)

    # The cork sprite is its visible top plus a plug rebuilt from the same texture,
    # which is cleaner than lifting what shows through the glass.
    top = bottle.crop((0, 0, w, h)).copy()
    across = bottle.getchannel("A").crop((0, int(h * 0.015), w, int(h * 0.022))).point(
        lambda v: 255 if v > 200 else 0).getbbox()
    keep = Image.new("L", (w, h), 0)
    ImageDraw.Draw(keep).rectangle((across[0] - 1, 0, across[2], lip - 1), fill=255)
    top.putalpha(ImageChops.multiply(bottle.getchannel("A"), keep))
    plug_width, depth = int(cork_width * 0.8), int(h * 0.05)
    left = (across[0] + across[2] - plug_width) // 2
    plug = top.crop((across[0] + 6, lip - depth, across[2] - 6, lip - 2)).resize((plug_width, depth), Image.LANCZOS)
    shape = Image.new("L", (plug_width, depth), 0)
    ImageDraw.Draw(shape).rounded_rectangle((0, -depth, plug_width - 1, depth - 1), radius=depth // 2, fill=255)
    edged = Image.new("RGBA", (plug_width, depth), (30, 14, 20, 255))
    inner = shape.filter(ImageFilter.MinFilter(5))
    edged.paste(plug.convert("RGB").point(lambda v: v * 8 // 10), (0, 0), inner)
    edged.putalpha(shape)
    cork = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cork.alpha_composite(edged, (left, lip - 3))
    cork.alpha_composite(top)
    # Where the cork was, the neck now shows dim glass.
    shade = bottle.convert("L")
    glass = Image.merge("RGB", [shade.point(lambda v, lo=lo, hi=hi: lo + v * (hi - lo) // 255)
                                for lo, hi in ((30, 170), (38, 190), (90, 250))])
    body = bottle.convert("RGB")
    body.paste(glass, (0, 0), inside)
    alpha = bottle.getchannel("A").copy()
    ImageDraw.Draw(alpha).rectangle((0, 0, w, lip - 1), fill=0)
    body.putalpha(alpha)
    rim = inside.crop((0, lip, w, lip + 6)).getbbox()
    mouth = (rim[0], lip - int(h * 0.012), rim[2], lip + int(h * 0.028))
    ImageDraw.Draw(body).ellipse(mouth, fill=(24, 22, 60, 255), outline=(170, 195, 255, 255), width=2)
    return body, cork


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
    body, cork = split_cork(piece, (0.102, 0.093, 0.090)[number - 1])
    save(body, "bottle_%d_open.png" % number, scale)
    save(cork, "bottle_%d_cork.png" % number, scale)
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

Image.open("art_source/background.png").convert("RGB").transpose(Image.FLIP_LEFT_RIGHT).save(OUT + "background.png", optimize=True)
