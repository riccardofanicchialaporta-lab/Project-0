"""The second set of icons (user, 2026-12-26: "they look like a kid drew them"): glossy cartoon pictures, drawn as SVG.
Run: python3 icons.py OUT   -> OUT/sheet.html (transparent, 1024 x 1024, 5 x 5) and OUT/look.html (on coloured tiles).
Then draw them with headless Chrome (see README.md of tools/art). ORDER is the order Art.luau expects."""
import math, sys, colorsys
INK = "#170c26"
n = 0
def mix(a, b, t):
    A = [int(a[i:i+2], 16) for i in (1, 3, 5)]; B = [int(b[i:i+2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x+(y-x)*t):02x}" for x, y in zip(A, B))
def hue(c, d, s=1, v=1):
    r, g, b = [int(c[i:i+2], 16)/255 for i in (1, 3, 5)]; h, S, V = colorsys.rgb_to_hsv(r, g, b)
    r, g, b = colorsys.hsv_to_rgb((h+d) % 1, min(1, S*s), min(1, V*v)); return "#" + "".join(f"{round(x*255):02x}" for x in (r, g, b))
def light(c): return mix(hue(c, .015 if c != "#ffffff" else 0, .82, 1.12), "#ffffff", .22)
def deep(c): return hue(c, -.035, 1.12, .86)
def E(x, y, a, b=None):
    b = b or a; return f"M{x-a},{y} A{a},{b} 0 1 1 {x+a},{y} A{a},{b} 0 1 1 {x-a},{y} Z"
def RR(x, y, w, h, r): return f"M{x+r},{y} H{x+w-r} Q{x+w},{y} {x+w},{y+r} V{y+h-r} Q{x+w},{y+h} {x+w-r},{y+h} H{x+r} Q{x},{y+h} {x},{y+h-r} V{y+r} Q{x},{y} {x+r},{y} Z"
def star(x, y, R, r, k=5, o=0):
    p = []
    for i in range(k*2):
        q = R if i % 2 == 0 else r; t = -math.pi/2 + o + math.pi*i/k; p.append(f"{x+q*math.cos(t):.1f},{y+q*math.sin(t):.1f}")
    return "M" + " L".join(p) + " Z"
def gear(x, y, R, r, k):
    p = []
    for i in range(k):
        for a, q in ((-.3, r), (-.19, R), (.19, R), (.3, r)):
            t = 2*math.pi*(i+a)/k; p.append(f"{x+q*math.cos(t):.1f},{y+q*math.sin(t):.1f}")
    return "M" + " L".join(p) + " Z"
# one shape: colour from light to deep, a bright rim at the top left, a shadow at the bottom right, a dark line
def S(d, c, line=7, rim=9, tf="", top=None, low=None, inside=""):
    global n; n += 1
    g = f'<linearGradient id="g{n}" x1="0" y1="0" x2="0.25" y2="1"><stop offset="0" stop-color="{top or light(c)}"/><stop offset=".45" stop-color="{c}"/><stop offset="1" stop-color="{low or deep(c)}"/></linearGradient><clipPath id="c{n}"><path d="{d}"/></clipPath>'
    k = n
    o = f'<g transform="{tf}"><defs>{g}</defs><path class="o" d="{d}" fill="url(#g{k})"/><g clip-path="url(#c{k})">{inside}'
    if rim:
        o += f'<path d="{d}" fill="none" stroke="#000" stroke-opacity=".1" stroke-width="{rim*2.6}" transform="translate({-rim*.5},{-rim*.7})" style="mix-blend-mode:multiply"/>'
        o += f'<path d="{d}" fill="none" stroke="#fff" stroke-opacity=".62" stroke-width="{rim*1.5}" transform="translate({rim*.42},{rim*.55})"/>'
        o += f'<path d="{d}" fill="none" stroke="{c}" stroke-opacity=".35" stroke-width="{rim*.5}" transform="translate({rim*1.3},{rim*1.5})"/>'
    o += f'</g><path d="{d}" fill="none" stroke="{INK}" stroke-width="{line}" stroke-linejoin="round"/></g>'
    return ("shape", d, tf, o)
def G(x, y, a, b, r=0, o=.85): # a gloss
    return ("top", f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" transform="rotate({r} {x} {y})" fill="#fff" opacity="{o}"/>')
def L(d, c, w, o=1, cap="round"): return ("top", f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="{cap}" stroke-linejoin="round" opacity="{o}"/>')
def F(d, c, o=1): return ("top", f'<path d="{d}" fill="{c}" opacity="{o}"/>')
def draw(parts, edge=20):
    back = "".join(f'<path d="{p[1]}" transform="{p[2]}" fill="{INK}" stroke="{INK}" stroke-width="{edge}" stroke-linejoin="round"/>' for p in parts if p[0] == "shape")
    return f'<g>{back}{"".join(p[-1] for p in parts)}</g>'
I = {}
RED, ORANGE, GOLD, GREEN, BLUE, PURPLE, PINK, CREAM, WOOD, STEEL, CYAN = "#ff3348", "#ff8a1c", "#ffc31e", "#3fd43c", "#2f8dff", "#9a4dff", "#ff5fae", "#fff0d2", "#b06a35", "#dfe8fb", "#3ed2ff"
egg = "M128 20 C178 20 212 96 212 150 C212 204 176 236 128 236 C80 236 44 204 44 150 C44 96 78 20 128 20 Z"
I["egg"] = [S(egg, "#35b6ff", inside=F(E(84, 98, 21, 25), "#1a78f0")[1]+F(E(166, 78, 16, 20), "#1a78f0")[1]+F(E(182, 184, 24, 22), "#1a78f0")[1]+F(E(98, 206, 22, 16), "#1a78f0")[1]+F(E(130, 50, 9, 10), "#1a78f0")[1]),
    ("top", f'<path d="M38 146 L70 128 L94 154 L122 122 L148 152 L176 126 L196 148 L220 132" fill="none" stroke="{INK}" stroke-width="22" stroke-linejoin="round" clip-path="url(#eggclip)"/><clipPath id="eggclip"><path d="{egg}"/></clipPath><path d="M38 146 L70 128 L94 154 L122 122 L148 152 L176 126 L196 148 L220 132" fill="none" stroke="#ffe14a" stroke-width="10" stroke-linejoin="round" clip-path="url(#eggclip)"/><path d="{egg}" fill="none" stroke="{INK}" stroke-width="7"/>'),
    G(88, 70, 13, 25, 28, .92), G(72, 108, 6, 10, 12, .8)]
I["bag"] = [S("M96 54 C96 12 160 12 160 54 L144 54 C144 34 112 34 112 54 Z", "#b8431a", 6, 4), S(RR(22, 120, 44, 86, 18), "#e2641a", 7, 7), S(RR(190, 120, 44, 86, 18), "#e2641a", 7, 7),
    S("M44 112 C44 62 78 44 128 44 C178 44 212 62 212 112 V204 Q212 234 182 234 H74 Q44 234 44 204 Z", ORANGE), S("M44 112 C44 62 78 44 128 44 C178 44 212 62 212 112 C212 138 170 148 128 148 C86 148 44 138 44 112 Z", "#ff5a2a"),
    S(RR(70, 160, 116, 60, 18), "#ffb02e", 7, 8), S(RR(84, 172, 88, 13, 6), "#e07a12", 5, 0), S(RR(110, 122, 36, 48, 10), GOLD, 7, 6), S(E(128, 148, 8), "#7a3b10", 4, 0), G(82, 76, 24, 9, -24, .85)]
I["shop"] = [S("M46 112 C30 4 226 4 210 112 L190 112 C200 32 56 32 66 112 Z", "#dfe8fb", 7, 5),
    S(E(84, 80, 42), GOLD, 7, 8), S(star(84, 80, 25, 12), "#ff9a12", 5, 0), S("M160 26 L206 48 L204 98 L164 122 L122 96 L122 48 Z", "#b84dff", 7, 8), F("M160 26 L206 48 L163 68 L122 48 Z", "#f3c8ff", .8), L("M163 68 L164 118", INK, 4, .5),
    S("M30 118 H226 L206 218 Q202 236 184 236 H72 Q54 236 50 218 Z", RED), S(RR(18, 98, 220, 34, 15), "#ff5a50", 7, 7)] + [S(RR(x, 150, 17, 62, 8), "#a3102e", 4, 0) for x in (72, 104, 136, 168)] + [G(56, 109, 24, 5, 0, .9), G(62, 60, 6, 13, 40, .9)]
I["paw"] = [S(E(44, 122, 25, 34), ORANGE, tf="rotate(-24 44 122)"), S(E(92, 66, 28, 38), ORANGE, tf="rotate(-7 92 66)"), S(E(164, 66, 28, 38), ORANGE, tf="rotate(7 164 66)"), S(E(212, 122, 25, 34), ORANGE, tf="rotate(24 212 122)"),
    S("M128 112 C176 112 212 154 212 194 C212 236 172 238 128 224 C84 238 44 236 44 194 C44 154 80 112 128 112 Z", ORANGE), F("M128 140 C158 140 182 168 182 190 C182 212 156 210 128 202 C100 210 74 212 74 190 C74 168 98 140 128 140 Z", "#ffd9a8"), F(E(92, 72, 13, 18), "#ffd9a8"), F(E(164, 72, 13, 18), "#ffd9a8"), F(E(46, 126, 11, 15), "#ffd9a8"), F(E(210, 126, 11, 15), "#ffd9a8"),
    G(82, 44, 8, 11, 24), G(154, 44, 8, 11, 24), G(84, 146, 16, 8, -36), G(36, 100, 6, 9, 20)]
I["farm"] = [S(RR(172, 30, 30, 62, 6), "#c9473a", 7, 5), S("M46 108 L128 40 L210 108 V222 Q210 234 198 234 H58 Q46 234 46 222 Z", CREAM), S("M128 14 L246 116 Q250 130 236 134 L214 134 L128 60 L42 134 L20 134 Q6 130 10 116 Z", RED), S("M100 234 V178 C100 144 156 144 156 178 V234 Z", "#a55a2a", 7, 7), S(E(142, 200, 6), GOLD, 3, 0),
    S(E(128, 104, 19), "#ffe46a", 6, 5), L("M128 86 V122 M110 104 H146", INK, 4), S("M26 236 C14 212 34 196 50 206 C58 188 88 196 86 218 C92 226 88 236 80 236 Z", GREEN, 7, 6), S("M172 236 C166 212 184 202 196 210 C208 194 236 206 230 224 C234 232 230 236 224 236 Z", GREEN, 7, 6), G(74, 66, 26, 6, -41, .8)]
I["plaza"] = [S("M106 74 C62 34 36 78 44 124 L62 124 C58 90 80 74 104 104 Z", CYAN, 6, 5), S("M150 74 C194 34 220 78 212 124 L194 124 C198 90 176 74 152 104 Z", CYAN, 6, 5), S("M128 8 C158 44 156 82 128 88 C100 82 98 44 128 8 Z", "#7be8ff", 6, 6),
    S("M108 128 H148 L156 196 H100 Z", "#cfdcf5", 7, 6), S("M70 104 H186 C184 136 160 146 128 146 C96 146 72 136 70 104 Z", "#e6eeff", 7, 7), S(E(128, 104, 58, 15), "#38c8ff", 6, 4),
    S("M16 176 H240 L228 220 Q222 238 202 238 H54 Q34 238 28 220 Z", "#cfdcf5"), S(E(128, 176, 112, 25), "#eef4ff", 7, 5), S(E(128, 175, 94, 16), "#27b4ff", 5, 0), F(E(94, 172, 26, 5), "#c4f4ff", .9), F(E(166, 179, 20, 4), "#c4f4ff", .8), G(118, 44, 5, 14, 10), G(56, 206, 18, 6, 14, .85)]
I["coin"] = [S(E(136, 132, 104), "#d87a08", 7, 0), S(E(122, 124, 104), GOLD, 7, 12), S(E(122, 124, 76), "#ffb012", 6, 0, top="#f08c08", low="#ffd84a"), S(star(122, 126, 54, 26), "#ffe566", 7, 7), F("M58 74 L92 44 L74 178 L50 160 Z", "#fff", .0), G(62, 66, 9, 24, 42, .9), G(44, 100, 5, 10, 16, .8)]
I["star"] = [S(star(128, 138, 116, 60), GOLD, 7, 12), G(110, 72, 8, 22, 18, .9), G(62, 114, 16, 6, 4, .8)]
heart = "M0 0 C-18 -26 -66 -30 -66 -72 C-66 -108 -20 -116 0 -84 C20 -116 66 -108 66 -72 C66 -30 18 -26 0 0 Z"
I["luck"] = [S("M120 128 C132 166 146 200 184 226 L164 240 C126 214 112 176 108 130 Z", "#1f9a35", 7, 5)] + [S(heart, GREEN, 7, 9, tf=f"translate(128 122) rotate({a})") for a in (45, 135, 225, 315)] + [L(f"M{128+14*math.cos(math.radians(a)):.0f} {122+14*math.sin(math.radians(a)):.0f} L{128+62*math.cos(math.radians(a)):.0f} {122+62*math.sin(math.radians(a)):.0f}", "#1a8f30", 6, .75) for a in (45, 135, 225, 315)] + [G(56, 62, 9, 16, 40), G(168, 50, 8, 13, 30)]
sh = "M128 14 C158 38 196 46 230 46 C232 142 204 204 128 242 C52 204 24 142 26 46 C60 46 98 38 128 14 Z"
sh2 = "M128 52 C150 66 174 74 196 76 C196 138 178 176 128 204 C78 176 60 138 60 76 C82 74 106 66 128 52 Z"
I["shield"] = [S(sh, STEEL, 7, 10), S(sh2, BLUE, 7, 8), S(star(128, 126, 44, 21), GOLD, 7, 6), G(56, 76, 6, 20, 4, .95), G(86, 88, 8, 14, 20, .7)]
def sword(a): return [S("M118 -128 L128 -148 L138 -128 V34 H118 Z", "#e8f1ff", 6, 0, tf=f"translate(128 128) rotate({a}) scale(1 1) translate(-128 0)"), ]
def cross(a):
    t = f"translate(128 136) rotate({a})"
    return [S("M-20 -112 L0 -138 L20 -112 V40 H-20 Z", "#e6efff", 7, 6, tf=t), S("M-5 -108 H5 V38 H-5 Z", "#9fb8ea", 0, 0, tf=t), S(RR(-44, 36, 88, 24, 11), GOLD, 7, 6, tf=t), S(RR(-12, 58, 24, 36, 7), "#8a3f1e", 6, 4, tf=t), S(E(0, 102, 15), RED, 6, 5, tf=t)]
I["arena"] = cross(-42) + cross(42)
I["daily"] = [S(RR(36, 112, 184, 124, 16), RED), S(RR(108, 112, 40, 124, 2), GOLD, 6, 5), S(RR(22, 78, 212, 50, 14), "#ff5a5a"), S(RR(106, 78, 44, 50, 2), "#ffd84a", 6, 5), S("M126 78 C88 88 42 76 48 42 C54 10 108 24 126 78 Z", GOLD, 7, 7), S("M130 78 C168 88 214 76 208 42 C202 10 148 24 130 78 Z", GOLD, 7, 7), S(E(128, 74, 17, 16), "#ff9a12", 6, 4), F("M116 68 C96 72 66 68 70 48 C74 36 100 44 116 68 Z", "#c26a08", .75), F("M140 68 C160 72 190 68 186 48 C182 36 156 44 140 68 Z", "#c26a08", .75), G(50, 96, 16, 6, 0, .85), G(56, 150, 6, 18, 0, .55)]
I["crown"] = [S("M30 206 L14 82 Q14 70 26 78 L78 122 L118 40 Q128 26 138 40 L178 122 L230 78 Q242 70 242 82 L226 206 Z", GOLD), S(RR(24, 190, 208, 42, 14), "#ff9a12", 7, 7), S(E(128, 34, 18), RED, 6, 5), S(E(22, 74, 15), CYAN, 6, 5), S(E(234, 74, 15), CYAN, 6, 5), S("M128 128 L150 156 L128 184 L106 156 Z", RED, 6, 5), S(E(72, 166, 12), CYAN, 5, 4), S(E(184, 166, 12), CYAN, 5, 4), G(50, 122, 7, 18, -18, .85)]
I["lock"] = [S("M66 124 V84 C66 -4 190 -4 190 84 V124 H158 V86 C158 40 98 40 98 86 V124 Z", STEEL, 7, 6), S(RR(34, 106, 188, 132, 32), GOLD), S("M128 142 C152 142 160 170 142 184 L150 214 H106 L114 184 C96 170 104 142 128 142 Z", "#6a2f0c", 5, 0), G(58, 134, 9, 18, 30, .85)]
I["guide"] = [S("M52 30 H204 Q220 30 220 46 V214 H60 Q36 214 36 194 V48 Q36 30 52 30 Z", "#1fae4a"), S("M60 196 H214 V228 H60 C40 228 40 196 60 196 Z", "#fff6e0", 6, 0), L("M66 207 H210 M66 217 H210", "#d9c49a", 3), S("M58 26 H206 Q220 26 220 40 V198 H62 Q40 198 36 214 V46 Q36 26 58 26 Z", GREEN), S(RR(36, 28, 26, 176, 8), "#17873b", 6, 5), S(star(140, 112, 50, 24), GOLD, 7, 7), G(84, 52, 16, 6, -8, .8)]
I["top"] = [S("M58 50 C10 40 14 128 80 128 L80 108 C44 108 38 66 62 72 Z", GOLD, 7, 5), S("M198 50 C246 40 242 128 176 128 L176 108 C212 108 218 66 194 72 Z", GOLD, 7, 5), S("M108 150 H148 L156 200 H100 Z", "#ff9a12", 7, 5), S("M52 26 H204 C204 112 186 166 128 166 C70 166 52 112 52 26 Z", GOLD), S(RR(72, 194, 112, 42, 10), "#8a4522", 7, 7), S(star(128, 86, 40, 19), "#fff2b0", 6, 5), G(74, 62, 7, 24, -4, .9)]
I["settings"] = [S(gear(128, 128, 116, 88, 8), "#b9c6e2", 7, 10), S(E(128, 128, 58), "#93a4c8", 6, 6, top="#7384ac", low="#c9d5ee"), S(E(128, 128, 32), "#33406a", 6, 0), G(78, 74, 9, 20, 44, .85)]
I["seeds"] = [S("M52 58 L62 30 L82 46 L104 26 L128 44 L152 26 L174 46 L194 30 L204 58 L212 218 Q212 236 194 236 H62 Q44 236 44 218 Z", "#ff9f2e"), S(RR(66, 92, 124, 106, 18), "#fff4d6", 6, 6), S("M128 186 C122 160 124 146 128 132 L134 132 C132 148 134 166 138 186 Z", "#239a34", 4, 0), S("M128 146 C96 150 84 128 86 108 C112 104 130 118 128 146 Z", GREEN, 5, 5), S("M132 138 C132 108 154 98 174 102 C176 128 158 142 132 138 Z", "#5fe04a", 5, 5), L("M52 72 H204", "#c4620e", 5, .8), G(64, 84, 6, 20, 4, .55)]
I["sprout"] = [S("M18 214 C18 172 74 166 128 166 C182 166 238 172 238 214 C238 236 214 238 128 238 C42 238 18 236 18 214 Z", "#a85a2c"), S("M116 190 C112 150 112 128 118 100 L138 100 C136 128 138 154 142 190 Z", "#2fae3a", 6, 5), S("M124 118 C62 128 24 92 24 34 C92 26 132 58 124 118 Z", GREEN), S("M130 100 C126 42 170 14 232 24 C236 86 194 116 130 100 Z", "#62e24c"), L("M44 50 C78 62 102 84 118 112", "#1f8f34", 5, .6), L("M216 38 C186 48 158 70 138 94", "#259a34", 5, .6), G(60, 48, 15, 6, 28, .85), G(178, 38, 16, 6, -22, .85)]
I["bolt"] = [S("M150 8 L40 142 H108 L84 248 L216 98 H144 L176 8 Z", "#ffd21a"), G(120, 62, 6, 30, 39, .9)]
I["basket"] = [S("M40 128 C24 -10 232 -10 216 128 L196 128 C206 26 50 26 60 128 Z", "#a55a28", 7, 5), S("M66 84 C30 34 58 16 76 50 C74 8 106 8 102 52 C122 22 142 44 116 82 Z", GREEN, 6, 5), S("M48 92 C50 62 132 62 134 92 L112 164 H70 Z", ORANGE, 7, 8), L("M58 100 H78 M104 114 H122", "#d85c08", 5, .7), S(E(170, 96, 42), RED, 7, 9), S("M170 58 C172 40 184 32 200 32 C200 50 188 60 170 58 Z", GREEN, 5, 3), S("M28 132 H228 L206 222 Q202 236 188 236 H68 Q54 236 50 222 Z", "#e09a48"), L("M44 160 H212 M50 186 H206 M56 212 H200", "#a5622a", 6, .7), L("M84 140 L92 232 M128 140 V232 M172 140 L164 232", "#a5622a", 6, .7), S(RR(16, 116, 224, 34, 15), "#ffbe6a", 7, 7), G(150, 80, 8, 13, 34, .85), G(52, 127, 20, 5, 0, .8)]
I["clock"] = [S(E(66, 50, 30), GOLD, 7, 6), S(E(190, 50, 30), GOLD, 7, 6), S("M62 206 L84 190 L100 214 L78 240 Z M194 206 L172 190 L156 214 L178 240 Z", "#33406a", 6, 0), S(E(128, 136, 100), RED, 7, 11), S(E(128, 136, 70), "#fff8ea", 6, 6), L("M128 136 V92 M128 136 L160 152", INK, 12), S(E(128, 136, 9), RED, 4, 0), G(62, 92, 7, 16, 42, .85)]
I["field"] = [S(RR(62, 130, 26, 106, 6), "#8a4a22", 7, 5), S(RR(168, 130, 26, 106, 6), "#8a4a22", 7, 5), S(RR(18, 30, 220, 128, 20), "#d98a42"), L("M34 72 H222 M34 116 H222", "#9b5722", 5, .55), S("M110 50 H146 V76 H172 V112 H146 V138 H110 V112 H84 V76 H110 Z", GREEN, 7, 7), G(46, 48, 14, 5, 0, .8)]
I["tick"] = [S("M96 226 L18 146 L54 108 L96 150 L200 38 L238 74 Z", "#4ae034"), G(196, 62, 24, 5, -47, .8)]
I["heart"] = [S("M128 236 C48 176 14 132 14 86 C14 44 46 20 80 20 C104 20 122 36 128 56 C134 36 152 20 176 20 C210 20 242 44 242 86 C242 132 208 176 128 236 Z", "#ff2f56", 7, 12), G(62, 66, 13, 25, 36, .92)]
ORDER = "egg bag shop paw farm plaza coin star luck shield arena daily crown lock guide top settings seeds sprout bolt basket clock field tick heart".split()
if __name__ == "__main__":
    out = sys.argv[1]; only = [I[k] for k in ORDER]
    cell = 1024/5; css = "<style>html,body{margin:0;background:transparent}</style>"
    body = "".join(f'<svg x="{i%5*204+4}" y="{i//5*204+4}" width="196" height="196" viewBox="0 0 256 256" overflow="visible">{draw(p)}</svg>' for i, p in enumerate(only))
    open(out+"/sheet.html", "w").write(f'<!doctype html>{css}<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024">{body}</svg>')
    T = ["#b46cff", "#3fb3ff", "#6fdc3e", "#b46cff", "#ffd24a", "#4fd6cf", "#7a4418", "#ff6072", "#3b4a8f", "#4bb4ff", "#ff6072", "#ffb13d", "#ff6fb5", "#6272b8", "#8a5cf0"]
    body = "".join(f'<rect x="{i%5*230+10}" y="{i//5*230+10}" width="210" height="210" rx="40" fill="{T[i%15]}" stroke="{INK}" stroke-width="8"/><svg x="{i%5*230+25}" y="{i//5*230+25}" width="180" height="180" viewBox="0 0 256 256" overflow="visible">{draw(p)}</svg>' for i, p in enumerate(only))
    open(out+"/look.html", "w").write(f'<!doctype html><style>html,body{{margin:0;background:#2b356e}}</style><svg xmlns="http://www.w3.org/2000/svg" width="1160" height="1160">{body}</svg>')
