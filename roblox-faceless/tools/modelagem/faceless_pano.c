/* faceless_pano.c — position based cloth (XPBD, small steps) colliding with a signed distance volume.
   Built on demand by faceless_roupa_sim.py: gcc -O3 -march=native -ffast-math -shared -fPIC.   Story: FACELESS-MONSTRO */
#include <math.h>
#include <stdlib.h>
#include <string.h>

typedef struct { const float *v; int nx, ny, nz; float lo[3], h; } Vol;

static inline float amostra(const Vol *V, const float *p, float *g) {
  float x = (p[0] - V->lo[0]) / V->h, y = (p[1] - V->lo[1]) / V->h, z = (p[2] - V->lo[2]) / V->h;
  if (x < 1 || y < 1 || z < 1 || x > V->nx - 2 || y > V->ny - 2 || z > V->nz - 2) { g[0] = g[1] = 0; g[2] = 1; return 1.f; }
  int i = (int)x, j = (int)y, k = (int)z; float a = x - i, b = y - j, c = z - k; const float *q = V->v + ((size_t)i * V->ny + j) * V->nz + k; size_t dx = (size_t)V->ny * V->nz, dy = V->nz;
  float c000 = q[0], c001 = q[1], c010 = q[dy], c011 = q[dy + 1], c100 = q[dx], c101 = q[dx + 1], c110 = q[dx + dy], c111 = q[dx + dy + 1];
  float x00 = c000 + (c100 - c000) * a, x01 = c001 + (c101 - c001) * a, x10 = c010 + (c110 - c010) * a, x11 = c011 + (c111 - c011) * a;
  float y0 = x00 + (x10 - x00) * b, y1 = x01 + (x11 - x01) * b;
  float d0 = (c100 - c000) * (1 - b) + (c110 - c010) * b, d1 = (c101 - c001) * (1 - b) + (c111 - c011) * b;
  g[0] = d0 * (1 - c) + d1 * c; g[1] = (x10 - x00) * (1 - c) + (x11 - x01) * c; g[2] = y1 - y0;
  float n = sqrtf(g[0] * g[0] + g[1] * g[1] + g[2] * g[2]) + 1e-9f; g[0] /= n; g[1] /= n; g[2] /= n; return y0 + (y1 - y0) * c;
}

/* e: pairs, L0/L: initial/final rest length (the extra cloth grows during the first 60% of the run), k: stiffness 0..1 when stretched, kc: when compressed. grav per vertex is constant. */
void pano(float *x, const float *w, int n, const int *e, const float *L0, const float *L, const float *k, const float *kc, int m, const float *vol, int nx, int ny, int nz, const float *lo, float h,
          int passos, int iter, float dt, float g, float amort, float esp, float atrito, float dself, const float *vento) {
  Vol V = { vol, nx, ny, nz, { lo[0], lo[1], lo[2] }, h }; float *p = malloc(n * 12), *v = calloc(n * 3, 4), *x0 = malloc(n * 12); memcpy(x0, x, n * 12);
  int H = 1 << 17; int *cab = malloc(H * 4), *prox = malloc(n * 4); float cel = dself > 0 ? dself : 1;
  for (int s = 0; s < passos; s++) {
    float cr = s / (.6f * passos); if (cr > 1) cr = 1;
    for (int i = 0; i < n; i++) { float a = w[i] > 0; for (int c = 0; c < 3; c++) p[3 * i + c] = x[3 * i + c] + a * v[3 * i + c] * dt; p[3 * i + 2] += a * g * dt * dt; for (int c = 0; c < 3; c++) p[3 * i + c] += a * vento[c] * dt * dt; }
    for (int it = 0; it < iter; it++) {
      int frente = (s + it) & 1;
      for (int q = 0; q < m; q++) {
        int j = frente ? q : m - 1 - q, a = e[2 * j], b = e[2 * j + 1]; float wa = w[a], wb = w[b], ws = wa + wb; if (ws <= 0) continue;
        float dx = p[3 * b] - p[3 * a], dy = p[3 * b + 1] - p[3 * a + 1], dz = p[3 * b + 2] - p[3 * a + 2], l = sqrtf(dx * dx + dy * dy + dz * dz) + 1e-9f, c = l - (L0[j] + (L[j] - L0[j]) * cr), r = c * (c > 0 ? k[j] : kc[j]) / (l * ws);
        dx *= r; dy *= r; dz *= r; p[3 * a] += wa * dx; p[3 * a + 1] += wa * dy; p[3 * a + 2] += wa * dz; p[3 * b] -= wb * dx; p[3 * b + 1] -= wb * dy; p[3 * b + 2] -= wb * dz;
      }
    }
    if (dself > 0 && s % 3 == 0) {      /* vertex-vertex self collision, ignoring pairs that were already that close at rest */
      memset(cab, -1, H * 4);
      #define CH(i, j, k) (((unsigned)(i) * 73856093u ^ (unsigned)(j) * 19349663u ^ (unsigned)(k) * 83492791u) & (H - 1))
      for (int i = 0; i < n; i++) { int c = CH((int)floorf(p[3 * i] / cel), (int)floorf(p[3 * i + 1] / cel), (int)floorf(p[3 * i + 2] / cel)); prox[i] = cab[c]; cab[c] = i; }
      for (int i = 0; i < n; i++) { int a0 = (int)floorf(p[3 * i] / cel), b0 = (int)floorf(p[3 * i + 1] / cel), c0 = (int)floorf(p[3 * i + 2] / cel);
        for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) for (int c = -1; c < 2; c++) for (int j = cab[CH(a0 + a, b0 + b, c0 + c)]; j >= 0; j = prox[j]) if (j > i && w[i] + w[j] > 0) {
          float dx = p[3 * j] - p[3 * i], dy = p[3 * j + 1] - p[3 * i + 1], dz = p[3 * j + 2] - p[3 * i + 2], l2 = dx * dx + dy * dy + dz * dz; if (l2 >= dself * dself || l2 < 1e-12f) continue;
          float ex = x0[3 * j] - x0[3 * i], ey = x0[3 * j + 1] - x0[3 * i + 1], ez = x0[3 * j + 2] - x0[3 * i + 2]; if (ex * ex + ey * ey + ez * ez < 6.f * dself * dself) continue;
          float l = sqrtf(l2), r = .5f * (dself - l) / l / (w[i] + w[j]); p[3 * i] -= w[i] * r * dx; p[3 * i + 1] -= w[i] * r * dy; p[3 * i + 2] -= w[i] * r * dz; p[3 * j] += w[j] * r * dx; p[3 * j + 1] += w[j] * r * dy; p[3 * j + 2] += w[j] * r * dz; } }
    }
    for (int i = 0; i < n; i++) { if (w[i] <= 0) continue; float gr[3], d = amostra(&V, p + 3 * i, gr);
      if (d < esp) { float a = esp - d; if (a > .03f) a = .03f; for (int c = 0; c < 3; c++) p[3 * i + c] += a * gr[c];
        float t[3], tn = 0, dn = 0; for (int c = 0; c < 3; c++) { t[c] = p[3 * i + c] - x[3 * i + c]; dn += t[c] * gr[c]; } for (int c = 0; c < 3; c++) { t[c] -= dn * gr[c]; tn += t[c] * t[c]; } tn = sqrtf(tn) + 1e-12f;
        float f = atrito; for (int c = 0; c < 3; c++) p[3 * i + c] -= f * t[c]; } }
    for (int i = 0; i < 3 * n; i++) { v[i] = (p[i] - x[i]) / dt * amort; x[i] = p[i]; }
  }
  free(p); free(v); free(x0); free(cab); free(prox);
}
