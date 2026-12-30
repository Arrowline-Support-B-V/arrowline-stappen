# Intromail voor alle deelnemers (los van Supabase): uitleg app installeren, inloggen en stappen doorgeven.
# Gebruik: python3 emails/build_intro.py  →  emails/intro.html en emails/intro.txt
import os, re
src = open(os.path.join(os.path.dirname(__file__), "..", "supabase", "templates", "build.py"), encoding="utf-8").read()
exec(src[:src.index("\nT = {}")])                                     # hergebruik huisstijl (button, p, layout, ...)
APP = "https://stappenmet.arrowline.nl/app.html"

def box(title, rows, tint=PAPER):
    tr = "".join(f'''<tr><td width="34" valign="top" style="padding:0 12px 12px 0;"><table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr><td width="28" height="28" align="center" valign="middle" bgcolor="{RED}" style="border-radius:999px;font-family:{FONT};font-size:13px;font-weight:600;color:#ffffff;">{i + 1}</td></tr></table></td>
<td valign="top" style="padding:3px 0 12px 0;font-family:{FONT};font-size:15px;line-height:1.5;color:{INK};">{r}</td></tr>''' for i, r in enumerate(rows))
    return f'''<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 18px 0;"><tr><td bgcolor="{tint}" style="background:{tint};border-radius:18px;padding:20px 20px 10px 20px;border:1px solid {TINT};">
<p style="margin:0 0 14px 0;font-family:{FONT};font-size:17px;font-weight:600;color:{INK};">{title}</p><table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">{tr}</table></td></tr></table>'''

def img(name, alt):
    return f'<img src="{BASE}/uitleg-{name}.png" width="520" alt="{alt}" style="display:block;width:100%;max-width:520px;height:auto;border:0;border-radius:18px;margin:0 0 22px 0;">'

def h2(t):
    return f'<p style="margin:28px 0 12px 0;font-family:{FONT};font-size:12px;font-weight:600;letter-spacing:2px;text-transform:uppercase;color:{LINE};">{t}</p>'

def points():
    rows = [("10.000 – 12.499", "10"), ("12.500 – 14.999", "12"), ("15.000 – 17.499", "14"), ("17.500 – 19.999", "16"), ("20.000 of meer", "13")]
    tr = "".join(f'<tr><td style="padding:8px 0;border-top:1px solid {RULE};font-family:{FONT};font-size:15px;color:{INK};">{a} stappen</td><td align="right" style="padding:8px 0;border-top:1px solid {RULE};font-family:{FONT};font-size:15px;font-weight:600;color:{LINE};">{b} punten</td></tr>' for a, b in rows)
    return f'<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 10px 0;">{tr}</table>'

b = (
  p("Fijn dat je meedoet! Op <b>vrijdag 1 januari</b> gaan we van start: een maand lang samen stappen zetten, in teams, en elk team loopt voor een eigen goed doel. Hieronder lees je in drie stappen hoe je klaar bent voor de start.")
  + button(APP, "Open de app")
  + h2("Stap 1 · Zet de app op je telefoon")
  + box("iPhone (Safari)", [
      "Open <a href=\"" + APP + "\">stappenmet.arrowline.nl/app.html</a> in <b>Safari</b>.",
      "Tik onderin op de deelknop <b>(vierkantje met pijl omhoog)</b>.",
      "Kies <b>Zet op beginscherm</b> en tik op <b>Voeg toe</b>.",
      "Open de app voortaan via het rode icoon met het voetje."])
  + img("iphone-installeren", "iPhone: tik in Safari op Delen en kies Zet op beginscherm")
  + box("Android (Chrome)", [
      "Open <a href=\"" + APP + "\">stappenmet.arrowline.nl/app.html</a> in <b>Chrome</b>.",
      "Tik rechtsboven op de <b>drie puntjes</b>.",
      "Kies <b>App installeren</b> of <b>Toevoegen aan startscherm</b>.",
      "Open de app voortaan via het rode icoon met het voetje."])
  + img("android-installeren", "Android: tik in Chrome op de drie puntjes en kies App installeren")
  + h2("Stap 2 · Log in met je e-mailadres")
  + p("Open de app via het icoon en vul het e-mailadres in waarmee je je hebt aangemeld. Je krijgt een mail met een <b>code van 6 cijfers</b>: typ die in de app. Een wachtwoord heb je niet nodig. Kies daarna meteen een coole 3D-avatar in je profiel.")
  + p("Op een iPhone: log in <b>in de app op je beginscherm</b>, niet in Safari. Anders moet je straks opnieuw inloggen.", 14, MUTED)
  + h2("Stap 3 · Geef elke dag je stappen door")
  + p("Dat gaat met een screenshot van je stappenteller. <b>Op Android deel je de screenshot</b> vanuit je foto’s rechtstreeks naar de app. <b>Op een iPhone upload je hem in de app</b>: Apple staat delen naar een app als deze nog niet toe.", 15)
  + box("Android: delen vanuit je foto’s", [
      "Maak ’s avonds een screenshot van je stappenteller, met het dagtotaal en de datum.",
      "Open de screenshot en tik op <b>Delen</b>.",
      "Kies <b>Arrowline Stappen</b>. De app opent met je screenshot er al in.",
      "Controleer het aantal en tik op <b>Doorgeven</b>."])
  + img("android-delen", "Android: tik bij je screenshot op Delen en kies Arrowline Stappen")
  + box("iPhone: screenshot uploaden", [
      "Maak ’s avonds een screenshot van je stappenteller, met het dagtotaal en de datum.",
      "Open de app en ga naar <b>Stappen</b>.",
      "Kies je screenshot. De app leest het aantal stappen en de datum zelf uit.",
      "Controleer het en tik op <b>Doorgeven</b>."])
  + img("iphone-uploaden", "iPhone: open de app en kies je screenshot bij Stappen doorgeven")
  + p("Vergeten? Je kunt tot <b>3 dagen terug</b> nog stappen doorgeven. Een beheerder controleert elke screenshot; daarna tellen je punten mee.", 14, MUTED)
  + h2("De punten")
  + p("Loop elke dag minimaal 10.000 stappen. Daaronder is het 0 punten voor die dag.", 15)
  + points()
  + p("De teamscore is de optelsom van de punten van alle teamleden. Haalt iedereen in je team op een dag 10.000 stappen of meer, dan krijgt het team <b>5 bonuspunten</b>. Op de kaart zie je je team een echte wandelronde lopen, vanaf Beverwijk.", 15)
  + button(APP, "Naar de app")
)
html = layout("Zo doe je mee met de Arrowline Stappenchallenge", "Installeer de app, log in met je code en geef elke dag je stappen door.",
              "Stappenchallenge · start 1 januari", "Klaar voor de start?", b,
              footnote="Vragen of lukt er iets niet? Mail Glenn Kuipers via <a href=\"mailto:g.kuipers@arrowline.nl\">g.kuipers@arrowline.nl</a>, dan helpen we je.")
html = re.sub(r'<p style="margin:16px 0 0 0;[^"]*">Je ontvangt deze e-mail omdat.*?</p>', "", html, flags=re.S)   # geen voetregel in de intromail
out = os.path.dirname(os.path.abspath(__file__))
open(os.path.join(out, "intro.html"), "w", encoding="utf-8").write(html)
txt = re.sub(r'<td width="28"[^>]*>(\d+)</td>.*?<td valign="top" style="padding:3px[^"]*">', lambda m: m.group(1) + ". ", b, flags=re.S)
txt = re.sub(r'</td><td align="right"[^>]*>', ": ", txt); txt = re.sub(r'(<p style="margin:28px)', r"\n\1", txt)
txt = re.sub(r"<br\s*/?>", "\n", txt); txt = re.sub(r"</(p|tr|table)>", "\n", txt); txt = re.sub(r"<[^>]+>", "", txt)
txt = re.sub(r"&rarr;|&nbsp;", " ", txt); txt = re.sub(r"[ \t]+\n", "\n", txt); txt = re.sub(r"\n(\d\. )", r"\n\1", txt); txt = re.sub(r"\n\s*\n+", "\n\n", txt).strip()
txt = re.sub(r"(Open de app|Naar de app)\s*\n\s*\1\s*", r"\1: " + APP + "\n", txt)
txt = re.sub(r"\n(Stap \d ·|De punten)", r"\n\n\1", txt); txt = re.sub(r"\n{3,}", "\n\n", txt)
open(os.path.join(out, "intro.txt"), "w", encoding="utf-8").write("Klaar voor de start?\n\n" + txt + "\n")
# Versie voor Resend Broadcasts: persoonlijke aanhef
rs = html.replace("Fijn dat je meedoet!", "Hoi {{{FIRST_NAME|stapper}}}, fijn dat je meedoet!", 1)
open(os.path.join(out, "intro-resend.html"), "w", encoding="utf-8").write(rs)
print("ok", len(html))
