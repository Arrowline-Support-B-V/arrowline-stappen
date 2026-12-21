// Wandelronde vanaf H: plaatsen op volgorde rond een middelpunt (een ring), lengte zo dicht mogelijk bij T km, ongeveer N plaatsen.
// Probeert veel middelpunten en beide richtingen; kiest de mooiste ring. Deterministisch, geen toeval.
function pickRing(E, xy, H, T, N, cells) {
  const ids = Object.keys(E), P = id => xy[id], len = c => c.reduce((s, u, i) => s + E[u][c[(i + 1) % c.length]], 0);
  const cross = (a, b, c, d) => { const o = (p, q, r) => (r[0] - p[0]) * (q[1] - p[1]) - (r[1] - p[1]) * (q[0] - p[0]); return o(c, d, a) * o(c, d, b) < 0 && o(a, b, c) * o(a, b, d) < 0; };
  function cost(c) {
    const L = len(c), m = c.length; let pen = 60 * Math.abs(L - T) / T + 0.5 * Math.abs(m - 1 - N), A = 0, per = 0;
    for (let i = 0; i < m; i++) { const a = P(c[i]), b = P(c[(i + 1) % m]); A += a[0] * b[1] - b[0] * a[1]; per += Math.hypot(b[0] - a[0], b[1] - a[1]);
      for (let j = i + 2; j < m; j++) { if (i === 0 && j === m - 1) continue; if (cross(a, b, P(c[j]), P(c[(j + 1) % m]))) pen += 10; } }
    pen += 6 * (1 - 4 * Math.PI * Math.abs(A / 2) / (per * per || 1));
    if (cells) { const seen = new Map(); let tot = 0, dup = 0;
      for (let i = 0; i < m; i++) { const u = c[i], v = c[(i + 1) % m], k = u < v ? u + "|" + v : v + "|" + u;
        for (const x of cells[k] || []) { tot++; const o = seen.get(x); if (o !== undefined && o !== i) dup++; else seen.set(x, i); } }
      pen += 40 * dup / (tot || 1); }
    return pen;
  }
  let xs = ids.map(i => P(i)[0]), ys = ids.map(i => P(i)[1]); const x0 = Math.min(...xs), x1 = Math.max(...xs), y0 = Math.min(...ys), y1 = Math.max(...ys);
  const B = 1, maxL = Math.ceil(T * 1.03 / B), cmax = 24, seenLoops = new Set(); let best = null;
  for (let gx = 0; gx <= 10; gx++) for (let gy = 0; gy <= 10; gy++) for (const dir of [1, -1]) {
    const cx = x0 + (x1 - x0) * gx / 10, cy = y0 + (y1 - y0) * gy / 10, ang = id => Math.atan2(P(id)[1] - cy, P(id)[0] - cx);
    const a0 = ang(H), rel = id => { let d = (ang(id) - a0) * dir; while (d <= 0) d += 2 * Math.PI; while (d > 2 * Math.PI) d -= 2 * Math.PI; return d; };
    const order = ids.filter(i => i !== H).sort((p, q) => rel(p) - rel(q)), nodes = [H, ...order], idx = Object.fromEntries(nodes.map((n, i) => [n, i]));
    // dp[i] = Map(key len*64+cnt → vorige sleutel), alleen vooruit in de volgorde
    const dp = nodes.map(() => new Map()); dp[0].set(0 * 64 + 0, null);
    for (let i = 0; i < nodes.length; i++) for (const [k] of dp[i]) { const l = k >> 6, cnt = k & 63; if (cnt >= cmax) continue;
      for (const v in E[nodes[i]]) { const j = idx[v]; if (!(j > i)) continue; const nl = l + Math.round(E[nodes[i]][v] / B); if (nl > maxL) continue;
        const nk = nl * 64 + cnt + 1; if (!dp[j].has(nk)) dp[j].set(nk, i * 1e6 + k); } }
    for (let i = 1; i < nodes.length; i++) { const back = E[nodes[i]][H]; if (!back) continue;
      for (const [k] of dp[i]) { const tot = (k >> 6) * B + back; if (Math.abs(tot - T) / T > 0.03) continue;
        const loop = []; let ii = i, kk = k; while (ii > 0) { loop.push(nodes[ii]); const pr = dp[ii].get(kk); ii = Math.floor(pr / 1e6); kk = pr % 1e6; }
        const c = [H, ...loop.reverse()], key = c.join(","); if (seenLoops.has(key)) continue; seenLoops.add(key);
        const sc = cost(c); if (!best || sc < best.cost) best = { loop: c, km: len(c), cost: sc }; } }
  }
  return best;
}
if (typeof module !== "undefined") module.exports = { pickRing };
