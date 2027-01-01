// Speelt het uitlezen van de app na: zelfde code (uit app.html), zelfde Tesseract-versie en taaldata.
import fs from "fs"; import path from "path"; import { createCanvas, loadImage } from "@napi-rs/canvas"; import Tesseract from "tesseract.js";
const APP = process.env.APP || "/home/claude/arrowline-stappen/public/app.html";
const src = fs.readFileSync(APP, "utf8");
const grab = (re) => { const m = src.match(re); if (!m) throw new Error("niet gevonden: " + re); return m[0]; };
const code = [
  grab(/async function prepImage\([\s\S]*?\n}\n/), grab(/const confW = [^\n]*\n/), grab(/function pickSteps\(results\) \{[\s\S]*?\n}\n/),
  grab(/const MON = [^\n]*\n/), grab(/function readDate\(results\) \{[\s\S]*?\n}\n/),
].join("\n");
const TODAY = process.env.TODAY || "2027-01-01";
const document = { createElement: () => createCanvas(1, 1) };
const todayISO = () => TODAY;
const code2 = process.env.DBG ? code.replace("const words = (data.words", "const __x=1; const words = (data.words").replace("cands.push({ n, score, s: String(n) });", "cands.push({ n, score, s: String(n) }); if (process.env.DBG2) console.log('    ', n, JSON.stringify({h, H, stepWord, nearDate, axis, round, session, other, cf:+cf.toFixed(2), lt}));").replace("for (let i = 0; i < words.length; i++) {", "if (process.env.DBG2) console.log('   dateLines', dateLines.map(l=>l.text.trim()+'@'+l.bbox.y0+'-'+l.bbox.y1)); for (let i = 0; i < words.length; i++) {").replace("const tally = new Map();", "console.log('   cands', cands.map(c=>c.n+':'+c.score.toFixed(4)).join(' ')); const tally = new Map();") : code;
const fns = new Function("document", "todayISO", code2 + "\nreturn { prepImage, pickSteps, readDate };")(document, todayISO);
const w = await Tesseract.createWorker("eng", 1, { langPath: "/home/claude/arrowline-stappen/public/vendor/tesseract", cacheMethod: "none", logger: () => {} });
await w.setParameters({ tessedit_pageseg_mode: "11" });
const files = process.argv.slice(2);
for (const f of files) {
  const img = await loadImage(f); const results = [];
  for (const [side, bin] of [[1600, true], [720, false]]) { const cv = await fns.prepImage(img, side, bin); const { data } = await w.recognize(cv.toBuffer("image/png")); results.push({ data, H: cv.height, W: cv.width }); }
  const n = fns.pickSteps(results), d = fns.readDate(results);
  console.log(path.basename(f).padEnd(28), "stappen:", String(n).padEnd(7), "datum:", d ? `${d.iso} (${d.how} “${d.text}”)` : "-");
  if (process.env.DEBUG) for (const r of results) console.log("   ", (r.data.words || []).filter(x => /\d/.test(x.text)).map(x => `${x.text}[h${x.bbox.y1 - x.bbox.y0},c${Math.round(x.confidence)}]`).join(" "));
}
await w.terminate();
