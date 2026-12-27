import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "boards")
INK, PAPER, WATER, MUTED = "#111418", "#F6F4EF", "#4FB3C8", "#B9C0C8"
SURF = "rgba(246,244,239,0.045)"
CARD = f"background: {SURF}; border: 1px solid rgba(246,244,239,0.09); box-shadow: inset 0 1px 0 rgba(246,244,239,0.05)"
HAIR = "rgba(246,244,239,0.10)"
BG = "radial-gradient(90% 45% at 12% 0%, rgba(79,179,200,0.30) 0%, rgba(79,179,200,0) 70%), radial-gradient(80% 42% at 100% 26%, rgba(88,199,160,0.08) 0%, rgba(88,199,160,0) 70%), radial-gradient(100% 45% at 80% 104%, rgba(242,154,92,0.09) 0%, rgba(242,154,92,0) 70%), linear-gradient(180deg, #131A22 0%, #0C1015 100%)"
RF = "ui-rounded, 'SF Pro Rounded', -apple-system, system-ui, sans-serif"
ROUND = f"font-family: {RF}; font-variant-numeric: tabular-nums"
SEC = "#D3D8DE"
ZC = ["#737B84", "#B5C9D8", "#3F9BD0", "#46B894", "#F8A65A", "#F7631B"]
ZL = ["REST (&lt;50%)", "ZONE 1 (50–60%)", "ZONE 2 (60–70%)", "ZONE 3 (70–80%)", "ZONE 4 (80–90%)", "ZONE 5 (90–100%)"]
ZT = [("0:03", "55"), ("0:11", "40"), ("0:15", "50"), ("0:13", "20"), ("0:07", "05"), ("0:02", "10")]
ZPC = [7, 22, 29, 25, 13, 4]

def caps(t, extra=""):
    return f'<div style="font-size: 10.500px; font-weight: 600; letter-spacing: 0.16em; text-transform: uppercase; color: {MUTED}; opacity: 0.8; {extra}">{t}</div>'

ICONS = {
 "Home": '<path d="M4 11.200 L12 4.200 L20 11.200 V19.800 H14.600 V14.200 H9.400 V19.800 H4 Z" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>',
 "Zones": '<rect x="3" y="5" width="18" height="3" rx="1.5" fill="currentColor"/><rect x="3" y="10.5" width="12" height="3" rx="1.5" fill="currentColor"/><rect x="3" y="16" width="7" height="3" rx="1.5" fill="currentColor"/>',
 "Profile": '<circle cx="12" cy="8.5" r="4" fill="none" stroke="currentColor" stroke-width="2"/><path d="M4.5 20c1-4 4-5.5 7.5-5.5s6.5 1.5 7.5 5.5" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>',
}
def tabbar(active):
    def item(name):
        on = name == active
        return f"""<div style="flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 3px; color: {PAPER if on else MUTED}; opacity: {1 if on else 0.7}">
<svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true">{ICONS[name]}</svg>
<div style="font-size: 10.500px; letter-spacing: 0.04em; font-weight: {700 if on else 500}">{name}</div>
<div style="width: 4px; height: 4px; border-radius: 2px; background: {PAPER if on else "transparent"}"></div>
</div>"""
    startbtn = f"""<div style="flex: none; width: 96px; display: flex; flex-direction: column; align-items: center; gap: 5px; margin-top: -26px">
<div style="width: 68px; height: 68px; border-radius: 34px; background: {PAPER}; color: {INK}; display: flex; align-items: center; justify-content: center; box-shadow: 0 0 0 5px rgba(246,244,239,0.07), 0 0 16px rgba(79,179,200,0.20), 0 12px 26px rgba(0,0,0,0.5)">
<svg width="24" height="24" viewBox="0 0 24 24" aria-hidden="true"><path d="M8.500 5.200 L19 12 L8.500 18.800 Z" fill="{INK}" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/></svg>
</div>
<div style="font-size: 10.500px; letter-spacing: 0.04em; font-weight: 700">Start</div>
</div>"""
    return f'<div style="margin-top: auto; margin-bottom: 24px; display: flex; height: 64px; border-radius: 32px; background: rgba(246,244,239,0.06); border: 1px solid rgba(246,244,239,0.10); box-shadow: 0 12px 32px rgba(0,0,0,0.45), inset 0 1px 0 rgba(246,244,239,0.06)">\n{item("Home")}\n{startbtn}\n{item("Profile")}\n</div>'

def page(title, body, active, pad="58px 20px 0", gap=20):
    tb = tabbar(active) if active else ""
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<style>
body{{margin:0;font-family:-apple-system,"SF Pro Text",system-ui,sans-serif;color:{PAPER}}}
button{{font:inherit;cursor:pointer}}
</style>
</helmet>
<div style="width: 390px; height: 844px; box-sizing: border-box; background: {BG}; padding: {pad}; display: flex; flex-direction: column; gap: {gap}px; overflow: hidden">
{body}
{tb}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":390,"height":844}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''

def area(path, w, h, gid, last=None, extra=""):
    dot = f'<circle cx="{last[0]}" cy="{last[1]}" r="9" fill="{WATER}" fill-opacity="0.22"/><circle cx="{last[0]}" cy="{last[1]}" r="4" fill="{PAPER}"/>' if last else ""
    return f'''<defs><linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{WATER}" stop-opacity="0.30"/><stop offset="1" stop-color="{WATER}" stop-opacity="0"/></linearGradient></defs>
<path d="{path} L{w} {h} L0 {h} Z" fill="url(#{gid})"/>
<path d="{path}" fill="none" stroke="{WATER}" stroke-opacity="0.22" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="{path}" fill="none" stroke="{WATER}" stroke-width="1.750" stroke-linecap="round" stroke-linejoin="round"/>
{dot}{extra}'''

def stat3(items):
    cells = ""
    for i, (l, v) in enumerate(items):
        b = f"border-left: 1px solid {HAIR}; padding-left: 16px; " if i else ""
        cells += f'<div style="{b}flex: 1; display: flex; flex-direction: column; gap: 6px">{caps(l)}<div style="{ROUND}; font-size: 28px; font-weight: 500; letter-spacing: -0.01em">{v}</div></div>'
    return f'<div style="display: flex; gap: 0">{cells}</div>'

# ============ Home ============
GLYPH = {
 "Running": '<circle cx="15.5" cy="4.300" r="2.100" fill="currentColor"/><g fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M13.800 8.200 L10.800 13.800"/><path d="M13.500 8.600 L16.800 11 L19.600 9.800"/><path d="M13.500 8.600 L9.800 9 L7.600 11.800"/><path d="M10.800 13.800 L14.400 16.200 L13.600 20.800"/><path d="M10.800 13.800 L8.600 17.200 L4.400 17.400"/></g>',
 "Walking": '<circle cx="12.600" cy="3.900" r="2.100" fill="currentColor"/><g fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12.200 7.800 L11.600 13.600"/><path d="M12.200 8.600 L15 11.200 L16 13.400"/><path d="M12.200 8.600 L9.600 10.800 L9.200 13.400"/><path d="M11.600 13.600 L14 17.200 L15 21"/><path d="M11.600 13.600 L10.200 17.400 L8.200 21"/></g>',
 "Bodybuilding": '<path d="M8 12h8" stroke="currentColor" stroke-width="2" stroke-linecap="round"/><rect x="5.200" y="6.500" width="3.200" height="11" rx="1.400" fill="currentColor"/><rect x="15.600" y="6.500" width="3.200" height="11" rx="1.400" fill="currentColor"/><rect x="2.200" y="9" width="2.200" height="6" rx="1.100" fill="currentColor"/><rect x="19.600" y="9" width="2.200" height="6" rx="1.100" fill="currentColor"/>',
}
def glyph(kind, size=40):
    return f'<div style="flex: none; width: {size}px; height: {size}px; border-radius: {size//2}px; background: rgba(246,244,239,0.07); border: 1px solid rgba(246,244,239,0.10); display: flex; align-items: center; justify-content: center"><svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true">{GLYPH[kind]}</svg></div>'

htop = f"""<div style="display: flex; align-items: center; justify-content: space-between; min-height: 44px">
<div style="display: flex; flex-direction: column; gap: 3px">
<h1 style="margin: 0; font-size: 28px; line-height: 1.1; font-weight: 700; letter-spacing: -0.01em">Today</h1>
<div style="font-size: 13px; color: {MUTED}">Sunday 27 December</div>
</div>
<div style="display: flex; align-items: center; gap: 7px; height: 32px; padding: 0 12px; border-radius: 16px; background: rgba(246,244,239,0.06); border: 1px solid rgba(246,244,239,0.10); font-size: 12px; font-weight: 600"><svg width="13" height="12" viewBox="0 0 20 18" aria-hidden="true"><path d="M10 17 C4 12 1 9 1 5.500 A4.500 4.500 0 0 1 10 4 A4.500 4.500 0 0 1 19 5.500 C19 9 16 12 10 17 Z" fill="{WATER}"/></svg><span style="{ROUND}; font-size: 13px">72 <span style="font-weight: 500; color: {MUTED}">bpm</span></span><span style="width: 1px; height: 14px; background: rgba(246,244,239,0.18)"></span><svg width="22" height="11" viewBox="0 0 22 11" aria-hidden="true"><rect x="0.500" y="0.500" width="18" height="10" rx="3" fill="none" stroke="{PAPER}" stroke-opacity="0.55"/><rect x="2" y="2" width="12.800" height="7" rx="1.600" fill="{PAPER}"/><rect x="19.800" y="3.500" width="1.700" height="4" rx="0.850" fill="{PAPER}" fill-opacity="0.55"/></svg><span style="{ROUND}; font-size: 13px">85%</span></div>
</div>"""
spark = "M0 50 C10 49 16 42 26 40 S44 47 54 44 S72 22 84 18 S104 12 114 15 S132 34 144 38 S152 30 158 28"
hero = f"""<div style="display: flex; align-items: flex-end; justify-content: space-between; padding: 6px 0 2px">
<div style="display: flex; flex-direction: column; gap: 6px">
<div style="{ROUND}; font-size: 104px; line-height: 0.9; font-weight: 300; letter-spacing: -0.03em">72</div>
<div style="font-size: 11px; font-weight: 600; letter-spacing: 0.16em; color: {MUTED}">BPM · ZONE 0</div>
</div>
<svg role="img" aria-label="Heart rate over the last five minutes" width="164" height="74" viewBox="0 0 164 74">{area(spark, 158, 74, "gh", (158, 28))}</svg>
</div>"""
ACTS = [("Running", "17:10", "54 min", "148", ZPC), ("Bodybuilding", "12:30", "45 min", "118", [35, 40, 20, 5, 0, 0]), ("Walking", "07:40", "32 min", "98", [60, 35, 5, 0, 0, 0])]
arows = ""
for kind, t, dur, avg, zp in ACTS:
    zb = "".join(f'<div style="flex: {p}; height: 7px; border-radius: 3.500px; background: {ZC[i]}"></div>' for i, p in enumerate(zp) if p)
    arows += f"""<div style="display: flex; flex-direction: column; gap: 12px; padding: 14px 16px; border-radius: 18px; background: rgba(246,244,239,0.075); border: 1px solid rgba(246,244,239,0.06)">
<div style="display: flex; align-items: center; gap: 12px">
{glyph(kind)}
<div style="flex: 1; display: flex; flex-direction: column; gap: 2px">
<div style="font-size: 16px; font-weight: 600">{kind}</div>
<div style="{ROUND}; font-size: 13px; color: {MUTED}">{t} · {dur}</div>
</div>
<div style="display: flex; flex-direction: column; align-items: flex-end; gap: 1px"><div><span style="{ROUND}; display: inline-block; min-width: 40px; text-align: right; font-size: 22px; font-weight: 500">{avg}</span> <span style="font-size: 12px; color: {SEC}">bpm</span></div><div style="font-size: 11px; font-weight: 500; color: {SEC}">Avg HR</div></div>
<div style="font-size: 20px; color: {MUTED}; opacity: 0.7">›</div>
</div>
<div style="display: flex; gap: 2px">{zb}</div>
</div>
"""
acts = f'<div style="display: flex; flex-direction: column; gap: 10px">\n{caps("Activities today", "padding-left: 2px")}\n{arows}</div>'
chips = "".join(f'<div style="flex: 1; display: flex; align-items: center; justify-content: center; height: 36px; border-radius: 18px; font-size: 13px; font-weight: {700 if i == 0 else 500}; background: {"rgba(246,244,239,0.14)" if i == 0 else "transparent"}; border: 1px solid {"rgba(246,244,239,0.55)" if i == 0 else "rgba(246,244,239,0.12)"}; color: {PAPER if i == 0 else MUTED}">{n}</div>' for i, n in enumerate(["Running", "Walking", "Bodybuilding"]))
start = f"""<div style="display: flex; flex-direction: column; gap: 12px">
<div style="display: flex; gap: 8px">{chips}</div>
<button style="min-height: 56px; border: 0; border-radius: 28px; background: {PAPER}; color: {INK}; font-size: 16px; font-weight: 700; letter-spacing: 0.02em; box-shadow: 0 10px 28px rgba(0,0,0,0.4), 0 0 0 5px rgba(246,244,239,0.07)">Start activity</button>
</div>"""
HEART = 'M10 17 C4 12 1 9 1 5.500 A4.500 4.500 0 0 1 10 4 A4.500 4.500 0 0 1 19 5.500 C19 9 16 12 10 17 Z'
def battery(pct, low=False):
    w = max(2.500, 12.800 * pct / 100); col = "#F29A5C" if low else PAPER
    return f'<svg width="22" height="11" viewBox="0 0 22 11" aria-hidden="true"><rect x="0.500" y="0.500" width="18" height="10" rx="3" fill="none" stroke="{PAPER}" stroke-opacity="0.55"/><rect x="2" y="2" width="{w:.1f}" height="7" rx="1.600" fill="{col}"/><rect x="19.800" y="3.500" width="1.700" height="4" rx="0.850" fill="{PAPER}" fill-opacity="0.55"/></svg>'
def pill(state="live"):
    box = f'display: flex; align-items: center; gap: 7px; height: 32px; padding: 0 12px; border-radius: 16px; background: rgba(246,244,239,0.06); border: 1px solid rgba(246,244,239,0.10); font-size: 12px; font-weight: 600'
    div = '<span style="width: 1px; height: 14px; background: rgba(246,244,239,0.18)"></span>'
    hr = f'<span style="position: relative; display: flex; width: 13px; height: 12px"><span style="position: absolute; left: -4.500px; top: -5px; width: 22px; height: 22px; border-radius: 11px; background: rgba(79,179,200,0.18)"></span><svg width="13" height="12" viewBox="0 0 20 18" aria-hidden="true" style="position: relative"><path d="{HEART}" fill="{WATER}"/></svg></span><span style="{ROUND}; font-size: 13px">72 <span style="font-weight: 500; color: {SEC}">bpm</span></span>'
    if state == "live":
        inner = hr + div + battery(85) + f'<span style="{ROUND}; font-size: 13px">85%</span>'
    elif state == "low":
        inner = hr + div + battery(12, True) + f'<span style="{ROUND}; font-size: 13px">12% · Low</span>'
    elif state == "connecting":
        inner = f'<svg width="14" height="14" viewBox="0 0 14 14" aria-hidden="true"><circle cx="7" cy="7" r="5.500" fill="none" stroke="{PAPER}" stroke-opacity="0.25" stroke-width="2"/><path d="M7 1.500 A5.500 5.500 0 0 1 12.500 7" fill="none" stroke="{PAPER}" stroke-width="2" stroke-linecap="round"/></svg><span style="color: {SEC}">Connecting…</span>'
    else:
        inner = f'<svg width="13" height="12" viewBox="0 0 20 18" aria-hidden="true"><path d="{HEART}" fill="none" stroke="{MUTED}" stroke-width="2"/></svg><span style="color: {SEC}">Not connected</span>'
    return f'<div style="{box}">{inner}</div>'
def top(title, sub, state="live"):
    return f"""<div style="display: flex; align-items: center; justify-content: space-between; min-height: 44px">
<div style="display: flex; flex-direction: column; gap: 3px">
<h1 style="margin: 0; font-size: 28px; line-height: 1.1; font-weight: 700; letter-spacing: -0.01em">{title}</h1>
<div style="font-size: 13px; color: {SEC}">{sub}</div>
</div>
{pill(state)}
</div>"""
def weekstrip(selected, dots, can_next=False, today=27):
    cells = ""
    for d, n in zip("MTWTFSS", range(21, 28)):
        sel = n == selected; tod = n == today
        if sel: look = f"background: {PAPER}; color: {INK}; font-weight: 700"
        elif tod: look = f"border: 1.500px solid {WATER}; color: {PAPER}; font-weight: 700; box-sizing: border-box"
        else: look = f"color: {PAPER}; font-weight: 500"
        cells += f"""<div style="flex: 1; display: flex; flex-direction: column; align-items: center; gap: 6px">
<div style="font-size: 10.500px; font-weight: 600; letter-spacing: 0.1em; color: {SEC}">{d}</div>
<div style="width: 36px; height: 36px; border-radius: 18px; display: flex; align-items: center; justify-content: center; {ROUND}; font-size: 15px; {look}">{n}</div>
<div style="width: 4px; height: 4px; border-radius: 2px; background: {WATER if n in dots else "transparent"}"></div>
</div>"""
    def arrow(ch, on):
        return f'<div style="flex: none; width: 28px; height: 28px; margin-bottom: 10px; border-radius: 14px; background: rgba(246,244,239,{0.09 if on else 0.03}); display: flex; align-items: center; justify-content: center; font-size: 18px; line-height: 1; padding-bottom: 2px; box-sizing: border-box; color: {PAPER}; opacity: {1 if on else 0.3}">{ch}</div>'
    return f'<div style="display: flex; align-items: flex-end; gap: 4px; margin: 0 -6px">{arrow("‹", True)}{cells}{arrow("›", can_next)}</div>'
htop = top("Today", "Sunday 27 December")
week = weekstrip(27, {21, 23, 24, 26, 27})
home = page("Nadi home", "\n\n".join([htop, hero, acts, start]), "Home", gap=20)

summary = f'<div style="display: flex; align-items: baseline; justify-content: space-between; padding: 0 2px">{caps("Activities")}<div style="{ROUND}; font-size: 13px; color: {MUTED}">3 · 2 h 11 min</div></div>'
legend = '<div style="display: flex; justify-content: space-between; padding: 4px 2px 0">' + "".join(f'<div style="display: flex; align-items: center; gap: 5px; font-size: 10.500px; color: {MUTED}; opacity: 0.85"><span style="width: 7px; height: 7px; border-radius: 3.500px; background: {ZC[i]}"></span>{"Rest" if i == 0 else "Zone " + str(i)}</div>' for i in range(6)) + '</div>'
alist = f'<div style="display: flex; flex-direction: column; gap: 13px">\n{summary}\n{arows}\n</div>'
DAYS = [("M", 21, 1), ("T", 22, 0), ("W", 23, 1), ("T", 24, 1), ("F", 25, 0), ("S", 26, 1), ("S", 27, 1)]
cells = ""
for d, n, has in DAYS:
    on = n == 27
    cells += f"""<div style="flex: 1; display: flex; flex-direction: column; align-items: center; gap: 6px">
<div style="font-size: 10.500px; font-weight: 600; letter-spacing: 0.1em; color: {MUTED}; opacity: 0.8">{d}</div>
<div style="width: 36px; height: 36px; border-radius: 18px; display: flex; align-items: center; justify-content: center; {ROUND}; font-size: 15px; font-weight: {700 if on else 500}; background: {PAPER if on else "transparent"}; color: {INK if on else PAPER}">{n}</div>
<div style="width: 4px; height: 4px; border-radius: 2px; background: {WATER if has else "transparent"}"></div>
</div>"""
week = f'<div style="display: flex; align-items: center; gap: 2px"><div style="font-size: 20px; color: {MUTED}; opacity: 0.7; padding: 0 2px 10px 0">‹</div>{cells}</div>'
home = page("Nadi home", "\n\n".join([htop, weekstrip(27, {21, 23, 24, 26, 27}), alist]), "Home", gap=22)

def empty(title, sub, link=""):
    l = f'<div style="margin-top: 6px; height: 36px; padding: 0 16px; border-radius: 18px; border: 1px solid rgba(246,244,239,0.3); display: flex; align-items: center; font-size: 13px; font-weight: 600">{link}</div>' if link else ""
    return f"""<div style="flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 12px; padding-bottom: 40px">
<svg width="64" height="40" viewBox="0 0 64 40" aria-hidden="true"><path d="M4 22 h14 l6 -15 l10 28 l6 -13 h20" fill="none" stroke="{WATER}" stroke-width="2.500" stroke-linecap="round" stroke-linejoin="round"/></svg>
<div style="font-size: 20px; font-weight: 600">{title}</div>
<div style="font-size: 14px; color: {SEC}">{sub}</div>
{l}
</div>"""
def nofloat(html): return html.replace("margin-top: auto; margin-bottom: 24px", "margin-bottom: 24px")
home_empty = nofloat(page("Nadi home, empty", "\n\n".join([htop, weekstrip(27, {21, 23, 24, 26}), empty("No activities today", "Tap Start to record an activity.")]), "Home", gap=22))
home_past = nofloat(page("Nadi home, earlier day", "\n\n".join([top("Friday", "25 December"), weekstrip(25, {21, 23, 24, 26, 27}, can_next=False), empty("No activities on this day", "Nothing was recorded on Friday 25 December.", "Back to today")]), "Home", gap=22))
strow = lambda lab, st: f'<div style="display: flex; align-items: center; justify-content: space-between; min-height: 56px; border-bottom: 1px solid {HAIR}"><div style="font-size: 14px; color: {SEC}">{lab}</div>{pill(st)}</div>'
states = page("Nadi strap states", "\n\n".join([f'<div style="font-size: 16px; font-weight: 700; letter-spacing: 0.16em">STRAP STATES</div>', '<div style="display: flex; flex-direction: column">' + strow("Connected", "live") + strow("Connecting", "connecting") + strow("Not connected", "off") + strow("Low battery", "low") + '</div>']), None, pad="28px 20px 0", gap=10).replace("height: 844px", "height: 330px").replace('"height":844', '"height":330')

srows = ""
SHEET = ["Running", "Walking", "Bodybuilding"]
for i, k in enumerate(SHEET):
    sep = "" if i == len(SHEET) - 1 else f"border-bottom: 1px solid {HAIR}; "
    srows += f"""<div style="{sep}display: flex; align-items: center; gap: 14px; min-height: 68px">
{glyph(k, 44)}
<div style="flex: 1; font-size: 17px; font-weight: 600">{k}</div>
<div style="font-size: 20px; color: {MUTED}; opacity: 0.7">›</div>
</div>
"""
sheet = f"""<div style="margin: auto -20px 0; padding: 10px 24px 40px; border-radius: 30px 30px 0 0; background: #1A222C; border-top: 1px solid rgba(246,244,239,0.14); box-shadow: 0 -24px 60px rgba(0,0,0,0.6); display: flex; flex-direction: column; gap: 6px">
<div style="align-self: center; width: 40px; height: 5px; border-radius: 3px; background: rgba(246,244,239,0.28)"></div>
<div style="display: flex; align-items: center; justify-content: space-between; min-height: 56px">
<div style="font-size: 22px; font-weight: 700; letter-spacing: -0.01em">Start activity</div>
<div style="width: 34px; height: 34px; border-radius: 17px; background: rgba(246,244,239,0.08); display: flex; align-items: center; justify-content: center; font-size: 15px; color: {MUTED}">✕</div>
</div>
<div style="display: flex; flex-direction: column">
{srows}</div>
</div>"""
WDOTS = {21, 23, 24, 26, 27}
dim = f'<div style="opacity: 0.28; display: flex; flex-direction: column; gap: 22px">{htop}{weekstrip(27, WDOTS)}{alist}</div>'
picker = page("Nadi start activity", "\n\n".join([dim, sheet]), None, gap=0).replace("overflow: hidden", "overflow: hidden; position: relative").replace(f'{dim}\n\n<div style="margin: auto -20px 0;', f'{dim}\n\n<div style="position: absolute; left: 0; right: 0; bottom: 0; margin: 0;')


# ============ Live activity ============
bar = f"""<div style="display: flex; flex-direction: column; align-items: center; gap: 6px">
<div style="display: flex; align-items: center; gap: 8px; height: 30px; padding: 0 14px 0 10px; border-radius: 15px; background: rgba(246,244,239,0.06); border: 1px solid rgba(246,244,239,0.10); font-size: 11px; font-weight: 600; letter-spacing: 0.16em"><svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true">{GLYPH["Running"]}</svg>RUNNING<span style="width: 6px; height: 6px; border-radius: 3px; margin-left: 2px; background: {WATER}; box-shadow: 0 0 8px {WATER}"></span></div>
<div style="{ROUND}; font-size: 54px; line-height: 1.1; font-weight: 300; letter-spacing: -0.01em">00:10:33</div>
</div>"""
kind = ""
circle = f"""<div style="position: relative; align-self: center; margin-top: 18px; width: 208px; height: 208px; border-radius: 104px; background: rgba(8,10,13,0.62); box-shadow: 0 18px 48px rgba(0,0,0,0.5), inset 0 1px 0 rgba(246,244,239,0.08); display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 2px">
<svg width="208" height="208" viewBox="0 0 208 208" aria-hidden="true" style="position: absolute; inset: 0"><circle cx="104" cy="104" r="101" fill="none" stroke="{PAPER}" stroke-opacity="0.10" stroke-width="2"/><circle cx="104" cy="104" r="101" fill="none" stroke="{ZC[2]}" stroke-width="2.500" stroke-linecap="round" stroke-dasharray="444 635" transform="rotate(-90 104 104)"/></svg>
<svg width="16" height="15" viewBox="0 0 20 18" aria-hidden="true" style="opacity: 0.8"><path d="M10 17 C4 12 1 9 1 5.500 A4.500 4.500 0 0 1 10 4 A4.500 4.500 0 0 1 19 5.500 C19 9 16 12 10 17 Z" fill="{PAPER}"/></svg>
<div style="{ROUND}; font-size: 84px; line-height: 1.05; font-weight: 300; letter-spacing: -0.03em">135</div>
<div style="font-size: 11px; font-weight: 600; letter-spacing: 0.16em; color: {MUTED}">ZONE 2</div>
</div>"""
lpath = "M0 200 C4 160 8 120 16 104 S24 62 34 58 S44 80 52 74 S60 92 68 84 S84 68 96 76 S112 66 124 72 S140 58 152 64 S168 74 180 70 S196 48 208 52 S222 40 234 44 S248 50 256 82 S266 88 276 80 S296 86 310 84 S330 66 340 70 S356 82 368 78 S380 84 390 76"
lchart = f'<svg role="img" aria-label="Heart rate during this activity, holding near 135 beats per minute" width="390" height="300" viewBox="0 0 390 300" style="flex: 1; min-height: 0; margin-top: 6px" preserveAspectRatio="none"><g transform="translate(0,20)">{area(lpath, 390, 280, "gl")}</g></svg>'
controls = f"""<div style="display: flex; align-items: center; justify-content: center; gap: 28px; padding: 22px 0 34px">
<div style="display: flex; flex-direction: column; align-items: center; gap: 6px; width: 72px">
<div style="width: 56px; height: 56px; border-radius: 28px; border: 1px solid rgba(246,244,239,0.35); background: rgba(246,244,239,0.05); display: flex; align-items: center; justify-content: center"><div style="width: 16px; height: 16px; border-radius: 4px; background: {PAPER}"></div></div>
<div style="font-size: 11px; font-weight: 600; letter-spacing: 0.04em; color: {MUTED}">End</div>
</div>
<div style="display: flex; flex-direction: column; align-items: center; gap: 6px; width: 84px">
<div style="width: 76px; height: 76px; border-radius: 38px; background: {PAPER}; display: flex; align-items: center; justify-content: center; box-shadow: 0 0 0 6px rgba(246,244,239,0.08), 0 0 34px rgba(79,179,200,0.45), 0 14px 30px rgba(0,0,0,0.55)"><svg width="22" height="24" viewBox="0 0 22 24" aria-hidden="true"><rect x="3" y="2" width="5.500" height="20" rx="2" fill="{INK}"/><rect x="13.500" y="2" width="5.500" height="20" rx="2" fill="{INK}"/></svg></div>
<div style="font-size: 11px; font-weight: 700; letter-spacing: 0.04em">Pause</div>
</div>
<div style="width: 72px"></div>
</div>"""
lstats = f'<div style="padding: 14px 20px 0">{stat3([("Average", "136"), ("Peak", "148"), ("Lowest", "96")])}</div>'
live = page("Nadi activity", "\n\n".join([bar, circle, lchart, lstats, controls]), None, pad="58px 0 0", gap=0)

# ============ Zones ============
ztop = f"""<div style="display: flex; align-items: center; gap: 12px; min-height: 44px">
<div style="flex: none; width: 40px; height: 40px; border-radius: 20px; background: rgba(246,244,239,0.07); border: 1px solid rgba(246,244,239,0.10); display: flex; align-items: center; justify-content: center; font-size: 22px; line-height: 1; padding-bottom: 3px; box-sizing: border-box">‹</div>
<div style="flex: 1; display: flex; flex-direction: column; gap: 2px">
<div style="font-size: 16px; font-weight: 700; letter-spacing: 0.16em">RUNNING</div>
<div style="font-size: 13px; color: {MUTED}">Today, 17:10 to 18:04</div>
</div>
<div style="display: flex; flex-direction: column; align-items: flex-end; gap: 2px">
{caps("Duration")}
<div style="{ROUND}; font-size: 20px; font-weight: 500">0:54:00</div>
</div>
</div>"""
def zy(b): return 160 - (b - 75) / 115 * 150
X0, X1 = 34, 350
grid = "".join(f'<line x1="{X0}" y1="{zy(b):.1f}" x2="{X1}" y2="{zy(b):.1f}" stroke="{PAPER}" stroke-opacity="0.07"/><text x="{X0-8}" y="{zy(b)+3.500:.1f}" text-anchor="end" font-size="10" fill="{MUTED}">{b}</text>' for b in [100, 125, 150, 175])
xt = [("17:10", X0, "start"), ("17:28", X0 + (X1-X0)/3, "middle"), ("17:46", X0 + 2*(X1-X0)/3, "middle"), ("18:04", X1, "end")]
xticks = "".join(f'<line x1="{x:.1f}" y1="160" x2="{x:.1f}" y2="164" stroke="{PAPER}" stroke-opacity="0.3"/><text x="{x:.1f}" y="178" text-anchor="{a}" font-size="10" fill="{MUTED}">{l}</text>' for l, x, a in xt)
zpath = "M34 143 C46 118 54 98 68 90 S94 78 110 72 S132 52 148 46 S166 66 182 62 S206 36 224 35 S248 50 262 46 S288 36 302 40 S328 76 340 112 S347 134 350 141"
zchart = f"""<svg role="img" aria-label="Heart rate during the run from 17:10 to 18:04, between 88 and 171 beats per minute" width="350" height="184" viewBox="0 0 350 184">
{grid}
<line x1="{X0}" y1="6" x2="{X0}" y2="160" stroke="{PAPER}" stroke-opacity="0.3"/>
<line x1="{X0}" y1="160" x2="{X1}" y2="160" stroke="{PAPER}" stroke-opacity="0.3"/>
{xticks}
<text x="0" y="10" font-size="9" letter-spacing="1" fill="{MUTED}">BPM</text>
<defs><linearGradient id="gz" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{WATER}" stop-opacity="0.30"/><stop offset="1" stop-color="{WATER}" stop-opacity="0"/></linearGradient></defs>
<path d="{zpath} L350 159.500 L34 159.500 Z" fill="url(#gz)"/>
<path d="{zpath}" fill="none" stroke="{WATER}" stroke-opacity="0.22" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="{zpath}" fill="none" stroke="{WATER}" stroke-width="1.750" stroke-linecap="round" stroke-linejoin="round"/>
</svg>"""
HATCH = "repeating-linear-gradient(135deg, rgba(246,244,239,0.10) 0 2px, transparent 2px 6px)"
rows = ""
for i in range(5, -1, -1):
    w = ZPC[i] / 29 * 100
    rows += f"""<div style="display: flex; flex-direction: column; gap: 9px; padding: 11px 16px 12px; border-radius: 16px; {CARD}">
<div style="display: flex; align-items: baseline; justify-content: space-between">
<div style="font-size: 11px; font-weight: 700; letter-spacing: 0.14em">{ZL[i]} <span style="color: {ZC[i]}; margin-left: 4px">{ZPC[i]}%</span></div>
<div style="{ROUND}; font-size: 18px; font-weight: 500">{ZT[i][0]}<span style="font-size: 12px; color: {MUTED}">:{ZT[i][1]}</span></div>
</div>
<div style="height: 8px; border-radius: 4px; background: {HATCH}"><div style="width: {w:.0f}%; height: 8px; border-radius: 4px; background: {ZC[i]}; box-shadow: 0 0 12px {ZC[i]}55"></div></div>
</div>
"""
zlist = f'<div style="display: flex; flex-direction: column; gap: 7px">\n{rows}</div>'
zstats = stat3([("Average", "148"), ("Peak", "171"), ("Lowest", "88")])
zones = page("Nadi activity detail", "\n\n".join([ztop, zchart, zstats, zlist]), None, gap=20)

# ============ Profile ============
def prow(label, value, last=False):
    sep = "" if last else f"border-bottom: 1px solid {HAIR}; "
    return f'''<div style="{sep}display: flex; align-items: center; justify-content: space-between; min-height: 52px">
<div style="font-size: 15px; color: {MUTED}">{label}</div>
<div style="{ROUND}; font-size: 17px; font-weight: 500">{value}</div>
</div>'''
def group(inner):
    return f'<div style="display: flex; flex-direction: column; padding: 0 18px; border-radius: 18px; {CARD}">\n{inner}\n</div>'
ptop = f'''<div style="display: flex; align-items: center; justify-content: space-between; min-height: 44px">
<h1 style="margin: 0; font-size: 16px; font-weight: 700; letter-spacing: 0.16em">PROFILE</h1>
<div style="font-size: 15px; font-weight: 600">Edit</div>
</div>'''
about = group(prow("Name", "Asha") + prow("Age", "28") + prow("Gender", "Female") + prow("Height", "168 cm") + prow("Weight", "62 kg", last=True))
heart = group(prow("Max heart rate", "188 bpm") + prow("Resting heart rate", "54 bpm", last=True))
strap = group(prow("WHOOP 4.0", "Live · 85%", last=True))
profile = page("Nadi profile", "\n\n".join([ptop, about, heart, strap]), "Profile", gap=16)


# ============ Strap ============
MONO = "font-family: ui-monospace, 'SF Mono', Menlo, monospace"
stop_ = f"""<div style="display: flex; align-items: center; gap: 12px; min-height: 44px">
<div style="flex: none; width: 40px; height: 40px; border-radius: 20px; background: rgba(246,244,239,0.07); border: 1px solid rgba(246,244,239,0.10); display: flex; align-items: center; justify-content: center; font-size: 22px; line-height: 1; padding-bottom: 3px; box-sizing: border-box">‹</div>
<div style="flex: 1; display: flex; flex-direction: column; gap: 3px">
<div style="font-size: 16px; font-weight: 700; letter-spacing: 0.16em">WHOOP 4.0</div>
<div style="display: flex; align-items: center; gap: 6px; font-size: 13px; color: {SEC}"><span style="width: 6px; height: 6px; border-radius: 3px; background: {ZC[3]}"></span>Live</div>
</div>
<div style="display: flex; align-items: center; gap: 7px; {ROUND}; font-size: 14px; font-weight: 600">{battery(85)}85%</div>
</div>"""
shero = f"""<div style="display: flex; align-items: flex-end; justify-content: space-between; padding-top: 4px">
<div style="display: flex; flex-direction: column; gap: 2px">
{caps("Heart rate")}
<div style="display: flex; align-items: baseline; gap: 8px"><span style="{ROUND}; font-size: 68px; font-weight: 300; letter-spacing: -0.02em; line-height: 1">89</span><span style="font-size: 15px; font-weight: 500; color: {SEC}">bpm</span></div>
</div>
<div style="display: flex; flex-direction: column; align-items: flex-end; gap: 3px; padding-bottom: 8px; font-size: 12px; color: {SEC}">
<span>10 s median</span>
<span style="{ROUND}">89 to 156 in 5 min</span>
</div>
</div>"""
spath = "M0 34 C30 31 60 36 96 33 S140 35 160 34 C200 40 250 78 300 100 S360 122 390 128"
sgrid = "".join(f'<line x1="0" y1="{y}" x2="390" y2="{y}" stroke="{PAPER}" stroke-opacity="0.06"/><text x="370" y="{y-5}" text-anchor="end" font-size="10" fill="{MUTED}">{b}</text>' for b, y in [(150, 42), (100, 112)])
schart = f"""<div style="margin: 0 -20px; display: flex; flex-direction: column; gap: 6px">
<svg role="img" aria-label="Heart rate over the last five minutes, falling from 156 to 89 beats per minute" width="390" height="150" viewBox="0 0 390 150">{sgrid}{area(spath, 390, 150, "gs")}</svg>
<div style="display: flex; justify-content: space-between; padding: 0 20px; font-size: 11px; color: {SEC}"><span>5 min ago</span><span>now</span></div>
</div>"""
def sstat(items):
    cells = ""
    for i, (l, v, u) in enumerate(items):
        b = f"border-left: 1px solid {HAIR}; padding-left: 14px; " if i else ""
        cells += f'<div style="{b}flex: 1; display: flex; flex-direction: column; gap: 6px">{caps(l)}<div style="{ROUND}; font-size: 26px; font-weight: 500">{v}<span style="font-size: 13px; font-weight: 500; color: {SEC}; margin-left: 3px">{u}</span></div></div>'
    return f'<div style="display: flex">{cells}</div>'
shrv = f"""<div style="display: flex; flex-direction: column; gap: 14px; padding: 16px 18px; border-radius: 18px; {CARD}">
<div style="display: flex; align-items: center; justify-content: space-between">
<div style="font-size: 15px; font-weight: 600">Heart rate variability</div>
<div style="font-size: 11px; font-weight: 600; color: {SEC}; padding: 3px 9px; border-radius: 10px; border: 1px solid {HAIR}">Estimate</div>
</div>
{sstat([("RMSSD", "9", "ms"), ("SDNN", "74", "ms"), ("Mean NN", "521", "ms")])}
<div style="{ROUND}; font-size: 12px; color: {SEC}">300 of 300 beats used · last beat 673 ms</div>
</div>"""
sraw = f"""<div style="display: flex; flex-direction: column; gap: 10px; padding: 16px 18px; border-radius: 18px; {CARD}">
<div style="display: flex; align-items: center; justify-content: space-between">
<div style="font-size: 15px; font-weight: 600">Raw packet</div>
<div style="{MONO}; font-size: 11px; color: {SEC}">0x2A37</div>
</div>
<div style="{MONO}; font-size: 19px; letter-spacing: 0.02em; color: {WATER}">10 57 c9 02 b1 02</div>
<div style="{MONO}; font-size: 11.500px; color: {SEC}">87 bpm · R-R 696, 673 ms</div>
<div style="display: flex; align-items: center; justify-content: space-between; padding-top: 10px; border-top: 1px solid {HAIR}">
<div style="{ROUND}; font-size: 13px; color: {SEC}">2,450 packets recorded</div>
<div style="font-size: 13px; font-weight: 600; height: 32px; padding: 0 14px; border-radius: 16px; border: 1px solid rgba(246,244,239,0.30); display: flex; align-items: center">Export</div>
</div>
</div>"""
sforget = f'<div style="align-self: center; min-height: 44px; display: flex; align-items: center; font-size: 14px; font-weight: 500; color: #F2857C">Forget this strap</div>'
strap_page = page("Nadi strap", "\n\n".join([stop_, shero, schart, shrv, sraw, sforget]), None, gap=18)


# ============ Strap v2: device page ============
GOOD = ZC[3]
def bar_top(title):
    return f"""<div style="display: flex; align-items: center; gap: 12px; min-height: 44px">
<div style="flex: none; width: 40px; height: 40px; border-radius: 20px; background: rgba(246,244,239,0.07); border: 1px solid rgba(246,244,239,0.10); display: flex; align-items: center; justify-content: center; font-size: 22px; line-height: 1; padding-bottom: 3px; box-sizing: border-box">‹</div>
<div style="font-size: 16px; font-weight: 700; letter-spacing: 0.16em">{title}</div>
</div>"""
strap_art = f"""<svg width="76" height="84" viewBox="0 0 76 84" aria-hidden="true">
<rect x="14" y="5" width="48" height="74" rx="24" fill="none" stroke="{PAPER}" stroke-opacity="0.16" stroke-width="11"/>
<rect x="14" y="5" width="48" height="74" rx="24" fill="none" stroke="{PAPER}" stroke-opacity="0.10" stroke-width="11" stroke-dasharray="2 3"/>
<rect x="3" y="24" width="24" height="36" rx="8" fill="#1B242E" stroke="{PAPER}" stroke-opacity="0.55" stroke-width="1.500"/>
<circle cx="15" cy="36" r="2.500" fill="{GOOD}"/><circle cx="15" cy="48" r="2.500" fill="{GOOD}" fill-opacity="0.45"/>
<rect x="56" y="34" width="12" height="16" rx="3" fill="#1B242E" stroke="{PAPER}" stroke-opacity="0.40" stroke-width="1.500"/>
</svg>"""
overview = f"""<div style="display: flex; flex-direction: column; gap: 16px; padding: 18px; border-radius: 20px; {CARD}">
<div style="display: flex; align-items: center; gap: 16px">
{strap_art}
<div style="flex: 1; display: flex; flex-direction: column; gap: 6px">
<div style="font-size: 22px; font-weight: 700">WHOOP 4.0</div>
<div style="display: flex; align-items: center; gap: 7px; font-size: 14px; font-weight: 600; color: {GOOD}"><span style="width: 8px; height: 8px; border-radius: 4px; background: {GOOD}"></span>Connected</div>
</div>
</div>
<div style="display: flex; flex-direction: column; gap: 8px">
<div style="display: flex; align-items: baseline; justify-content: space-between">
<div style="font-size: 14px; color: {SEC}">Battery</div>
<div style="{ROUND}; font-size: 24px; font-weight: 500">85<span style="font-size: 14px; color: {SEC}; margin-left: 2px">%</span></div>
</div>
<div style="height: 8px; border-radius: 4px; background: rgba(246,244,239,0.10); overflow: hidden"><div style="width: 85%; height: 100%; border-radius: 4px; background: {PAPER}"></div></div>
</div>
</div>"""
def hrow(label, value, note="", last=False, good=False, h=46):
    sep = "" if last else f"border-bottom: 1px solid {HAIR}; "
    dot = f'<span style="width: 7px; height: 7px; border-radius: 3.500px; background: {GOOD}"></span>' if good else ""
    n = f'<span style="color: {SEC}; font-weight: 400"> · {note}</span>' if note else ""
    return f"""<div style="{sep}display: flex; align-items: center; justify-content: space-between; min-height: {h}px">
<div style="font-size: 15px; color: {SEC}">{label}</div>
<div style="display: flex; align-items: center; gap: 7px; {ROUND}; font-size: 15px; font-weight: 600">{dot}<span>{value}{n}</span></div>
</div>"""
def seclabel(t): return caps(t, "padding-left: 2px; opacity: 1; color: " + SEC)
def section(title, inner):
    return f'<div style="display: flex; flex-direction: column; gap: 8px">{seclabel(title)}{group(inner)}</div>'
health = section("Device health", hrow("Last data", "Just now") + hrow("Heart signal", "Good", "300 of 300 beats", good=True) + hrow("Bluetooth", "Strong", "−58 dBm", last=True, good=True))
ppath = "M0 12 C20 11 40 13 62 12 C82 14 104 30 126 38 S150 46 160 48"
preview = f"""<div style="display: flex; flex-direction: column; gap: 8px">{seclabel("Live sensor")}
<div style="display: flex; align-items: center; justify-content: space-between; gap: 16px; padding: 12px 18px; border-radius: 18px; {CARD}">
<div style="display: flex; align-items: baseline; gap: 6px"><span style="{ROUND}; font-size: 34px; font-weight: 400; line-height: 1">89</span><span style="font-size: 14px; font-weight: 500; color: {SEC}">bpm</span></div>
<svg role="img" aria-label="Heart rate over the last five minutes, falling from 156 to 89" width="160" height="56" viewBox="0 0 160 56">{area(ppath, 160, 56, "gp")}</svg>
</div></div>"""
def nrow(label, hint, sym="›"):
    return f"""<div style="border-bottom: 1px solid {HAIR}; display: flex; align-items: center; justify-content: space-between; min-height: 46px">
<div style="font-size: 15px; font-weight: 500">{label}</div>
<div style="display: flex; align-items: center; gap: 8px; font-size: 14px; color: {SEC}">{hint}<span style="font-size: 18px; color: {MUTED}; line-height: 1">{sym}</span></div>
</div>"""
forget_row = '<div style="display: flex; align-items: center; min-height: 46px; font-size: 15px; font-weight: 500; color: #F2857C">Forget this strap</div>'
settings = section("Device", hrow("Model", "WHOOP 4.0", h=42) + hrow("Device ID", "…7C2A", h=42) + nrow("Diagnostics", "HRV, raw packets", sym="⌄") + forget_row)
strap_page = page("Nadi strap", "\n\n".join([bar_top("STRAP"), overview, health, preview, settings]), None, gap=16)

diag_open = f"""<div style="display: flex; flex-direction: column; gap: 8px">{seclabel("Device")}
<div style="display: flex; flex-direction: column; padding: 0 18px; border-radius: 18px; {CARD}">
{hrow("Model", "WHOOP 4.0", h=42)}{hrow("Device ID", "…7C2A", h=42)}{nrow("Diagnostics", "", sym="⌃")}
<div style="display: flex; flex-direction: column; gap: 14px; padding: 16px 0; border-bottom: 1px solid {HAIR}">
<div style="display: flex; align-items: center; justify-content: space-between"><div style="font-size: 14px; font-weight: 600">Heart rate variability</div><div style="font-size: 11px; font-weight: 600; color: {SEC}; padding: 3px 9px; border-radius: 10px; border: 1px solid {HAIR}">Estimate</div></div>
{sstat([("RMSSD", "9", "ms"), ("SDNN", "74", "ms"), ("Mean NN", "521", "ms")])}
<div style="{ROUND}; font-size: 13px; color: {SEC}">300 of 300 beats used · last beat 673 ms</div>
</div>
<div style="display: flex; flex-direction: column; gap: 9px; padding: 16px 0; border-bottom: 1px solid {HAIR}">
<div style="display: flex; align-items: center; justify-content: space-between"><div style="font-size: 14px; font-weight: 600">Raw packet</div><div style="{MONO}; font-size: 12px; color: {SEC}">0x2A37</div></div>
<div style="{MONO}; font-size: 19px; letter-spacing: 0.02em; color: {WATER}">10 57 c9 02 b1 02</div>
<div style="{MONO}; font-size: 12px; color: {SEC}">87 bpm · R-R 696, 673 ms</div>
<div style="display: flex; align-items: center; justify-content: space-between; padding-top: 4px">
<div style="{ROUND}; font-size: 13px; color: {SEC}">2,450 packets recorded</div>
<div style="font-size: 13px; font-weight: 600; height: 32px; padding: 0 14px; border-radius: 16px; border: 1px solid rgba(246,244,239,0.30); display: flex; align-items: center">Export</div>
</div>
</div>
<div style="display: flex; flex-direction: column; gap: 5px; padding: 14px 0; border-bottom: 1px solid {HAIR}">
<div style="font-size: 14px; font-weight: 600">Connection drops</div>
<div style="{ROUND}; font-size: 13px; color: {SEC}">2 since launch · last 15:21, connection timed out</div>
</div>
{forget_row}
</div></div>"""
strap_diag = page("Nadi strap, diagnostics open", "\n\n".join([bar_top("STRAP"), f'<div style="opacity: 0.35">{preview}</div>', diag_open]), None, gap=16)

for name, html in [("Dashboard", home), ("HomeEmpty", home_empty), ("HomePast", home_past), ("States", states), ("Picker", picker), ("Activity", live), ("Zones", zones), ("Profile", profile), ("Strap", strap_page), ("StrapDiag", strap_diag)]:
    open(os.path.join(OUT, f"{name}.dc.html"), "w").write(html)
print("ok")
