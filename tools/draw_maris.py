#!/usr/bin/env python3
"""Draw Maris's portraits (original art) into assets/portraits/maris/ as SVG."""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "portraits" / "maris"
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


def open_eye(lid=0):
    """Left eye. `lid` lowers the upper lid for a sharper look."""
    top = 246 + lid
    return (
        path(f"M184 280 C186 {top+4} 202 {top} 214 {top} C230 {top} 240 {top+12} 240 284 C236 304 224 310 212 310 C198 310 188 300 184 280Z", "#fffaf5")
        + f'<ellipse cx="214" cy="279" rx="18.5" ry="{29-lid*0.5}" fill="url(#iris)" stroke="#0b2c36" stroke-width="3"/>'
        + '<ellipse cx="214" cy="277" rx="7.5" ry="13" fill="#071d26"/>'
        + path(f"M176 274 C182 {top-2} 202 {top-8} 216 {top-7} C234 {top-6} 243 {top+10} 243 {top+27} C236 {top+9} 226 {top+3} 212 {top+3} C198 {top+3} 188 {top+14} 176 274Z", INK)
        + path(f"M180 268 l-10 -7 M184 {top+12} l-8 -9", "none", INK, 4)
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

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, face in EXPRESSIONS.items():
        parts = [DEFS, BACKDROP, HAIR_BACK, BODY, EAR, mirror(EAR), FACE, BLUSH, FRECKLES, NOSE, HAIR_SHADOW, face, HAIR_FRONT, BRAID]
        (OUT / f"{name}.svg").write_text('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">' + "\n".join(parts) + "</svg>\n")
