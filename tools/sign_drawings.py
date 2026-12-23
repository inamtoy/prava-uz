"""Wikimedia'da yo'q belgilar — o'zimiz chizgan SVG'lar (ko'rinishi 172-son qaror 1-ilovasidagi rasmlarga mos)."""

RED, BLUE, INK, FONT = "#ff0000", "#0d69e1", "#000", "font-family='Arial, sans-serif' font-weight='700'"


def svg(w, h, body):
    return f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {w} {h}'>{body}</svg>"


def triangle(body):
    return svg(228, 202, f"<path d='M114 14 L214 188 H14 Z' fill='#fff' stroke='{RED}' stroke-width='16' stroke-linejoin='round'/>{body}")


def ban(body, slash=True):
    line = f"<path d='M38 38 L162 162' stroke='{RED}' stroke-width='14'/>" if slash else ""
    return svg(200, 200, f"<circle cx='100' cy='100' r='90' fill='#fff' stroke='{RED}' stroke-width='17'/>{body}{line}")


def plate(w, h, body, fill="#fff"):
    return svg(w, h, f"<rect x='4' y='4' width='{w - 8}' height='{h - 8}' rx='16' fill='{fill}' stroke='{INK}' stroke-width='5'/>{body}")


def square(w, h, body, fill=BLUE):
    return svg(w, h, f"<rect width='{w}' height='{h}' rx='14' fill='{fill}'/><rect x='2' y='2' width='{w - 4}' height='{h - 4}' rx='12' fill='none' stroke='#fff' stroke-width='4'/>{body}")


def text(x, y, size, s, fill=INK, anchor="middle"):
    return f"<text x='{x}' y='{y}' font-size='{size}' {FONT} fill='{fill}' text-anchor='{anchor}'>{s}</text>"


# Avtomobil oldidan: 60x52
CAR = ("<path d='M10 24 L16 5 Q17 1 21 1 H39 Q43 1 44 5 L50 24 Q58 25 58 31 V43 H2 V31 Q2 25 10 24 Z' fill='#000' stroke='#fff' stroke-width='2'/>"
       "<path d='M15 23 L20 6 H40 L45 23 Z' fill='#fff'/><rect x='8' y='43' width='9' height='9' rx='3'/><rect x='43' y='43' width='9' height='9' rx='3'/>")
# Avtomobil yondan, tumshug'i chapda: 120x60
SIDE = ("<path d='M4 30 L30 25 L46 5 Q48 2 53 2 H88 Q93 2 96 6 L112 26 Q116 30 115 38 L112 47 H6 Q2 47 2 42 Z' fill='#000'/>"
        "<path d='M38 25 L51 9 H67 V25 Z M73 9 H88 L100 25 H73 Z' fill='#fff'/>"
        + "".join(f"<circle cx='{x}' cy='47' r='12' fill='#fff'/><circle cx='{x}' cy='47' r='8.5' fill='none' stroke='#000' stroke-width='4'/>" for x in (26, 92)))
BIKE = ("<g fill='none' stroke='#fff' stroke-width='5' stroke-linecap='round' stroke-linejoin='round'><circle cx='26' cy='52' r='22'/><circle cx='102' cy='52' r='22'/>"
        "<path d='M26 52 L44 20 H86 L62 52 H26 M44 20 L62 52 M102 52 L82 8 H94 M36 12 H50 M44 20 L41 12'/></g>")


def at(x, y, s, body, rot=0):
    return f"<g transform='translate({x} {y}) scale({s}) rotate({rot})'>{body}</g>"


def bump(x, y, w, h):
    flat = w * .16
    arc = w - 2 * flat
    return f"<path d='M{x} {y} h{flat} q{arc / 2} -{h * 2} {arc} 0 h{flat} v9 h-{w} z' fill='#000'/>"


def parking(step, car):
    """7.6.x: yo'l sathi va `step` dan boshlab o'ngda ko'tarilgan trotuar."""
    ground = f"<path d='M7 {126} H{step} V112 H243 V127 Q243 143 227 143 H23 Q7 143 7 127 Z' fill='#000'/>"
    return plate(250, 150, car + ground)


def mirror(w, body):
    return f"<g transform='translate({w} 0) scale(-1 1)'>{body}</g>"


def stripes(kind):
    """7.22.x: qizil-oq va sariq-qora to'siq panellari."""
    def panel(x, w, back, front, frame):
        out, step = [], 80
        for y in range(-80, 400, step):
            if kind == "chevron":
                pts = f"{x},{y + 50} {x + w / 2},{y} {x + w},{y + 50} {x + w},{y + 90} {x + w / 2},{y + 40} {x},{y + 90}"
            elif kind == "down":
                pts = f"{x},{y} {x + w},{y + 50} {x + w},{y + 90} {x},{y + 40}"
            else:
                pts = f"{x},{y + 50} {x + w},{y} {x + w},{y + 40} {x},{y + 90}"
            out.append(f"<polygon points='{pts}' fill='{front}'/>")
        return (f"<clipPath id='c{x}'><rect x='{x}' y='8' width='{w}' height='284'/></clipPath><rect x='{x}' y='8' width='{w}' height='284' fill='{back}'/>"
                f"<g clip-path='url(#c{x})'>{''.join(out)}</g><rect x='{x}' y='8' width='{w}' height='284' fill='none' stroke='{frame}' stroke-width='4'/>")
    return svg(200, 300, panel(10, 72, "#fff", "#d8232a", "#777") + panel(118, 72, "#ffd900", "#3c3c3c", "#3c3c3c"))


SERVICE_ICONS = (
    "<path d='M8 44 V10 q0-4 4-4 h14 q4 0 4 4 v34 z M13 11 h12 v10 h-12z' fill-rule='evenodd'/><path d='M30 24 q8 0 8 8 v6 q0 4 4 4 t4-4 V18 l-6-7' fill='none' stroke='#000' stroke-width='3'/>",
    "<path d='M14 6 h22 v10 h-7 v30 h-8 V16 h-7z'/>",
    "<path d='M12 5 v12 q0 5 4 6 v23 h5 V23 q4-1 4-6 V5 h-3 v11 h-2 V5 h-3 v11 h-2 V5z M34 5 q-5 6-5 20 h3 v21 h5 V5z'/>",
    "<path d='M6 10 v36 M6 34 h38 v12 M6 34 v-8 h12 q3 0 3 4 v4 M21 26 h18 q5 0 5 5 v3' fill='none' stroke='#000' stroke-width='5'/>",
)

TURN = "<circle cx='100' cy='100' r='98' fill='#fff'/><circle cx='100' cy='100' r='94' fill='{0}'/><path d='M62 160 V98 Q62 74 86 74 H122 V52 L168 84 L122 116 V94 H88 Q82 94 82 100 V160 Z' fill='#fff'/>".format(BLUE)

DRAWINGS = {
    "4.1.2": svg(200, 200, TURN),
    "4.1.3": svg(200, 200, mirror(200, TURN)),
    "5.20.2": square(300, 120, "<rect x='22' y='20' width='92' height='36' rx='6' fill='none' stroke='#fff' stroke-width='4'/>" + text(68, 48, 27, "M39", "#fff")
                     + text(22, 98, 34, "JIZZAX", "#fff", "start") + "<path d='M206 98 L252 52 L240 40 H280 V80 L268 68 L222 98 Z' fill='#fff'/>"),
    "5.21.2": svg(400, 100, "<path d='M4 4 H346 L396 50 L346 96 H4 Z' fill='#00a000' stroke='#fff' stroke-width='5' stroke-linejoin='round'/>"
                  + text(30, 68, 50, "XIVA", "#fff", "start") + text(262, 68, 50, "15", "#fff") + "<path d='M316 26 L342 50 L316 74' fill='none' stroke='#fff' stroke-width='9'/>"),
    "7.5.3": plate(250, 130, text(125, 58, 32, "dushanba–") + text(125, 96, 32, "chorshanba")),
    "1.29": triangle("<path d='M62 170 V132 a52 48 0 0 1 104 0 V170 H143 V138 a29 28 0 0 0 -58 0 V170 Z' fill='#000'/><path d='M85 170 V140 a29 28 0 0 1 58 0 V170 Z' fill='#000'/><path d='M97 170 L108 142 H120 L131 170 Z' fill='#fff'/>"),
    "1.32": triangle(at(66, 88, .72, CAR) + at(88, 104, .82, CAR) + at(112, 122, .95, CAR)),
    "1.33": triangle("<g fill='none' stroke='#000' stroke-width='5'><rect x='64' y='128' width='100' height='44'/><path d='M64 128 L164 172 M164 128 L64 172'/></g>" + at(83, 76, 1.05, CAR)),
    "3.5.1": ban(
        "<g fill='none' stroke='#000' stroke-width='7' stroke-linecap='round'><circle cx='58' cy='124' r='14'/><circle cx='146' cy='124' r='14'/><path d='M128 62 H116 M124 62 L146 124'/></g>"
        "<path d='M40 88 H88 Q92 104 98 112 H112 Q120 108 122 82 L134 92 Q138 112 118 126 H76 Q74 106 54 106 Q46 106 40 110 Z' fill='#000'/>"),
    "3.34": ban(
        "<circle cx='104' cy='48' r='11'/><g fill='none' stroke='#000' stroke-linecap='round' stroke-linejoin='round'>"
        "<path d='M97 68 L86 100' stroke-width='18'/><path d='M99 70 L112 86 L128 80' stroke-width='8'/><path d='M88 104 L104 118 L100 140 M84 104 L74 126 L58 134' stroke-width='10'/>"
        "<path d='M126 76 L142 140 M72 146 H142 M120 78 L134 72' stroke-width='6'/></g><circle cx='66' cy='148' r='9' fill='#fff' stroke='#000' stroke-width='6'/><circle cx='144' cy='148' r='9' fill='#fff' stroke='#000' stroke-width='6'/>"),
    "3.35": ban(
        text(100, 84, 19, "EKO ZONA") + "<path d='M36 95 H164' stroke='#000' stroke-width='3'/>" + text(100, 119, 19, "ECO ZONE")
        + "<path d='M64 132 Q92 122 108 150 Q84 164 74 150 Q72 142 64 132Z M112 152 Q112 130 136 130 Q136 150 112 152Z' fill='#4c9a2a'/>", slash=False),
    "5.20.5": square(300, 170, "".join(f"<rect x='{18 + i * 68}' y='28' width='60' height='66' rx='4' fill='#fff'/>" + at(23 + i * 68, 36, 1, icon) for i, icon in enumerate(SERVICE_ICONS)) + text(150, 142, 34, "10 km", "#fff")),
    "5.44": square(200, 200, "<path d='M100 16 L122 46 H108 V88 H92 V46 H78 Z' fill='#fff'/>" + at(36, 100, 1, BIKE)),
    "5.45": square(200, 200, "<path d='M100 16 L122 46 H108 V88 H92 V46 H78 Z' fill='#fff'/>" + at(36, 100, 1, BIKE) + f"<path d='M12 188 L188 12' stroke='{RED}' stroke-width='14'/>"),
    "5.47": svg(420, 100, "<rect width='420' height='100' rx='10' fill='#7a4a12'/><rect x='5' y='5' width='410' height='90' rx='7' fill='none' stroke='#fff' stroke-width='3'/>"
                + text(24, 47, 27, "MEʼMORCHILIK", "#fff", "start") + text(24, 78, 27, "YODGORLIGI", "#fff", "start")
                + "<rect x='322' y='14' width='78' height='72' fill='#fff'/><path d='M332 42 H360 V28 L392 50 L360 72 V58 H332 Z' fill='#7a4a12'/>"),
    "5.48": svg(200, 200, f"<rect width='200' height='200' rx='14' fill='{BLUE}'/><path d='M100 14 L186 166 H14 Z' fill='#fff'/>" + bump(36, 142, 128, 24)),
    "7.4.9": plate(250, 150, "<g fill='none' stroke='#000' stroke-width='8'><path d='M78 46 V76 a48 48 0 1 0 50 -48'/></g><path d='M64 32 h28 v18 h-28z M70 16 h5 v16 h-5z M81 16 h5 v16 h-5z'/>" + at(98, 50, .95, CAR)),
    "7.4.10": plate(250, 150, "".join(f"<rect x='{35 + i * 36}' y='{24 if i % 2 else 52}' width='36' height='28'/>" for i in range(5))
                    + "".join(text(62 + i * 42, 128, 38, c) for i, c in enumerate("TAXI"))),
    "7.6.6": parking(128, at(66, 75, 1, SIDE, -12.2)),
    "7.6.7": parking(128, at(66, 75, 1, mirror(120, SIDE), -12.2)),
    "7.6.8": parking(94, at(106, 54, 1, SIDE)),
    "7.6.9": parking(94, at(106, 54, 1, mirror(120, SIDE))),
    "7.21": plate(250, 150, "<path d='M7 112 H243' stroke='#000' stroke-width='4'/><path d='M7 66 H22 L58 34 V22 H64 V66 H70 V94 H7 Z' fill='#000'/><path d='M24 66 L58 40 V66 Z' fill='#fff'/><path d='M61 30 L104 82 H132' fill='none' stroke='#000' stroke-width='6'/>"
                  "<circle cx='46' cy='96' r='15' fill='#fff'/><circle cx='46' cy='96' r='11' fill='none' stroke='#000' stroke-width='5'/>" + at(116, 26, 1, SIDE, 17)),
    "7.22.1": stripes("down"), "7.22.2": stripes("up"), "7.22.3": stripes("chevron"),
    "7.24": plate(290, 130, text(145, 58, 33, "01/ 000 MMM") + text(145, 98, 33, "01/ M 000 MM")),
    "7.25": plate(290, 130, text(145, 58, 30, "FAQAT XIZMAT") + text(145, 96, 30, "AVTOMOBILLARI")),
    "7.26": plate(250, 130, bump(45, 82, 160, 26)),
}
