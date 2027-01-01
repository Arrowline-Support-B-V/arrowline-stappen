// Nagemaakte schermen van veelgebruikte apps, om de keuzeregels te toetsen (geen vervanging voor echte screenshots).
import fs from "fs"; import { createCanvas } from "@napi-rs/canvas";
const W = 1080, H = 2340;
function shot(name, dark, items) {
  const cv = createCanvas(W, H), c = cv.getContext("2d"); c.fillStyle = dark ? "#111" : "#f2f2f7"; c.fillRect(0, 0, W, H);
  for (const [t, x, y, size, color, weight] of items) { c.fillStyle = color || (dark ? "#fff" : "#111"); c.font = `${weight || "normal"} ${size}px DejaVu Sans`; c.fillText(t, x, y); }
  c.strokeStyle = dark ? "#333" : "#ccc"; for (let i = 0; i < 24; i++) { const h = (i * 37 % 11) * 25; c.fillStyle = "#3a7"; c.fillRect(80 + i * 38, 1500 - h, 22, h); }
  fs.writeFileSync(`img/${name}.png`, cv.toBuffer("image/png"));
}
shot("apple-10532", false, [["21:40", 60, 70, 40], ["Stappen", 60, 260, 64, null, "bold"], ["D   W   M   6M   J", 120, 380, 40, "#666"], ["TOTAAL", 60, 520, 34, "#888"], ["10.532", 60, 640, 110, null, "bold"], ["stappen", 420, 640, 44, "#888"], ["1 jan. 2027", 60, 720, 40, "#888"], ["1.500", 940, 1050, 30, "#888"], ["750", 960, 1300, 30, "#888"]]);
shot("samsung-goal-8345", false, [["21:40", 60, 70, 40], ["Stappen", 60, 260, 64, null, "bold"], ["vr 1 jan", 400, 420, 48, "#555"], ["8.345", 330, 760, 120, null, "bold"], ["/10.000 stappen", 280, 860, 48, "#777"], ["6,12 km", 180, 1050, 52], ["312 kcal", 600, 1050, 52]]);
shot("garmin-12480", true, [["9:41", 60, 70, 40], ["Steps", 60, 260, 64, null, "bold"], ["Fri, Jan 1", 60, 380, 44, "#aaa"], ["12,480", 300, 720, 130, null, "bold"], ["Goal 7,500", 360, 820, 46, "#aaa"], ["9.4 km", 200, 1000, 50], ["1h 52m active", 560, 1000, 50]]);
shot("fitbit-11204", false, [["21:40", 60, 70, 40], ["Today", 60, 260, 64, null, "bold"], ["11,204 steps", 200, 600, 100, null, "bold"], ["Friday, Jan 1", 300, 700, 44, "#666"], ["9.1 km", 180, 900, 50], ["2,310 cals", 580, 900, 50], ["Walk  0:45:10  4,812 steps", 80, 1800, 44]]);
