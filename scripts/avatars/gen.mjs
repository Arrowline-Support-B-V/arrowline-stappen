import { createAvatar } from "@dicebear/core";
import * as c from "@dicebear/collection";
import fs from "fs";
const out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const BG = ["f23f3f", "ffd9c7", "28302d", "5fb0d8", "8bd17c", "b48cf2", "ffe08a", "bf2e3f", "fff4ed", "2e6f95", "f2a33a", "e4dedc"];
const GROUPS = [
  ["Avataaars", "avataaars", 30], ["Avonturiers", "adventurer", 24], ["Big Smile", "bigSmile", 24], ["Toon", "toonHead", 24],
  ["Persona's", "personas", 16], ["Emoji", "funEmoji", 16], ["Robots", "bottts", 16],
];
const OPTS = {
  avataaars: { mouth: ["default", "smile", "twinkle", "tongue"], eyes: ["default", "happy", "wink", "hearts", "squint", "side", "surprised"], eyebrows: ["default", "defaultNatural", "raisedExcited", "raisedExcitedNatural", "upDown"], accessoriesProbability: 35, facialHairProbability: 25 },
  funEmoji: { mouth: ["lilSmile", "cute", "wideSmile", "smileTeeth", "smileLol", "tongueOut", "kissHeart", "shy"], eyes: ["cute", "wink", "wink2", "glasses", "love", "stars", "shades", "closed", "plain"] },
  bigSmile: { mouth: ["openedSmile", "gapSmile", "teethSmile", "awkwardSmile", "braces", "kawaii"], eyes: ["cheery", "normal", "starstruck", "winking"], accessories: ["catEars", "glasses", "sailormoonCrown", "clownNose", "sunglasses", "mustache"], accessoriesProbability: 40 },
};
const list = [], credits = {}; let n = 0;
for (const [label, style, count] of GROUPS) {
  const meta = c[style].meta || {}; credits[style] = { title: meta.title, creator: meta.creator, license: meta.license && meta.license.name, source: meta.source };
  for (let i = 0; i < count; i++) {
    const seed = `arrowline-${style}-${i}`, bg = BG[(i * 5 + label.length) % BG.length];
    const svg = createAvatar(c[style], { seed, backgroundColor: [bg], radius: 50, size: 128, ...(OPTS[style] || {}) }).toString();
    const file = String(n).padStart(3, "0") + ".svg"; fs.writeFileSync(`${out}/${file}`, svg); list.push(label); n++;
  }
}
fs.writeFileSync(`${out}/index.json`, JSON.stringify({ groups: GROUPS.map(g => g[0]), list, credits }, null, 0));
console.log(n, "avatars");
