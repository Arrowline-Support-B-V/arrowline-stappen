const { pickRing } = require("./ring.js"); const fs = require("fs");
const [part, of] = process.argv.slice(2).map(Number);
const legs = JSON.parse(fs.readFileSync("legs.json")); const s = fs.readFileSync("/home/claude/arrowline-stappen/public/app.html", "utf8");
const pts = {}; for (const m of s.matchAll(/\b(P|add)\("([a-z]+)", "([^"]+)", ([\d.]+), ([\d.]+)/g)) pts[m[2]] = [+m[4], +m[5]];
const xy = {}; for (const k in pts) xy[k] = [pts[k][0] * Math.cos(52.4 * Math.PI / 180), pts[k][1]];
const gcd=(a,b)=>{const R=Math.PI/180,x=Math.sin((b[1]-a[1])*R/2)**2+Math.cos(a[1]*R)*Math.cos(b[1]*R)*Math.sin((b[0]-a[0])*R/2)**2;return 6371.0088*2*Math.asin(Math.sqrt(x));};
const dec=p=>{const o=[];let i=0,la=0,ln=0;while(i<p.length){for(let k=0;k<2;k++){let sh=0,r=0,b;do{b=p.charCodeAt(i++)-63;r|=(b&31)<<sh;sh+=5;}while(b>=32);const d=r&1?~(r>>1):r>>1;if(k)ln+=d;else la+=d;}o.push([ln/1e5,la/1e5]);}return o;};
const E = {}, cells = {}; for (const l of legs) { if (+l.km / gcd(pts[l.a], pts[l.b]) > 1.6) continue; (E[l.a] ||= {})[l.b] = +l.km; (E[l.b] ||= {})[l.a] = +l.km;
  const A = pts[l.a], B = pts[l.b], set = new Set(); for (const c of dec(l.p)) { if (gcd(c, A) < 2 || gcd(c, B) < 2) continue; set.add(Math.round(c[0] / 0.012) + ":" + Math.round(c[1] / 0.008)); } cells[[l.a, l.b].sort().join("|")] = [...set]; }
const out = {}; let k = 0;
for (let d = 5; d <= 40; d++) for (let N = 4; N <= 16; N++) { if (k++ % of !== part) continue; const r = pickRing(E, xy, "beverwijk", d * 11.25, N, cells); out[d + "_" + N] = r ? r.loop.slice(1) : null; }
fs.writeFileSync(`table_${part}.json`, JSON.stringify(out)); console.log("klaar", part);
