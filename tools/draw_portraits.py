#!/usr/bin/env python3
"""Draw every student's portraits (original art) into assets/portraits/, and the
full-body fighters for the duel scene into assets/fighters/, as SVG."""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets"
INK = "#2b1a22"


def mirror(shape):
    return f'<g transform="translate(512 0) scale(-1 1)">{shape}</g>'


def path(d, fill="none", stroke=INK, width=0, extra=""):
    line = f'stroke="{stroke}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"' if width else ""
    return f'<path d="{d}" fill="{fill}" {line} {extra}/>'


DEFS = '''<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#27466f"/><stop offset="1" stop-color="#6fa3b8"/></linearGradient>
<linearGradient id="hair" gradientUnits="userSpaceOnUse" x1="0" y1="60" x2="0" y2="420"><stop offset="0" stop-color="#5b3040"/><stop offset="0.55" stop-color="#84473f"/><stop offset="1" stop-color="#d79a62"/></linearGradient>
<linearGradient id="back" gradientUnits="userSpaceOnUse" x1="0" y1="80" x2="0" y2="440"><stop offset="0" stop-color="#3b202e"/><stop offset="1" stop-color="#6d3a37"/></linearGradient>
<linearGradient id="skin" gradientUnits="userSpaceOnUse" x1="0" y1="180" x2="0" y2="400"><stop offset="0" stop-color="#f3c4a2"/><stop offset="0.35" stop-color="#fcdcc0"/><stop offset="1" stop-color="#f9d0b0"/></linearGradient>
<linearGradient id="iris" gradientUnits="userSpaceOnUse" x1="0" y1="248" x2="0" y2="306"><stop offset="0" stop-color="#0c3f4a"/><stop offset="0.5" stop-color="#1f8a86"/><stop offset="1" stop-color="#8ff0cf"/></linearGradient>
<linearGradient id="coat" gradientUnits="userSpaceOnUse" x1="0" y1="400" x2="0" y2="512"><stop offset="0" stop-color="#2d4a80"/><stop offset="1" stop-color="#1b2c55"/></linearGradient>
</defs>'''

BACKDROP = '<rect width="512" height="512" fill="url(#sky)"/>' + "".join(
    path(f"M0 {y} Q128 {y-22} 256 {y} T512 {y} V512 H0Z", f"rgba(255,255,255,{a})") for y, a in ((330, .07), (380, .08), (430, .09)))

HAIR_BACK = path("M256 62 C150 58 116 140 118 232 C119 300 108 352 126 408 C150 398 166 392 178 372 L334 372 C346 392 362 398 386 408 "
                 "C404 352 393 300 394 232 C396 140 362 58 256 62Z", "url(#back)", INK, 4)

BODY = (
    path("M40 512 C48 446 120 424 206 404 L306 404 C392 424 464 446 472 512Z", "url(#coat)", INK, 4)
    + path("M222 350 L220 408 Q256 446 292 408 L290 350Z", "#efb994", INK, 3)
    + path("M222 366 Q256 408 290 362 L290 350 L222 350Z", "#d8937a")
    + path("M216 396 L178 420 L232 486 L256 440Z", "#f7f3ea", INK, 3.5) + mirror(path("M216 396 L178 420 L232 486 L256 440Z", "#f7f3ea", INK, 3.5))
    + path("M256 440 L236 466 L250 512 H262 L276 466Z", "#c8433f", INK, 3)
    + path("M108 432 L176 512", "none", "#8a5a34", 20) + path("M108 432 L176 512", "none", "#b98048", 11)
    + path("M362 446 q26 -6 42 8", "none", "#e6bd5a", 5) + path("M366 458 q24 -4 38 8", "none", "#e6bd5a", 5)
)

EAR = path("M166 262 C146 246 140 276 152 298 C158 312 168 314 174 306Z", "url(#skin)", INK, 3.5) + path("M160 270 q-8 10 4 26", "none", "#d8937a", 3)
FACE = path("M164 200 C160 262 164 304 186 336 C206 364 236 384 256 386 C276 384 306 364 326 336 C348 304 352 262 348 200 "
            "C330 140 182 140 164 200Z", "url(#skin)", INK, 4)
BLUSH = '<ellipse cx="196" cy="318" rx="20" ry="9" fill="#ee8f7e" opacity="0.38"/><ellipse cx="316" cy="318" rx="20" ry="9" fill="#ee8f7e" opacity="0.38"/>'
FRECKLES = "".join(f'<circle cx="{x}" cy="{y}" r="2" fill="#c47a5c"/>' for x, y in ((188, 311), (199, 316), (208, 309), (304, 309), (313, 316), (324, 311)))
NOSE = path("M255 312 l-5 9 l7 2", "none", "#b9705a", 3)
HAIR_SHADOW = path("M166 214 C190 262 214 226 224 208 C236 246 262 250 276 210 C292 250 330 250 346 214 L340 170 L172 170Z", "#e0a184", extra='opacity="0.55"')

HAIR_FRONT = (
    path("M256 54 C168 50 124 118 134 214 C136 262 128 306 144 356 C158 338 170 316 170 284 C168 252 172 232 184 212 "
         "C186 230 190 244 200 256 C206 226 220 204 238 186 C234 212 240 234 254 250 C262 222 280 200 292 180 "
         "C300 208 318 232 338 246 C336 226 336 214 334 204 C346 228 346 262 344 286 C344 316 356 340 368 354 "
         "C386 306 374 262 378 214 C388 118 344 50 256 54Z", "url(#hair)", INK, 4)
    + path("M238 186 C222 150 226 110 250 76", "none", "#4a2632", 3.5) + path("M292 180 C304 146 300 112 280 80", "none", "#4a2632", 3.5)
    + path("M184 212 C172 176 178 132 208 100", "none", "#4a2632", 3) + path("M334 204 C346 172 340 130 314 98", "none", "#4a2632", 3)
    + path("M166 150 C186 130 206 124 222 128 C204 136 184 148 170 170Z", "#c98468", extra='opacity="0.75"')
    + path("M240 122 C254 116 268 118 280 126 C266 126 250 130 238 140Z", "#c98468", extra='opacity="0.75"')
    + path("M308 126 C326 130 342 146 348 168 C334 150 320 140 304 136Z", "#c98468", extra='opacity="0.75"')
    + path("M252 56 C240 34 262 22 286 28 C272 34 268 44 272 58", "url(#hair)", INK, 3.5)
)

# A side braid tied with ferry rope and a small brass bell.
BRAID = "".join(
    path(f"M{x-19} {y} C{x-22} {y+20} {x-8} {y+32} {x+2} {y+34} C{x+16} {y+28} {x+24} {y+14} {x+18} {y-2} C{x+6} {y+8} {x-8} {y+8} {x-19} {y}Z", "url(#hair)", INK, 3.5)
    + path(f"M{x-10} {y+12} Q{x} {y+22} {x+12} {y+8}", "none", "#5b3040", 2.5)
    for x, y in ((372, 338), (378, 366), (380, 394), (376, 422))
) + path("M356 452 q20 9 38 -1", "none", INK, 13) + path("M356 452 q20 9 38 -1", "none", "#f0e2b8", 7) + (
    path("M362 460 C354 486 362 502 376 508 C392 500 396 484 390 458Z", "#d79a62", INK, 3.5)
    + '<circle cx="398" cy="466" r="10" fill="#e6bd5a" stroke="#2b1a22" stroke-width="3"/><path d="M392 468 h12" stroke="#2b1a22" stroke-width="2.5"/>')


def open_eye(lid=0, lashes=True):
    """Left eye. `lid` lowers the upper lid for a sharper look."""
    top = 246 + lid
    return (
        path(f"M184 280 C186 {top+4} 202 {top} 214 {top} C230 {top} 240 {top+12} 240 284 C236 304 224 310 212 310 C198 310 188 300 184 280Z", "#fffaf5")
        + f'<ellipse cx="214" cy="279" rx="18.5" ry="{29-lid*0.5}" fill="url(#iris)" stroke="#0b2c36" stroke-width="3"/>'
        + '<ellipse cx="214" cy="277" rx="7.5" ry="13" fill="#071d26"/>'
        + path(f"M176 274 C182 {top-2} 202 {top-8} 216 {top-7} C234 {top-6} 243 {top+10} 243 {top+27} C236 {top+9} 226 {top+3} 212 {top+3} C198 {top+3} 188 {top+14} 176 274Z", INK)
        + (path(f"M180 268 l-10 -7 M184 {top+12} l-8 -9", "none", INK, 4) if lashes else "")
        + path("M200 312 q13 4 26 -3", "none", "#8a4a42", 2.5)
        + path(f"M192 {top-15} Q212 {top-24} 236 {top-13}", "none", "#c98a70", 2.5))


def shine(x):
    """Light in the eye at `x`. Not mirrored, so both eyes catch the same light."""
    return f'<ellipse cx="{x+7}" cy="266" rx="6.5" ry="8.5" fill="#fff"/><circle cx="{x-8}" cy="296" r="4" fill="#e9fff6"/>'


SHUT_EYE = path("M182 272 L236 290 L186 302", "none", INK, 6.5)


def brow(d):
    return path(d, "none", "#4a2632", 7)


EXPRESSIONS = {
    "calm": open_eye() + mirror(open_eye()) + shine(214) + shine(298) + brow("M182 224 Q206 211 236 221") + mirror(brow("M182 224 Q206 211 236 221"))
        + path("M234 346 Q256 361 280 343", "none", "#7c2f33", 4) + path("M248 366 h16", "none", "#d8937a", 3),
    "hurt": SHUT_EYE + mirror(open_eye(8)) + shine(298) + brow("M184 246 Q206 238 238 252") + mirror(brow("M182 236 Q208 220 240 214"))
        + path("M230 342 Q256 332 282 346 Q280 362 256 360 Q234 360 230 342Z", "#fffaf5", "#7c2f33", 4)
        + path("M231 350 Q256 346 281 353 M246 338 v21 M264 338 v22", "none", "#7c2f33", 2.5)
        + path("M304 330 l26 -12 M310 340 l22 -10", "none", "#c8433f", 4.5)
        + path("M178 306 q-11 18 0 24 q11 -5 0 -24Z", "#d4f1ff", "#5b9ab8", 2.5),
    "triumph": open_eye(5) + mirror(open_eye(5)) + shine(214) + shine(298) + brow("M180 220 Q208 214 240 233") + mirror(brow("M180 220 Q208 214 240 233"))
        + path("M224 335 Q256 344 290 332 Q286 368 256 371 Q230 368 224 335Z", "#8f2b35", INK, 4)
        + path("M229 338 Q256 346 285 335 L283 345 Q256 354 231 347Z", "#fffaf5") + path("M240 363 Q256 353 272 362 Q256 372 240 363Z", "#ee8f7e"),
}

# Each student is a set of layers, back to front. Portraits use all of them;
# the full-body fighters reuse the hair and head on a small body.
MARIS = {"defs": DEFS, "scene": [BACKDROP], "back": [HAIR_BACK], "body": [BODY],
         "head": [EAR, mirror(EAR), FACE, BLUSH, FRECKLES, NOSE, HAIR_SHADOW], "looks": EXPRESSIONS, "front": [HAIR_FRONT, BRAID]}


# --- Shared by the other students ---

def gradient(name, y0, y1, *colors):
    stops = "".join(f'<stop offset="{i / (len(colors) - 1):g}" stop-color="{c}"/>' for i, c in enumerate(colors))
    return f'<linearGradient id="{name}" gradientUnits="userSpaceOnUse" x1="0" y1="{y0}" x2="0" y2="{y1}">{stops}</linearGradient>'


def defs(sky, hair, skin, iris):
    return ("<defs>" + gradient("sky", 0, 512, *sky) + gradient("hair", 60, 420, *hair) + gradient("skin", 180, 400, *skin)
            + gradient("iris", 248, 306, *iris) + gradient("coat", 400, 512, "#2d4a80", "#1b2c55") + "</defs>")


def both(shape):
    return shape + mirror(shape)


def strands(points, bend=0.12):
    """A closed shape with gently curved edges, for spiky hair."""
    d = f"M{points[0][0]} {points[0][1]}"
    for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
        d += f" Q{(x0+x1)/2 - (y1-y0)*bend:.0f} {(y0+y1)/2 + (x1-x0)*bend:.0f} {x1} {y1}"
    return d + "Z"


def coat(half_width, neck, shade):
    """The academy coat, white collar and red tie, with a neck above it."""
    w, x = half_width, 256 - neck
    return (path(f"M{256-w} 512 C{264-w} 446 {330-w} 424 206 404 L306 404 C{182+w} 424 {248+w} 446 {256+w} 512Z", "url(#coat)", INK, 4)
            + path(f"M{x} 340 L{x-2} 408 Q256 446 {514-x} 408 L{512-x} 340Z", "url(#skin)", INK, 3)
            + path(f"M{x+1} 366 Q256 410 {511-x} 362 L{511-x} 344 L{x+1} 344Z", shade, extra='opacity="0.8"')
            + both(path("M216 396 L178 420 L232 486 L256 440Z", "#f7f3ea", INK, 3.5))
            + path("M256 440 L236 466 L250 512 H262 L276 466Z", "#c8433f", INK, 3))


def cheeks(color, opacity):
    return both(f'<ellipse cx="196" cy="318" rx="20" ry="9" fill="{color}" opacity="{opacity}"/>')


HAPPY_EYE = path("M182 288 Q212 246 242 288", "none", INK, 7)
SWEAT = path("M178 306 q-11 18 0 24 q11 -5 0 -24Z", "#d4f1ff", "#5b9ab8", 2.5)
TEETH = (path("M230 342 Q256 332 282 346 Q280 362 256 360 Q234 360 230 342Z", "#fffaf5", "#5c2228", 4)
         + path("M231 350 Q256 346 281 353 M246 338 v21 M264 338 v22", "none", "#5c2228", 2.5))


def grin(width):
    a, b = 256 - width, 256 + width
    return (path(f"M{a} 334 Q256 344 {b} 334 Q{b-6} 370 256 372 Q{a+6} 370 {a} 334Z", "#8f2b35", INK, 4)
            + path(f"M{a+5} 337 Q256 346 {b-5} 337 L{b-8} 347 Q256 355 {a+8} 347Z", "#fffaf5"))


def thick_brow(d, color, width=7):
    return path(d, "none", color, width)


def sad(lid, lashes, brow, width):
    """Lowered eyes, worried brows and a small frown, for conversations."""
    return (both(open_eye(lid, lashes)) + shine(214) + shine(298) + both(path("M182 240 Q210 234 238 218", "none", brow, width))
            + path("M236 355 Q256 344 276 355", "none", "#7c2f33", 4.5))


# --- Odo: broad, calm, curls and a steel collar ---

def odo():
    lid = 9
    eyes = both(open_eye(lid, False)) + shine(214) + shine(298)
    curls = [(158, 214, 24), (150, 180, 26), (160, 146, 28), (182, 116, 30), (214, 96, 31), (250, 88, 32), (288, 92, 31), (322, 110, 30),
             (346, 140, 28), (360, 176, 26), (354, 212, 24), (190, 168, 26), (222, 160, 28), (258, 158, 28), (294, 160, 28), (324, 168, 26),
             (204, 132, 30), (256, 126, 34), (308, 132, 30)]
    hair = ("".join(f'<circle cx="{x}" cy="{y}" r="{r+4}" fill="{INK}"/>' for x, y, r in curls)
            + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#hair)"/>' for x, y, r in curls)
            + "".join(path(f"M{x-r*0.5:.0f} {y} a{r*0.5:.0f} {r*0.5:.0f} 0 0 1 {r*0.8:.0f} {-r*0.35:.0f}", "none", "#7a5a50", 3.5) for x, y, r in curls[2:10] + curls[16:]))
    face = path("M158 200 C154 262 156 312 176 344 C196 376 230 394 256 395 C282 394 316 376 336 344 C356 312 358 262 354 200 "
                "C330 140 182 140 158 200Z", "url(#skin)", INK, 4)
    ear = path("M162 262 C142 246 134 276 146 298 C152 312 164 314 170 306Z", "url(#skin)", INK, 3.5) + path("M156 270 q-8 10 4 26", "none", "#7c452d", 3)
    steel = (both(path("M20 512 C18 452 62 422 124 418 C158 424 172 462 168 512Z", "#8d9bab", INK, 4)
                  + path("M36 470 C58 442 96 434 146 442", "none", "#c9d4de", 6) + path("M26 496 C60 474 110 468 166 480", "none", "#5d6a7a", 4)
                  + '<circle cx="132" cy="456" r="6" fill="#e6bd5a" stroke="#2b1a22" stroke-width="2.5"/>'))
    layers = {"defs": defs(("#8a4f2c", "#e0a860"), ("#2a1c20", "#46302e"), ("#8a5236", "#a9683f", "#9c5d39"), ("#3a1c08", "#9a5a1c", "#f0b84e")),
              "scene": [BACKDROP], "back": [], "body": [coat(232, 48, "#5e3322"), steel], "head": [both(ear), face, cheeks("#c05a3c", 0.35),
            path("M246 306 q-8 14 2 17 q9 4 18 -1", "none", "#6b3622", 3.5)]}
    scar = path("M318 208 l-12 26", "none", "#c98a66", 5)
    brow = "#241619"
    looks = {
        "calm": eyes + both(thick_brow("M180 228 Q206 214 238 226", brow, 11)) + scar + path("M230 348 Q256 362 282 348", "none", "#5c2228", 4.5),
        "hurt": both(open_eye(15, False)) + shine(214) + shine(298) + both(thick_brow("M180 226 Q208 226 240 246", brow, 11)) + scar + TEETH + SWEAT
                + path("M306 322 l28 -10 M312 334 l22 -8", "none", "#e2604f", 4.5),
        "triumph": both(HAPPY_EYE) + both(thick_brow("M178 222 Q206 200 238 216", brow, 11)) + scar + grin(38),
    }
    looks["sad"] = sad(14, False, brow, 11) + scar
    return layers | {"looks": looks, "front": [hair]}


# --- Pell: lean, windblown, a green scarf and a feather ---

def pell():
    hair_points = [(160, 292), (146, 244), (124, 250), (138, 202), (108, 192), (144, 156), (128, 120), (172, 118), (182, 72), (222, 90),
                   (258, 46), (280, 84), (326, 62), (330, 104), (378, 106), (364, 148), (404, 178), (372, 200), (388, 246), (364, 242), (352, 292),
                   (342, 224), (316, 244), (306, 204), (262, 250), (252, 198), (222, 238), (212, 204), (186, 246), (178, 222)]
    hair = (path(strands(hair_points), "url(#hair)", INK, 4)
            + path("M252 198 C246 160 252 120 262 92 M306 204 C314 168 308 132 296 108 M212 204 C200 172 204 138 220 112", "none", "#8c6236", 3.5)
            + path("M170 160 C190 136 212 130 232 134 C208 142 190 156 176 178Z M282 132 C310 132 334 146 346 170 C324 152 304 144 280 144Z", "#fbe9b4", extra='opacity="0.8"'))
    face = path("M166 200 C162 260 166 300 190 334 C212 364 240 386 256 388 C272 386 300 364 322 334 C346 300 350 260 346 200 "
                "C330 140 182 140 166 200Z", "url(#skin)", INK, 4)
    scarf = (path("M146 424 C180 392 214 404 256 418 C298 404 332 392 366 424 C376 456 330 476 256 478 C182 476 136 456 146 424Z", "#3f7d4e", INK, 4)
             + path("M164 436 C200 424 226 440 256 444 C290 440 316 424 348 436 M190 458 C226 462 286 462 322 456", "none", "#2a5a3a", 4)
             + path("M300 466 L286 512 H344 L332 458Z", "#4c9160", INK, 4) + path("M310 476 l-6 36 M322 470 l4 42", "none", "#2a5a3a", 3))
    strap = path("M396 432 L330 512", "none", INK, 24) + path("M396 432 L330 512", "none", "#8a5a34", 16)
    feather = (path("M366 210 C400 192 428 150 430 104 C398 116 366 152 360 200Z", "#e8573f", INK, 3.5)
               + path("M364 206 C382 178 402 148 424 114", "none", "#fbe9b4", 3) + path("M392 164 l22 -2 M382 178 l20 2", "none", INK, 2.5))
    brow, skin_line = "#8c6236", "#b9705a"
    lid = 13
    left, right = open_eye(lid, False), mirror(open_eye(lid, False))
    glow = shine(214) + shine(298)
    layers = {"defs": defs(("#1f4a3c", "#8dbb7c"), ("#f0cf86", "#d9a75a", "#b57f42"), ("#eebd94", "#f8d2ae", "#f3c49c"), ("#2f4a10", "#7a9a22", "#e6ee7a")),
              "scene": [BACKDROP], "back": [], "body": [coat(208, 34, "#cf8a68"), strap, scarf], "head": [both(EAR), face, cheeks("#ee8f7e", 0.28),
            path("M255 310 l-6 11 l8 2", "none", skin_line, 3)]}
    looks = {
        "calm": left + right + glow + thick_brow("M182 232 Q206 224 238 232", brow) + mirror(thick_brow("M182 216 Q208 200 238 216", brow))
                + path("M232 350 Q262 358 286 338", "none", "#7c2f33", 4) + path("M286 334 q6 3 6 9", "none", "#7c2f33", 3),
        "hurt": SHUT_EYE + mirror(open_eye(10, False)) + shine(298) + thick_brow("M184 246 Q206 238 238 252", brow)
                + mirror(thick_brow("M182 232 Q208 218 240 212", brow)) + TEETH + SWEAT + path("M306 300 l24 -10", "none", "#c8433f", 4.5),
        "triumph": left + mirror(HAPPY_EYE) + shine(214) + thick_brow("M180 226 Q208 212 240 226", brow) + mirror(thick_brow("M180 224 Q208 208 240 222", brow))
                + path("M226 340 Q262 348 292 326 Q290 362 260 368 Q234 366 226 340Z", "#8f2b35", INK, 4)
                + path("M231 343 Q262 350 288 332 L286 343 Q260 356 235 351Z", "#fffaf5"),
    }
    looks["sad"] = sad(14, False, brow, 7)
    return layers | {"looks": looks, "front": [hair, feather]}


# --- Quill: small, bookish, long dark hair, round glasses, ink everywhere ---

def quill():
    back = path("M256 60 C146 56 112 140 112 236 L96 512 H416 L400 236 C400 140 366 56 256 60Z", "#1c1c3a", INK, 4)
    front = (path("M256 54 C160 50 116 124 124 226 L116 420 Q146 440 168 424 C178 372 172 300 168 236 L176 214 L186 234 L206 228 L212 212 L222 232 "
                  "L250 230 L258 208 L268 231 L298 231 L306 212 L312 230 L330 232 L338 214 L344 236 C340 300 334 372 344 424 Q366 440 396 420 "
                  "L388 226 C396 124 352 50 256 54Z", "url(#hair)", INK, 4)
             + path("M212 212 C206 170 212 126 236 92 M258 208 C254 170 258 130 262 96 M306 212 C310 170 302 126 284 92 M176 214 C164 176 172 132 200 102 "
                    "M338 214 C348 176 340 132 316 102 M146 250 C144 310 140 370 140 418 M366 250 C368 310 372 370 372 418", "none", "#17172f", 3)
             + path("M150 156 C190 128 322 128 362 156 L356 176 C316 150 196 150 156 176Z", "#8f94dc", extra='opacity="0.6"'))
    pen = (path("M352 262 C392 214 424 150 452 84 C410 104 366 156 344 226Z", "#f4f1ea", INK, 3.5) + path("M340 280 C364 224 398 160 446 94", "none", "#9a94b8", 3.5)
           + path("M410 146 l20 -2 M396 172 l20 0 M380 200 l18 2", "none", "#9a94b8", 2.5))
    face = path("M166 200 C160 262 164 302 188 334 C208 360 238 380 256 382 C274 380 304 360 324 334 C348 302 352 262 346 200 "
                "C330 140 182 140 166 200Z", "url(#skin)", INK, 4)
    mantle = (both(path("M34 512 C40 450 104 424 190 402 L228 512Z", "#6a4a9c", INK, 4) + path("M60 512 C70 466 120 446 200 432", "none", "#e6bd5a", 5))
              + '<circle cx="256" cy="494" r="13" fill="#e6bd5a" stroke="#2b1a22" stroke-width="3"/><circle cx="252" cy="490" r="4" fill="#fff6d0"/>')
    ink_marks = path("M302 336 q12 -8 20 2 q4 10 -8 10 q-14 2 -12 -12Z M326 324 q5 -2 5 3 q-3 4 -5 -3Z", "#2a2a5c")
    stars = "".join(path(f"M{x} {y-r} L{x+r*0.28:g} {y-r*0.28:g} L{x+r} {y} L{x+r*0.28:g} {y+r*0.28:g} L{x} {y+r} L{x-r*0.28:g} {y+r*0.28:g} L{x-r} {y} L{x-r*0.28:g} {y-r*0.28:g}Z", "#fff3c4", extra='opacity="0.8"')
                    for x, y, r in ((58, 90, 12), (96, 190, 7), (470, 210, 10), (40, 300, 8), (466, 40, 7), (120, 40, 6)))

    def glasses(cracked=False):
        return (both('<circle cx="212" cy="281" r="40" fill="#ffffff" fill-opacity="0.12" stroke="#c99a3a" stroke-width="5"/>' + path("M172 274 L160 268", "none", "#c99a3a", 5))
                + path("M251 276 q5 -6 10 0", "none", "#c99a3a", 5)
                + (path("M322 250 l-12 16 l12 6 l-14 18 M310 266 l-14 -4", "none", "#ffffff", 3) if cracked else path("M184 262 l12 -12 M320 262 l10 12", "none", "#ffffff", 4)))

    eyes = both(open_eye(2)) + shine(214) + shine(298)
    brow = "#26264a"
    layers = {"defs": defs(("#2a2350", "#8a78b8"), ("#26264e", "#34386e", "#5a62a8"), ("#f5cdb4", "#fee6d4", "#fbdac4"), ("#2b1250", "#7a45c0", "#e0b0ff")),
              "scene": [BACKDROP, stars], "back": [back], "body": [coat(200, 30, "#dc9d86"), mantle], "head": [face, cheeks("#f08a90", 0.4), path("M255 314 l-4 7 l6 2", "none", "#c07a68", 3)]}
    looks = {
        "calm": eyes + both(thick_brow("M186 232 Q208 226 234 230", brow, 5)) + path("M242 350 Q256 356 270 350", "none", "#7c2f33", 4) + glasses(),
        "hurt": eyes + both(thick_brow("M184 240 Q210 236 236 222", brow, 5)) + path("M236 356 Q246 344 256 352 Q266 344 276 356", "none", "#7c2f33", 4.5)
                + both(path("M192 312 q-9 14 0 20 q9 -6 0 -20Z", "#d4f1ff", "#5b9ab8", 2.5)) + glasses(True),
        "triumph": eyes + both(thick_brow("M182 226 Q208 212 236 222", brow, 5)) + "".join(f'<circle cx="{x}" cy="288" r="4.5" fill="#fff"/>' for x in (222, 306))
                + grin(22) + glasses(),
    }
    looks["sad"] = sad(8, True, brow, 5) + glasses()
    return layers | {"looks": looks, "front": [ink_marks, front, pen]}


# --- Raiders: only ever seen in a duel, so they have no portraits ---

RAIDERS = {"sword": ("#8c2f2c", "#5a1c20", "#e6a33c"), "lance": ("#6d7480", "#434955", "#ff8a4a"),
           "archer": ("#8a5230", "#54301c", "#ffd76a"), "mage": ("#5b2a5e", "#361a3c", "#ff6ad0")}


def raider(kind):
    cloth, dark, glow = RAIDERS[kind]
    hood = path("M256 40 C150 44 104 140 110 250 C114 322 140 382 182 412 L330 412 C372 382 398 322 402 250 C408 140 362 44 256 40Z", cloth, INK, 5)
    if kind == "mage":
        hood = path("M286 -10 C220 0 110 90 106 250 C110 322 140 382 182 412 L330 412 C372 382 402 322 406 250 C404 160 350 90 286 -10Z", cloth, INK, 5)
    inside = path("M256 128 C190 128 160 190 164 262 C168 332 210 376 256 380 C302 376 344 332 348 262 C352 190 322 128 256 128Z", "#1f1419", INK, 4)
    mask = path("M168 300 Q256 338 344 300 C334 350 298 378 256 380 C214 378 178 350 168 300Z", dark, INK, 4) + path("M214 336 q42 14 84 0", "none", INK, 3)
    extra = path("M130 180 C160 120 210 96 256 94 C302 96 352 120 382 180", "none", dark, 9)
    if kind == "lance":
        inside = path("M150 236 H362 L352 296 H160Z", "#1f1419", INK, 4)
        mask = path("M256 296 V410 M206 326 v44 M306 326 v44", "none", dark, 7)
        extra = path("M256 40 V232", "none", dark, 14) + path("M256 44 C240 0 270 -14 330 6 C300 14 280 28 276 48Z", "#b23b34", INK, 4)
    if kind == "archer":
        extra += path("M136 210 L376 210", "none", "#d9b071", 12)
    looks = {
        "calm": both(path("M184 256 L238 274 L232 292 Q202 292 184 256Z", glow)),
        "hurt": both(path("M186 262 L234 278 L188 292", "none", glow, 7)),
        "triumph": both(path("M184 284 Q210 244 240 282 Q212 268 184 284Z", glow)),
    }
    return {"defs": "<defs></defs>", "back": [], "head": [hood, inside, mask, extra], "looks": looks, "front": []}


# --- Full-body fighters. Feet at (256, 740); the weapon arm turns at SHOULDER. ---
# scenes/duel_view.gd uses the same numbers.

SHOULDER = (318, 372)
NAVY, NAVY_DARK = "#2d4a80", "#1b2c55"


def figure(layers, look, cloth, dark, trouser, wide=0, outfit=""):
    a, b = 192 - wide, 320 + wide
    legs = (path(f"M{208-wide/2} 520 L{204-wide/2} 690 H{250} L254 540Z", trouser, INK, 4) + path(f"M{304+wide/2} 520 L{308+wide/2} 690 H262 L258 540Z", trouser, INK, 4)
            + path(f"M{200-wide/2} 664 L{190-wide/2} 736 Q220 746 252 738 L252 664Z", "#5a3b28", INK, 4)
            + path(f"M{312+wide/2} 664 L{326+wide/2} 736 Q292 746 260 738 L260 664Z", "#5a3b28", INK, 4))
    far_arm = path(f"M{a+4} 350 C{a-34} 384 {a-46} 440 {a-34} 492 L{a-4} 488 C{a-6} 450 {a+6} 420 {a+20} 400Z", dark, INK, 4)
    torso = (path(f"M{a} 344 C{a+30} 326 {b-30} 326 {b} 344 L{b+4} 470 L{b+26} 572 Q256 600 {a-26} 572 L{a-4} 470Z", cloth, INK, 4)
             + path(f"M{a-4} 470 Q256 488 {b+4} 470", "none", "#5a3b28", 14) + path("M244 472 h24 v18 h-24Z", "#e6bd5a", INK, 3)
             + path("M256 492 V588", "none", dark, 4))
    # The long back hair hangs behind the body; the rest of the head goes on top.
    place = 'transform="translate(56 20) scale(0.78)"'
    return "".join([layers["defs"], f"<g {place}>", *layers["back"], "</g>", legs, far_arm, torso, outfit, f"<g {place}>", *layers["head"], look, *layers["front"], "</g>"])


UNIFORM = path("M224 326 L204 344 L240 388 L256 356 L272 388 L308 344 L288 326Z", "#f7f3ea", INK, 3.5) + path("M256 356 L242 384 L256 440 L270 384Z", "#c8433f", INK, 3)
OUTFITS = {
    "maris": UNIFORM + path("M196 350 L318 470", "none", INK, 20) + path("M196 350 L318 470", "none", "#b98048", 12),
    "odo": UNIFORM + both(path("M206 336 C166 326 140 352 142 398 C166 408 196 402 214 386Z", "#8d9bab", INK, 4) + path("M156 366 Q176 346 206 350", "none", "#c9d4de", 5)),
    "pell": UNIFORM + path("M180 338 C216 318 296 318 332 338 C338 372 300 384 256 384 C212 384 174 372 180 338Z", "#3f7d4e", INK, 4)
            + path("M286 372 L276 456 L300 446 L318 458 L312 366Z", "#4c9160", INK, 4),
    "quill": UNIFORM + both(path("M250 338 C206 320 172 340 160 396 L140 548 L196 566 L222 400Z", "#6a4a9c", INK, 4) + path("M152 540 L196 554", "none", "#e6bd5a", 5))
             + '<circle cx="256" cy="356" r="11" fill="#e6bd5a" stroke="#2b1a22" stroke-width="3"/>',
}


# The arm points right from its shoulder at ARM, with the hand at (222, 256).
ARM = (120, 256)
STEEL, WOOD = "#d5dee8", "#8a5a34"


def arm(weapon, sleeve, hand, plate=False, shaft=WOOD):
    limb = path("M112 234 C140 226 176 232 204 240 L204 272 C176 280 140 284 112 278 C96 268 96 244 112 234Z", sleeve, INK, 4)
    if plate:
        limb += path("M104 232 C124 214 156 220 168 238 L164 280 C140 288 112 284 102 272Z", "#8d9bab", INK, 4)
    fist = f'<circle cx="220" cy="256" r="19" fill="{hand}" stroke="{INK}" stroke-width="4"/>'
    if weapon == "":
        return limb + fist
    if weapon == "sword":
        blade = '<g transform="rotate(-62 222 256)">' + path("M246 246 L420 248 L446 256 L420 264 L246 266Z", STEEL, INK, 4) + path("M250 256 H420", "none", "#8fa3b8", 3) \
            + path("M242 230 V282", "none", INK, 16) + path("M242 230 V282", "none", "#e6bd5a", 9) + path("M196 256 H240", "none", INK, 14) + path("M196 256 H240", "none", WOOD, 8) + "</g>"
        return limb + blade + fist
    if weapon == "lance":
        return (path("M40 256 H430", "none", INK, 16) + path("M40 256 H430", "none", shaft, 9) + path("M424 236 L500 256 L424 276 L436 256Z", STEEL, INK, 4)
                + path("M420 262 L392 300 L386 264Z", "#c8433f", INK, 3) + limb + fist)
    if weapon == "bow":
        return (limb + path("M212 130 L212 382", "none", "#f4f1ea", 3) + path("M206 124 C286 170 286 342 206 388", "none", INK, 16)
                + path("M206 124 C286 170 286 342 206 388", "none", WOOD, 9) + f'<circle cx="262" cy="256" r="19" fill="{hand}" stroke="{INK}" stroke-width="4"/>' + path("M196 256 H256", "none", sleeve, 26))
    return (limb + path("M196 250 C216 226 244 226 258 244 C274 226 302 226 322 250 L322 206 C302 184 274 186 258 202 C244 186 216 184 196 206Z", "#f7f1dc", INK, 4)
            + path("M192 252 Q230 238 258 252 Q288 238 326 252 L326 262 Q288 250 258 264 Q230 250 192 262Z", "#6a2f4a", INK, 4)
            + path("M210 212 q18 -8 36 2 M210 226 q18 -8 36 2 M270 214 q18 -10 36 -2 M270 228 q18 -10 36 -2", "none", "#a08c6a", 3) + fist)


def save(folder, name, content, width, height, scale=1.0):
    (OUT / folder).mkdir(parents=True, exist_ok=True)
    (OUT / folder / f"{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{width*scale:g}" height="{height*scale:g}" viewBox="0 0 {width} {height}">' + content + "</svg>\n")


if __name__ == "__main__":
    EXPRESSIONS["sad"] = sad(10, True, "#4a2632", 7)
    students = {"maris": MARIS, "odo": odo(), "pell": pell(), "quill": quill()}
    gear = {"maris": ("sword", "#fcdcc0"), "odo": ("lance", "#a9683f"), "pell": ("bow", "#f8d2ae"), "quill": ("tome", "#fee6d4")}
    for student, layers in students.items():
        for name, look in layers["looks"].items():
            parts = [layers["defs"], *layers["scene"], *layers["back"], *layers["body"], *layers["head"], look, *layers["front"]]
            if name != "sad":  # only seen in conversations
                save(f"portraits/{student}", name, "\n".join(parts), 512, 512)
            save(f"fighters/{student}", name, figure(layers, look, NAVY, NAVY_DARK, "#3a3f55", 18 if student == "odo" else 0, OUTFITS[student]), 512, 760)
        weapon, hand = gear[student]
        save(f"fighters/{student}", "empty_arm", arm("", "#6a4a9c" if student == "quill" else NAVY, hand, student == "odo"), 512, 512)
        save(f"fighters/{student}", "arm", arm(weapon, "#6a4a9c" if student == "quill" else NAVY, hand, student == "odo"), 512, 512)
    for kind, weapon in {"sword": "sword", "lance": "lance", "archer": "bow", "mage": "tome"}.items():
        cloth, dark, _glow = RAIDERS[kind]
        for name, look in raider(kind)["looks"].items():
            save(f"fighters/raider_{kind}", name, figure(raider(kind), look, cloth, dark, "#3b3034", 14 if kind == "lance" else 0), 512, 760)
        save(f"fighters/raider_{kind}", "arm", arm(weapon, cloth, "#4a3a38", kind == "lance", "#5a4438"), 512, 512)
