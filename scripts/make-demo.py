# Maakt public/demo.html (ontwikkelpagina: de app met voorbeeldgegevens, zonder inloggen) uit public/app.html.
# Draai na elke wijziging aan app.html:  python3 scripts/make-demo.py
s = open('public/app.html', encoding='utf-8').read()
d = s.replace('<script src="config.js"></script>', '<meta name="robots" content="noindex,nofollow">\n<script src="config.js"></script>\n<script>window.ARROWLINE_MAPBOX = (window.ARROWLINE_CONFIG || {}).mapboxToken || ""; delete window.ARROWLINE_CONFIG;   /* ontwikkelpagina: demo zonder inloggen */</script>', 1)
d = d.replace('<body>', '<body>\n<div role="note" style="position:relative;z-index:60;background:#28302D;color:#FFF4ED;text-align:center;font-size:.8125rem;padding:8px 16px;padding-top:calc(8px + env(safe-area-inset-top))"><b style="color:#F23F3F">Ontwikkelversie</b> · zonder inloggen, met voorbeeldgegevens · alleen in de testomgeving</div>', 1)
assert 'Ontwikkelversie' in d and 'delete window.ARROWLINE_CONFIG' in d
open('public/demo.html', 'w', encoding='utf-8').write(d)
print('public/demo.html bijgewerkt')
