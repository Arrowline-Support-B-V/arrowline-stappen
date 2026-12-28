import os, sys
BASE = sys.argv[1] if len(sys.argv) > 1 else "https://stappenmet.arrowline.nl/email"
# Knoppen gaan naar de app met een token_hash; pas na een klik op "Inloggen" in de app wordt hij gebruikt.
# Zo kunnen virusscanners (zoals Microsoft Safe Links) die links vooraf openen de code niet "opgebruiken".
APP = "https://stappenmet.arrowline.nl/app.html"
link = lambda t: APP + "?token_hash={{ .TokenHash }}&type=" + t
RED, LINE, INK, MUTED, PAPER, TINT, RULE = "#F23F3F", "#BF2E3F", "#28302D", "#5D6461", "#FFF4ED", "#FCE9E3", "#F1ECEA"
FONT = "Volksans, 'Helvetica Neue', Helvetica, Arial, sans-serif"

def button(url, label):
    return f'''<table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 8px 0;"><tr><td align="center" bgcolor="{LINE}" style="border-radius:999px;">
<!--[if mso]><v:roundrect xmlns:v="urn:schemas-microsoft-com:vml" xmlns:w="urn:schemas-microsoft-com:office:word" href="{url}" style="height:52px;v-text-anchor:middle;width:240px;" arcsize="50%" stroke="f" fillcolor="{LINE}"><w:anchorlock/><center style="color:#ffffff;font-family:Arial,sans-serif;font-size:16px;font-weight:bold;">{label}</center></v:roundrect><![endif]-->
<!--[if !mso]><!--><a href="{url}" style="display:inline-block;padding:16px 34px;font-family:{FONT};font-size:16px;font-weight:600;line-height:20px;color:#ffffff;text-decoration:none;border-radius:999px;background:{LINE};">{label}&nbsp;&nbsp;&rarr;</a><!--<![endif]-->
</td></tr></table>'''

def code(label="Jouw code"):
    return f'''<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 26px 0;"><tr><td bgcolor="{PAPER}" style="background:{PAPER};border-radius:18px;padding:22px 20px 24px 20px;text-align:center;border:1px solid {TINT};">
<p style="margin:0 0 10px 0;font-family:{FONT};font-size:12px;font-weight:600;letter-spacing:2px;text-transform:uppercase;color:{LINE};">{label}</p>
<p style="margin:0;font-family:{FONT};font-size:40px;line-height:44px;font-weight:600;letter-spacing:12px;color:{INK};padding-left:12px;">{{{{ .Token }}}}</p>
<p style="margin:10px 0 0 0;font-family:{FONT};font-size:13px;color:{MUTED};">Typ deze code in de app. Hij werkt één keer en is kort geldig.</p>
</td></tr></table>'''

def p(t, size=16, color=INK, mb=18, extra=""):
    return f'<p style="margin:0 0 {mb}px 0;font-family:{FONT};font-size:{size}px;line-height:1.55;color:{color};{extra}">{t}</p>'

def steps():
    rows = [("1", "Loop elke dag minimaal 10.000 stappen.", "Onder de 10.000 is het 0 punten voor die dag."),
            ("2", "Geef ’s avonds je stappen door.", "Met een screenshot van je stappenteller in de app."),
            ("3", "Samen kom je verder.", "Haalt iedereen in je team 10.000+, dan krijgt het team bonuspunten.")]
    tr = "".join(f'''<tr><td width="40" valign="top" style="padding:0 14px 16px 0;"><table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr><td width="32" height="32" align="center" valign="middle" bgcolor="{TINT}" style="border-radius:10px;font-family:{FONT};font-size:14px;font-weight:600;color:{LINE};">{n}</td></tr></table></td>
<td valign="top" style="padding:0 0 16px 0;font-family:{FONT};font-size:15px;line-height:1.45;color:{INK};"><b style="font-weight:600;">{a}</b><br><span style="color:{MUTED};">{b}</span></td></tr>''' for n, a, b in rows)
    return f'''<tr><td bgcolor="#ffffff" style="background:#ffffff;padding:6px 40px 18px 40px;" class="px"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr><td style="border-top:1px solid {RULE};padding-top:26px;">
<p style="margin:0 0 16px 0;font-family:{FONT};font-size:12px;font-weight:600;letter-spacing:2px;text-transform:uppercase;color:{MUTED};">Zo werkt het</p>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">{tr}</table></td></tr></table></td></tr>'''

def layout(title, preheader, kicker, heading, body, after="", footnote=""):
    return f'''<!doctype html>
<html lang="nl" xmlns="http://www.w3.org/1999/xhtml" xmlns:v="urn:schemas-microsoft-com:vml" xmlns:o="urn:schemas-microsoft-com:office:office">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta http-equiv="X-UA-Compatible" content="IE=edge">
<meta name="color-scheme" content="light"><meta name="supported-color-schemes" content="light">
<title>{title}</title>
<!--[if mso]><noscript><xml><o:OfficeDocumentSettings><o:PixelsPerInch>96</o:PixelsPerInch></o:OfficeDocumentSettings></xml></noscript><![endif]-->
<style>
@font-face{{font-family:Volksans;font-weight:400;src:url({BASE}/volksans-400.woff2) format("woff2")}}
@font-face{{font-family:Volksans;font-weight:600;src:url({BASE}/volksans-600.woff2) format("woff2")}}
body{{margin:0;padding:0;background:{PAPER};-webkit-text-size-adjust:100%;}}
a{{color:{LINE};}}
@media (max-width:620px){{ .px{{padding-left:24px!important;padding-right:24px!important;}} .h1{{font-size:30px!important;line-height:34px!important;}} .ribs{{display:none!important;}} }}
</style>
</head>
<body style="margin:0;padding:0;background:{PAPER};">
<div style="display:none;max-height:0;max-width:0;overflow:hidden;opacity:0;mso-hide:all;">{preheader}&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;&zwnj;&nbsp;</div>
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" bgcolor="{PAPER}" style="background:{PAPER};"><tr><td align="center" style="padding:32px 12px 40px 12px;">
<table role="presentation" width="600" cellpadding="0" cellspacing="0" border="0" style="width:100%;max-width:600px;">
  <!-- kopbalk -->
  <tr><td bgcolor="{RED}" style="background:{RED};border-radius:24px 24px 0 0;padding:0;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr>
      <td valign="middle" style="padding:30px 0 30px 40px;" class="px"><img src="{BASE}/logo-white.png" width="150" height="40" alt="Arrowline" style="display:block;width:150px;height:40px;border:0;outline:none;font-family:{FONT};font-size:24px;font-weight:600;color:#ffffff;"></td>
      <td valign="bottom" align="right" class="ribs" style="padding:0 28px 0 0;"><img src="{BASE}/ribs.png" width="160" height="83" alt="" style="display:block;width:160px;height:auto;border:0;"></td>
    </tr></table>
  </td></tr>
  <!-- inhoud -->
  <tr><td bgcolor="#ffffff" style="background:#ffffff;padding:40px 40px 8px 40px;" class="px">
    <p style="margin:0 0 12px 0;font-family:{FONT};font-size:12px;font-weight:600;letter-spacing:2px;text-transform:uppercase;color:{LINE};">{kicker}</p>
    <h1 class="h1" style="margin:0 0 16px 0;font-family:{FONT};font-size:36px;line-height:40px;font-weight:600;letter-spacing:-1px;color:{INK};">{heading}</h1>
    {body}
  </td></tr>
  {after}
  <tr><td bgcolor="#ffffff" style="background:#ffffff;padding:4px 40px 34px 40px;border-radius:0 0 24px 24px;" class="px">
    {p(footnote, 13, MUTED, 0) if footnote else ""}
  </td></tr>
  <!-- voet -->
  <tr><td style="padding:26px 40px 0 40px;" class="px">
    <table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>
      <td valign="top" style="padding:0 12px 0 0;"><img src="{BASE}/icon.png" width="28" height="28" alt="" style="display:block;border:0;border-radius:8px;"></td>
      <td valign="top" style="font-family:{FONT};font-size:13px;line-height:1.5;color:{MUTED};"><b style="color:{INK};font-weight:600;">Arrowline Stappenchallenge</b> · januari 2027<br>Start 2027 goed, loop samen, loop voor een goed doel.</td>
    </tr></table>
    <p style="margin:16px 0 0 0;font-family:{FONT};font-size:12px;line-height:1.5;color:#8A8F8C;">Je ontvangt deze e-mail omdat je je hebt aangemeld voor de Arrowline Stappenchallenge, met {{{{ .Email }}}}.</p>
  </td></tr>
</table>
</td></tr></table>
</body>
</html>
'''

T = {}
T["confirm_signup"] = ("Je inlogcode voor de Arrowline Stappenchallenge", layout(
  "Welkom bij de Arrowline Stappenchallenge", "Je eerste inlogcode staat klaar. Welkom bij de Stappenchallenge!",
  "Welkom bij de Stappenchallenge", "Fijn dat je meedoet!",
  p("Je logt voor het eerst in. Typ de code hieronder in de app, dan staat je account meteen klaar en zie je in welk team je loopt.") + code() +
  p("Werkt het overtypen niet? Log dan in met de knop.", 14, MUTED, 14) + button(link("email"), "Inloggen"),
  after=steps(),
  footnote="Heb je je niet aangemeld? Dan kun je deze e-mail negeren; er gebeurt niets."))
T["magic_link"] = ("Je inlogcode voor de Arrowline Stappenchallenge", layout(
  "Je inlogcode", "Je inlogcode voor de Arrowline Stappenchallenge staat klaar.",
  "Arrowline Stappenchallenge", "Je inlogcode",
  p("Typ deze code in de app om in te loggen. Een wachtwoord heb je niet nodig.") + code() +
  p("Of log in met de knop, in dezelfde browser als de app.", 14, MUTED, 14) + button(link("email"), "Inloggen"),
  footnote="Heb je niet geprobeerd in te loggen? Dan kun je deze e-mail negeren; zonder de code kan niemand inloggen."))
T["invite_user"] = ("Je bent uitgenodigd voor de Arrowline Stappenchallenge", layout(
  "Je bent uitgenodigd", "Doe mee met de Arrowline Stappenchallenge: 31 dagen, één ronde door Nederland.",
  "Uitnodiging · januari 2027", "Je bent uitgenodigd.",
  p("Van 1 tot en met 31 januari lopen we in teams een ronde door Nederland, en elk team loopt voor een eigen goed doel. Doe je mee?") +
  button(link("invite"), "Doe mee") +
  p("<b style=\"font-weight:600;color:" + INK + ";\">Tip:</b> zet de app eerst op het beginscherm van je telefoon (iPhone: Safari → Deel → Zet op beginscherm; Android: Chrome → App installeren) en log daarna in met je e-mailadres. Je krijgt dan een code per mail.", 14, MUTED, 8, "margin-top:20px;") +
  p(f"De app: <a href=\"{{{{ .SiteURL }}}}\" style=\"color:{LINE};\">{{{{ .SiteURL }}}}</a>", 14, MUTED, 18),
  after=steps(),
  footnote="De knop werkt één keer en is beperkt geldig. Verlopen? Open de app en log in met je e-mailadres."))
T["change_email"] = ("Bevestig je nieuwe e-mailadres", layout(
  "Bevestig je nieuwe e-mailadres", "Bevestig je nieuwe e-mailadres voor de Arrowline Stappenchallenge.",
  "Arrowline Stappenchallenge", "Bevestig je nieuwe e-mailadres",
  p("Je wilt je e-mailadres wijzigen van <b style=\"font-weight:600;\">{{ .Email }}</b> naar <b style=\"font-weight:600;\">{{ .NewEmail }}</b>. Bevestig dat met de knop of met de code.") +
  button(link("email_change"), "Bevestigen") + '<div style="height:18px;line-height:18px;">&nbsp;</div>' + code("Of gebruik deze code"),
  footnote="Wil je je e-mailadres niet wijzigen? Negeer dan deze e-mail; er verandert niets."))
T["reset_password"] = ("Inloggen bij de Arrowline Stappenchallenge", layout(
  "Inloggen", "Je inlogcode voor de Arrowline Stappenchallenge staat klaar.",
  "Arrowline Stappenchallenge", "Je hebt geen wachtwoord nodig",
  p("Bij de Stappenchallenge log je in met een code per e-mail, zonder wachtwoord. Typ deze code in de app.") + code() +
  p("Of log in met de knop, in dezelfde browser als de app.", 14, MUTED, 14) + button(link("recovery"), "Inloggen") +
  p("Volgende keer? Vul in de app gewoon je e-mailadres in, dan krijg je een code.", 14, MUTED, 18, "margin-top:18px;"),
  footnote="Heb je dit niet aangevraagd? Dan kun je deze e-mail negeren."))
T["reauthentication"] = ("Bevestig dat jij het bent", layout(
  "Bevestig dat jij het bent", "Je bevestigingscode voor de Arrowline Stappenchallenge.",
  "Arrowline Stappenchallenge", "Bevestig dat jij het bent",
  p("Voor deze actie vragen we je om te bevestigen dat jij het bent. Typ deze code in de app.") + code("Bevestigingscode"),
  footnote="Heb je dit niet aangevraagd? Negeer deze e-mail en log uit op apparaten die je niet herkent."))

out = sys.argv[2] if len(sys.argv) > 2 else "templates"
os.makedirs(out, exist_ok=True)
for k, (subj, html) in T.items(): open(f"{out}/{k}.html", "w", encoding="utf-8").write(html)
open(f"{out}/ONDERWERPEN.md", "w", encoding="utf-8").write("| Supabase-sjabloon | Bestand | Onderwerp |\n|---|---|---|\n" + "\n".join(f"| {n} | `{k}.html` | {s} |" for k, (s, _), n in zip(T.keys(), T.values(), ["Confirm sign up", "Magic link or OTP", "Invite user", "Change email address", "Reset password", "Reauthentication"])) + "\n")
print("gemaakt:", ", ".join(T))
