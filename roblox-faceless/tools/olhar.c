// olhar.c — raios contra as malhas do hotel, com face de trás invisível como no Roblox. Compilado e usado por tools/olhar.py.
// Story: FACELESS-SISTEMAS
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct { float lo[3], hi[3]; int32_t a, n; } No; // n > 0: folha com os triângulos a..a+n-1; senão filhos a e a+1
typedef struct { float v[3], e1[3], e2[3]; int32_t parte, id; } Tri;
static No *nos; static Tri *tris; static int nn;

typedef struct { float lo[3], hi[3]; } Cx;
static void junta(Cx *c, const Cx *d) { for (int k = 0; k < 3; k++) { if (d->lo[k] < c->lo[k]) c->lo[k] = d->lo[k]; if (d->hi[k] > c->hi[k]) c->hi[k] = d->hi[k]; } }
static const Cx VAZIA = {{1e30f, 1e30f, 1e30f}, {-1e30f, -1e30f, -1e30f}};
static float area(const Cx *c) { float x = c->hi[0] - c->lo[0], y = c->hi[1] - c->lo[1], z = c->hi[2] - c->lo[2]; return x < 0 ? 0 : x * y + y * z + z * x; }

/// monta a árvore: v = nt*9 vértices, parte = nt donos. Devolve quantos nós
int monta(int nt, const float *v, const int32_t *parte) {
	Cx *cx = malloc(sizeof(Cx) * nt); int32_t *ix = malloc(4 * nt);
	for (int i = 0; i < nt; i++) {
		cx[i] = VAZIA; ix[i] = i;
		for (int j = 0; j < 3; j++) for (int k = 0; k < 3; k++) { float q = v[i * 9 + j * 3 + k]; if (q < cx[i].lo[k]) cx[i].lo[k] = q; if (q > cx[i].hi[k]) cx[i].hi[k] = q; }
	}
	free(nos); free(tris);
	nos = malloc(sizeof(No) * 2 * nt); tris = malloc(sizeof(Tri) * nt);
	int pilha[128][3], np = 0; nn = 1;
	pilha[np][0] = 0; pilha[np][1] = 0; pilha[np++][2] = nt;
	while (np) {
		int no = pilha[--np][0], a = pilha[np][1], b = pilha[np][2];
		Cx c = VAZIA, m = VAZIA;
		for (int i = a; i < b; i++) {
			junta(&c, &cx[ix[i]]);
			for (int k = 0; k < 3; k++) { float q = (cx[ix[i]].lo[k] + cx[ix[i]].hi[k]) / 2; if (q < m.lo[k]) m.lo[k] = q; if (q > m.hi[k]) m.hi[k] = q; }
		}
		memcpy(nos[no].lo, c.lo, 12); memcpy(nos[no].hi, c.hi, 12);
		enum { B = 12 };
		float melhor = 1e30f; int me = -1, mb = 0;
		if (b - a > 4) for (int k = 0; k < 3; k++) {
			float l = m.lo[k], r = m.hi[k]; if (r - l < 1e-6f) continue;
			Cx bc[B]; int bn[B] = {0}; for (int i = 0; i < B; i++) bc[i] = VAZIA;
			for (int i = a; i < b; i++) { int q = (int)(((cx[ix[i]].lo[k] + cx[ix[i]].hi[k]) / 2 - l) / (r - l) * B); if (q >= B) q = B - 1; bn[q]++; junta(&bc[q], &cx[ix[i]]); }
			float ad[B]; int nd = 0; Cx t = VAZIA;
			for (int i = B - 1; i > 0; i--) { junta(&t, &bc[i]); nd += bn[i]; ad[i] = area(&t) * nd; }
			t = VAZIA; int ne = 0;
			for (int i = 1; i < B; i++) { junta(&t, &bc[i - 1]); ne += bn[i - 1]; if (ne == 0 || ne == b - a) continue; float s = area(&t) * ne + ad[i]; if (s < melhor) { melhor = s; me = k; mb = i; } }
		}
		if (me < 0) { nos[no].a = a; nos[no].n = b - a; continue; }
		float l = m.lo[me], r = m.hi[me]; int i = a, j = b - 1;
		while (i <= j) { int q = (int)(((cx[ix[i]].lo[me] + cx[ix[i]].hi[me]) / 2 - l) / (r - l) * B); if (q >= B) q = B - 1; if (q < mb) i++; else { int32_t t = ix[i]; ix[i] = ix[j]; ix[j--] = t; } }
		nos[no].a = nn; nos[no].n = 0; nn += 2;
		pilha[np][0] = nos[no].a; pilha[np][1] = a; pilha[np++][2] = i;
		pilha[np][0] = nos[no].a + 1; pilha[np][1] = i; pilha[np++][2] = b;
	}
	for (int i = 0; i < nt; i++) {
		const float *q = v + ix[i] * 9; Tri *t = &tris[i];
		for (int k = 0; k < 3; k++) { t->v[k] = q[k]; t->e1[k] = q[3 + k] - q[k]; t->e2[k] = q[6 + k] - q[k]; }
		t->parte = parte[ix[i]]; t->id = ix[i];
	}
	free(cx); free(ix);
	return nn;
}

static inline float entra(const No *n, const float *o, const float *inv, float tmax) {
	float t0 = 0, t1 = tmax;
	for (int k = 0; k < 3; k++) { float a = (n->lo[k] - o[k]) * inv[k], b = (n->hi[k] - o[k]) * inv[k]; float c = a < b ? a : b, d = a < b ? b : a; t0 = c > t0 ? c : t0; t1 = d < t1 ? d : t1; }
	return t0 <= t1 * 1.0000004f ? t0 : 1e30f;
}
// > 0 = frente, < 0 = de trás, 0 = não acerta
static inline float acerta(const Tri *t, const float *o, const float *d, float *cosn) {
	const float *a = t->e1, *b = t->e2;
	float p[3] = {d[1] * b[2] - d[2] * b[1], d[2] * b[0] - d[0] * b[2], d[0] * b[1] - d[1] * b[0]};
	float det = a[0] * p[0] + a[1] * p[1] + a[2] * p[2];
	if (fabsf(det) < 1e-12f) return 0;
	float s[3] = {o[0] - t->v[0], o[1] - t->v[1], o[2] - t->v[2]}, i = 1 / det;
	float u = (s[0] * p[0] + s[1] * p[1] + s[2] * p[2]) * i; if (u < -1e-6f || u > 1.000001f) return 0;
	float q[3] = {s[1] * a[2] - s[2] * a[1], s[2] * a[0] - s[0] * a[2], s[0] * a[1] - s[1] * a[0]};
	float w = (d[0] * q[0] + d[1] * q[1] + d[2] * q[2]) * i; if (w < -1e-6f || u + w > 1.000001f) return 0;
	float r = (b[0] * q[0] + b[1] * q[1] + b[2] * q[2]) * i; if (r <= 1e-4f) return 0;
	if (cosn) { float n[3] = {a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]}; *cosn = fabsf(det) / sqrtf(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]); }
	return det > 0 ? r : -r;
}

/// nc câmeras com nd direções cada. ativo[c] aponta para np bytes (1 = a parte existe e é opaca).
/// Sai: parte e distância da 1ª face de frente (-1 = nada), triângulo, outra parte no mesmo plano (-1) e parte vista por trás antes dela (-1)
void olha(int nc, int nd, const float *o, const float *d, const uint8_t *ativo, const int32_t *qual, int np, float junto, int32_t *parte, float *dist, int32_t *tri, int32_t *gemea, int32_t *tras) {
#pragma omp parallel for schedule(dynamic, 4)
	for (int c = 0; c < nc; c++) for (int r = 0; r < nd; r++) {
		const uint8_t *at = ativo + (size_t)qual[c] * np; const float *oo = o + c * 3, *dd = d + ((size_t)c * nd + r) * 3; size_t s = (size_t)c * nd + r;
		float inv[3]; for (int k = 0; k < 3; k++) inv[k] = 1 / (fabsf(dd[k]) < 1e-9f ? 1e-9f : dd[k]);
		int pilha[96], n = 0, melhor = -1, atras = -1; float t = 1e29f, tb = 1e29f, cosn = 1;
		pilha[n++] = 0;
		while (n) {
			const No *q = &nos[pilha[--n]];
			if (entra(q, oo, inv, t) > t) continue;
			if (q->n) { for (int i = q->a; i < q->a + q->n; i++) if (at[tris[i].parte]) { float cn = 0, h = acerta(&tris[i], oo, dd, &cn); if (h > 0 && h < t) { t = h; melhor = i; cosn = cn; } else if (h < 0 && -h < tb) { tb = -h; atras = i; } } continue; }
			float a = entra(&nos[q->a], oo, inv, t), b = entra(&nos[q->a + 1], oo, inv, t);
			if (a < b) { if (b < 1e30f) pilha[n++] = q->a + 1; pilha[n++] = q->a; } else { if (a < 1e30f) pilha[n++] = q->a; if (b < 1e30f) pilha[n++] = q->a + 1; }
		}
		parte[s] = melhor < 0 ? -1 : tris[melhor].parte; dist[s] = t; tri[s] = melhor < 0 ? -1 : tris[melhor].id; tras[s] = atras >= 0 && tb < t - 0.25f ? tris[atras].parte : -1; gemea[s] = -1;
		if (melhor < 0 || junto <= 0) continue;
		float lim = junto / (cosn > 0.05f ? cosn : 0.05f); n = 0; pilha[n++] = 0;
		while (n) {
			const No *q = &nos[pilha[--n]];
			if (entra(q, oo, inv, t + lim) > t + lim) continue;
			if (q->n) { for (int i = q->a; i < q->a + q->n; i++) if (at[tris[i].parte] && tris[i].parte != parte[s]) { float cn = 0, h = acerta(&tris[i], oo, dd, &cn); if (h > t - lim && h < t + lim && fabsf(cn - cosn) < 0.02f) gemea[s] = tris[i].parte; } continue; }
			pilha[n++] = q->a; pilha[n++] = q->a + 1;
		}
	}
}
