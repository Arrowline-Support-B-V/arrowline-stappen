# Uitlezen van screenshots testen

Speelt het uitlezen van de app na met dezelfde code (uit `public/app.html`), dezelfde Tesseract-versie (5.1.1) en dezelfde taaldata.

    cd scripts/ocr && npm i tesseract.js@5.1.1 @napi-rs/canvas
    node synth.mjs                      # nagemaakte schermen (Apple, Samsung met doel, Garmin, Fitbit) in img/
    TODAY=2027-01-01 node run.mjs img/*.png img/*.jpg

Echte screenshots van deelnemers horen NIET in git (persoonsgegevens). Zet ze lokaal in `img/`.
Verwacht (januari 2027): Google Fit 10.822 en 10.753, Samsung 1.847, Apple 10.532, Samsung-met-doel 8.345, Garmin 12.480, Fitbit 11.204.
