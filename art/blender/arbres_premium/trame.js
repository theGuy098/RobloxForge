// Coeur du rendu rapide (Node) : remplissage des triangles, carte d'ombre, éclairage. Appelé par apercu.py.
// node trame.js <scene.bin> <scene.json> <sortie.raw>
const fs = require('fs');
const [, , fb, fj, fo] = process.argv;
const J = JSON.parse(fs.readFileSync(fj, 'utf8'));
const buf = fs.readFileSync(fb);
const F = new Float32Array(buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.length));
const nv = J.nv, nt = J.nt; // F : 12 valeurs par sommet (P3 N3 C3 UV2, porte une ombre) puis 3 indices par triangle
const V = F.subarray(0, nv * 12), T = F.subarray(nv * 12, nv * 12 + nt * 3);
let tex = null, tw = 0, th = 0;
if (J.tex) { tw = J.tw; th = J.th; tex = fs.readFileSync(J.tex); } // 2 octets par texel : gris, alpha
const { W, H, k, dist, oeil, horizon, xcam, soleil, ambiant, L } = J;
const hz = H * horizon;

function tampon(X, Y, Z, w, h, avecB) { // sans B : carte d'ombre
	const prof = new Float32Array(w * h).fill(1e9), qui = new Int32Array(w * h).fill(-1);
	const BU = avecB ? new Float32Array(w * h) : null, BV = avecB ? new Float32Array(w * h) : null;
	for (let i = 0; i < nt; i++) {
		const a = T[i * 3], b = T[i * 3 + 1], c = T[i * 3 + 2];
		if (!avecB && V[a * 12 + 11] < 0.5) continue;
		const ax = X[a], ay = Y[a], bx = X[b], by = Y[b], cx = X[c], cy = Y[c];
		const det = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
		if (Math.abs(det) < 1e-9) continue;
		const x0 = Math.max(0, Math.floor(Math.min(ax, bx, cx))), x1 = Math.min(w - 1, Math.ceil(Math.max(ax, bx, cx)));
		const y0 = Math.max(0, Math.floor(Math.min(ay, by, cy))), y1 = Math.min(h - 1, Math.ceil(Math.max(ay, by, cy)));
		const carte = tex && V[a * 12 + 9] >= 0;
		for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
			const px = x + 0.5 - cx, py = y + 0.5 - cy;
			const u = ((by - cy) * px + (cx - bx) * py) / det, v = ((cy - ay) * px + (ax - cx) * py) / det, q = 1 - u - v;
			if (u < 0 || v < 0 || q < 0) continue;
			const z = u * Z[a] + v * Z[b] + q * Z[c], o = y * w + x;
			if (z >= prof[o]) continue;
			if (carte) {
				const tu = u * V[a * 12 + 9] + v * V[b * 12 + 9] + q * V[c * 12 + 9], tv = u * V[a * 12 + 10] + v * V[b * 12 + 10] + q * V[c * 12 + 10];
				const m = Math.min(th - 1, Math.max(0, Math.floor(tv * th))) * tw + Math.min(tw - 1, Math.max(0, Math.floor(tu * tw)));
				if (tex[m * 2 + 1] < 128) continue;
			}
			prof[o] = z; qui[o] = i;
			if (avecB) { BU[o] = u; BV[o] = v; }
		}
	}
	return { prof, qui, BU, BV };
}

const X = new Float32Array(nv), Y = new Float32Array(nv), Z = new Float32Array(nv);
for (let i = 0; i < nv; i++) {
	const p = V[i * 12 + 1] + dist;
	X[i] = W / 2 + (V[i * 12] - xcam) * k * dist / p; Y[i] = hz - (V[i * 12 + 2] - oeil) * k * dist / p; Z[i] = p;
}
const vue = tampon(X, Y, Z, W, H, true);
// carte d'ombre
const nu = Math.hypot(L[1], L[0]), ux = [-L[1] / nu, L[0] / nu, 0];
const uy = [L[1] * ux[2] - L[2] * ux[1], L[2] * ux[0] - L[0] * ux[2], L[0] * ux[1] - L[1] * ux[0]];
const SX = new Float32Array(nv), SY = new Float32Array(nv), SZ = new Float32Array(nv);
let mx = 1e9, my = 1e9, Mx = -1e9, My = -1e9;
const d3 = (a, x, y, z) => a[0] * x + a[1] * y + a[2] * z;
for (let i = 0; i < nv; i++) {
	const x = V[i * 12], y = V[i * 12 + 1], z = V[i * 12 + 2];
	SX[i] = d3(ux, x, y, z); SY[i] = d3(uy, x, y, z); SZ[i] = -d3(L, x, y, z);
	mx = Math.min(mx, SX[i]); Mx = Math.max(Mx, SX[i]); my = Math.min(my, SY[i]); My = Math.max(My, SY[i]);
}
const ks = Math.min(40, 3000 / Math.max(Mx - mx, My - my)), ws = Math.ceil((Mx - mx + 2) * ks), hs = Math.ceil((My - my + 2) * ks);
for (let i = 0; i < nv; i++) { SX[i] = (SX[i] - mx + 1) * ks; SY[i] = (SY[i] - my + 1) * ks; }
const om = tampon(SX, SY, SZ, ws, hs, false).prof;
const D = ks * 0.05;
function lumiere(x, y, z, biais) {
	const sx = (d3(ux, x, y, z) - mx + 1) * ks, sy = (d3(uy, x, y, z) - my + 1) * ks, d = -d3(L, x, y, z) - biais;
	let s = 0;
	for (const [ox, oy] of [[0, 0], [D, 0], [-D, 0], [0, D], [0, -D]]) {
		const i = Math.floor(sx + ox), j = Math.floor(sy + oy);
		s += i < 0 || j < 0 || i >= ws || j >= hs || om[j * ws + i] > d ? 0.2 : 0;
	}
	return s;
}
const lin = (c) => ((c /= 255) <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
const out = Buffer.alloc(W * H * 3);
const h1 = [38, 158, 242].map(lin), h2 = [196, 228, 250].map(lin), sg = [118, 114, 110].map(lin);
const CS = [1, 0.97, 0.9], CA = [0.88, 0.95, 1.05], CG = [0.42, 0.52, 0.78], E = 0.62;
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
	const o = y * W + x, i = vue.qui[o];
	const r = [0, 0, 0];
	if (i >= 0) {
		const id = [T[i * 3] * 12, T[i * 3 + 1] * 12, T[i * 3 + 2] * 12], b = [vue.BU[o], vue.BV[o], 1 - vue.BU[o] - vue.BV[o]];
		const q = new Float64Array(11);
		for (let c = 0; c < 11; c++) q[c] = b[0] * V[id[0] + c] + b[1] * V[id[1] + c] + b[2] * V[id[2] + c];
		const n = Math.hypot(q[3], q[4], q[5]) || 1;
		// face vue de dos : Roblox retourne la normale
		const e = (k, c) => V[id[k] + c] - V[id[0] + c], g0 = [e(1, 1) * e(2, 2) - e(1, 2) * e(2, 1), e(1, 2) * e(2, 0) - e(1, 0) * e(2, 2), e(1, 0) * e(2, 1) - e(1, 1) * e(2, 0)];
		const face = g0[0] * (xcam - q[0]) + g0[1] * (-dist - q[1]) + g0[2] * (oeil - q[2]) >= 0 ? n : -n;
		q[3] /= face; q[4] /= face; q[5] /= face;
		let g = 1;
		if (tex && V[id[0] + 9] >= 0) g = (tex[(Math.min(th - 1, Math.floor(q[10] * th)) * tw + Math.min(tw - 1, Math.floor(q[9] * tw))) * 2] / 255) ** 2.2;
		const nl = Math.max(0, d3(L, q[3], q[4], q[5]));
		const s = nl > 0 ? soleil * nl * lumiere(q[0] + q[3] * 0.12, q[1] + q[4] * 0.12, q[2] + q[5] * 0.12, 0.10) : 0;
		const am = ambiant * (0.72 + 0.28 * q[5]);
		for (let c = 0; c < 3; c++) r[c] = q[6 + c] * g * (s * CS[c] + am * CA[c]) * E;
	} else if (y > hz) {
		const p = oeil * k * dist / (y + 0.5 - hz), gx = xcam + (x + 0.5 - W / 2) * p / (k * dist), gy = p - dist;
		const s = soleil * L[2] * lumiere(gx, gy, 0, 0.02);
		const dm = ((((Math.floor(gx * 0.8) + Math.floor(gy * 0.8)) % 2) + 2) % 2 - 0.5) * Math.min(1, Math.max(0, 1.5 - p / 60)) * 0.03;
		for (let c = 0; c < 3; c++) r[c] = (sg[c] + dm) * (s * CS[c] + ambiant * CG[c] * 0.8) * E;
	} else {
		const t = y / hz;
		for (let c = 0; c < 3; c++) r[c] = h1[c] * (1 - t) + h2[c] * t;
	}
	for (let c = 0; c < 3; c++) {
		const v = Math.min(1, Math.max(0, r[c]));
		out[o * 3 + c] = Math.round(255 * (v <= 0.0031308 ? v * 12.92 : 1.055 * v ** (1 / 2.4) - 0.055));
	}
}
fs.writeFileSync(fo, out);
