/* faceless_nucleo.c - fast kernel of faceless_sdf.py (blocks of a signed distance model, Perlin and cellular noise).
   Compiled on demand with gcc -O3 -fopenmp by faceless_sdf.py. Story: FACELESS-MONSTRO */
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#define N3 512
#define MAXP 1200
#define MAXS 9000

static inline float cl(float x) { return x < 0 ? 0 : (x > 1 ? 1 : x); }
static inline float smin_(float a, float b, float k) {
    if (k <= 0) return a < b ? a : b;
    float h = k - fabsf(a - b); h = h > 0 ? h / k : 0; return (a < b ? a : b) - h * h * k * 0.25f; }

/* noise ------------------------------------------------------------------------------------------------------------ */
static const float G[16][3] = {{1,1,0},{-1,1,0},{1,-1,0},{-1,-1,0},{1,0,1},{-1,0,1},{1,0,-1},{-1,0,-1},{0,1,1},{0,-1,1},{0,1,-1},{0,-1,-1},{1,1,0},{-1,1,0},{0,-1,1},{0,-1,-1}};
static inline uint32_t hs(uint32_t x, uint32_t y, uint32_t z, uint32_t s) {
    uint32_t h = x * 374761393u + y * 668265263u + z * 1440662683u + s * 1274126177u; h ^= h >> 13; h *= 1274126177u; h ^= h >> 16; return h; }
static float pn(float x, float y, float z, uint32_t s) {
    float fx = floorf(x), fy = floorf(y), fz = floorf(z); uint32_t X = (uint32_t)(int32_t)fx, Y = (uint32_t)(int32_t)fy, Z = (uint32_t)(int32_t)fz;
    x -= fx; y -= fy; z -= fz; float u = x*x*x*(x*(x*6-15)+10), v = y*y*y*(y*(y*6-15)+10), w = z*z*z*(z*(z*6-15)+10), r = 0;
    for (int a = 0; a < 2; a++) for (int b = 0; b < 2; b++) for (int c = 0; c < 2; c++) {
        const float *g = G[hs(X + a, Y + b, Z + c, s) & 15];
        r += (a ? u : 1 - u) * (b ? v : 1 - v) * (c ? w : 1 - w) * (g[0] * (x - a) + g[1] * (y - b) + g[2] * (z - c)); }
    return r * 1.4f; }
void perlin(const float *P, long n, uint32_t s, float *o, int th) {
#pragma omp parallel for num_threads(th) schedule(static)
    for (long i = 0; i < n; i++) o[i] = pn(P[3*i], P[3*i+1], P[3*i+2], s); }
/* cellular: F1, F2, id hash of the nearest cell */
void celular(const float *P, long n, uint32_t s, float jit, float *f1, float *f2, uint32_t *id, int th) {
#pragma omp parallel for num_threads(th) schedule(static)
    for (long i = 0; i < n; i++) {
        float x = P[3*i], y = P[3*i+1], z = P[3*i+2]; int X = (int)floorf(x), Y = (int)floorf(y), Z = (int)floorf(z); float a = 1e9, b = 1e9; uint32_t w = 0;
        for (int dx = -1; dx < 2; dx++) for (int dy = -1; dy < 2; dy++) for (int dz = -1; dz < 2; dz++) {
            uint32_t A = X + dx, B = Y + dy, C = Z + dz, h = hs(A, B, C, s), h2 = hs(A, B, C, s + 77), h3 = hs(A, B, C, s + 154);
            float px = X + dx + .5f + (h / 4294967296.f - .5f) * jit - x, py = Y + dy + .5f + (h2 / 4294967296.f - .5f) * jit - y, pz = Z + dz + .5f + (h3 / 4294967296.f - .5f) * jit - z;
            float d = px*px + py*py + pz*pz; if (d < a) { b = a; a = d; w = h; } else if (d < b) b = d; }
        f1[i] = sqrtf(a); f2[i] = sqrtf(b); id[i] = w; } }

/* model ------------------------------------------------------------------------------------------------------------ */
typedef struct { int np, ns, ng; const int *pi; const float *pf; const float *sg; const int *gi; const float *gf; const float *tab; } Mod;
/* pi: tipo op s0 s1 | pf: k c3 M9 r3 p z0 z1 lip (20) | sg: A3 D3 L2 ra dr fn3 ff (13) | gi: p0 p1 | gf: k */
static void prim(const Mod *m, int p, const int *sel, int nsel, const float *X, const float *Y, const float *Z, int n, float *o) {
    const int *I = m->pi + 4 * p; const float *f = m->pf + 20 * p;
    if (I[0] == 0) {
        for (int i = 0; i < n; i++) o[i] = 1e9f;
        int ns = sel ? nsel : I[3] - I[2];
        for (int q = 0; q < ns; q++) {
            const float *s = m->sg + 13 * (sel ? sel[q] : I[2] + q); const float ax = s[0], ay = s[1], az = s[2], dx = s[3], dy = s[4], dz = s[5], il = 1.f / s[6], ra = s[7], dr = s[8], nx = s[9], ny = s[10], nz = s[11], ff = s[12] * s[12] - 1;
            if (s[12] == 1.f) {
#pragma omp simd
                for (int i = 0; i < n; i++) { float x = X[i] - ax, y = Y[i] - ay, z = Z[i] - az, h = (x*dx + y*dy + z*dz) * il; h = h < 0 ? 0 : (h > 1 ? 1 : h); x -= h*dx; y -= h*dy; z -= h*dz;
                    float e = sqrtf(x*x + y*y + z*z) - ra - h*dr; o[i] = e < o[i] ? e : o[i]; }
            } else {
#pragma omp simd
                for (int i = 0; i < n; i++) { float x = X[i] - ax, y = Y[i] - ay, z = Z[i] - az, h = (x*dx + y*dy + z*dz) * il; h = h < 0 ? 0 : (h > 1 ? 1 : h); x -= h*dx; y -= h*dy; z -= h*dz;
                    float t = x*nx + y*ny + z*nz, e = sqrtf(x*x + y*y + z*z + t*t*ff) - ra - h*dr; o[i] = e < o[i] ? e : o[i]; } } }
    } else if (I[0] == 1) {
        const float *M = f + 4; float r0 = 1/f[13], r1 = 1/f[14], r2 = 1/f[15], mr = fminf(f[13], fminf(f[14], f[15]));
#pragma omp simd
        for (int i = 0; i < n; i++) { float x = X[i] - f[1], y = Y[i] - f[2], z = Z[i] - f[3];
            float a = (M[0]*x + M[1]*y + M[2]*z) * r0, b = (M[3]*x + M[4]*y + M[5]*z) * r1, c = (M[6]*x + M[7]*y + M[8]*z) * r2;
            float k0 = sqrtf(a*a + b*b + c*c), k1 = sqrtf(a*a*r0*r0 + b*b*r1*r1 + c*c*r2*r2) + 1e-9f; o[i] = k0 < 1e-3f ? -mr : k0 * (k0 - 1) / k1; }
    } else if (I[0] == 2) {
        const float *T = m->tab + 768 * I[2]; float pw = f[16], z0 = f[17], z1 = f[18], iz = 255.f / (z1 - z0);
        for (int i = 0; i < n; i++) { float z = Z[i], zc = z < z0 ? z0 : (z > z1 ? z1 : z), u = (zc - z0) * iz; int j = (int)u; if (j > 254) j = 254; u -= j;
            float a = T[3*j]*(1-u) + T[3*j+3]*u, yf = T[3*j+1]*(1-u) + T[3*j+4]*u, yb = T[3*j+2]*(1-u) + T[3*j+5]*u, cy = (yf+yb)*.5f, b = (yf-yb)*.5f;
            float x = fabsf(X[i]), y = fabsf(Y[i] - cy), U = x/a, W = y/b, Up = powf(U + 1e-6f, pw - 1), Wp = powf(W + 1e-6f, pw - 1), rho = powf(Up*U + Wp*W + 1e-9f, 1.f/pw), L = sqrtf(x*x + y*y) + 1e-6f;
            float d = rho < .05f ? -fminf(a, b) : L * (1 - 1/rho), nx = Up/a, ny = Wp/b, cs = (nx*x + ny*y) / (L * sqrtf(nx*nx + ny*ny) + 1e-9f); d *= cs < .35f ? .35f : cs;
            float dz = fabsf(z - zc); o[i] = dz > 0 ? sqrtf((d > 0 ? d*d : 0) + dz*dz) : d; }
    } else for (int i = 0; i < n; i++) o[i] = Z[i] - f[1];
}

/* distance at one point with everything (used at block centres); dc[p] = distance of primitive p, sc[s] of segment s */
static float centro(const Mod *m, float x, float y, float z, float *dc, float *sc) {
    float T = 1e9f;
    for (int p = 0; p < m->np; p++) {
        const int *I = m->pi + 4*p;
        if (I[0] == 0) { float b = 1e9f; for (int s = I[2]; s < I[3]; s++) { const float *g = m->sg + 13*s; float qx = x-g[0], qy = y-g[1], qz = z-g[2], h = cl((qx*g[3]+qy*g[4]+qz*g[5]) / g[6]);
                qx -= h*g[3]; qy -= h*g[4]; qz -= h*g[5]; float t = qx*g[9]+qy*g[10]+qz*g[11], e = sqrtf(qx*qx+qy*qy+qz*qz+t*t*(g[12]*g[12]-1)) - g[7] - h*g[8]; sc[s] = e; if (e < b) b = e; } dc[p] = b; }
        else prim(m, p, 0, 0, &x, &y, &z, 1, dc + p); }
    for (int g = 0; g < m->ng; g++) { float d = 1e9f;
        for (int p = m->gi[2*g]; p < m->gi[2*g+1]; p++) { float k = m->pf[20*p]; if (m->pi[4*p+1] == 0) d = d > 1e8f ? dc[p] : smin_(d, dc[p], k); else d = -smin_(-d, dc[p], k); }
        T = T > 1e8f ? d : smin_(T, d, m->gf[g]); }
    return T; }

static void torcer(float *x, float *y, float *z, float amp) {   /* organic warp, same as faceless_escultura.warp */
    float a = *x * .62f, b = *y * .62f, c = *z * .62f, t = cl((*z - .25f) / .95f); t = t*t*(3 - 2*t) * amp;
    float dx = pn(a, b, c, 11), dy = pn(a+7.7f, b+7.7f, c+7.7f, 12), dz = pn(a-5.1f, b-5.1f, c-5.1f, 13) * .4f; *x += dx*t; *y += dy*t; *z += dz*t; }

/* vol: nx*ny*nz (multiples of 8); returns the number of evaluated blocks */
long volume(int np, int ns, int ng, const int *pi, const float *pf, const float *sg, const int *gi, const float *gf, const float *tab,
            const float *lo, float h, const int *nb, float margem, float amp, float *vol, int th) {
    Mod M = {np, ns, ng, pi, pf, sg, gi, gf, tab}; long cont = 0; const float R = 8*h*0.8660254f; const long ny = nb[1]*8L, nz = nb[2]*8L;
#pragma omp parallel num_threads(th) reduction(+:cont)
    {
        float *dc = malloc(sizeof(float)*np), *sc = malloc(sizeof(float)*(ns+1)); int *sel = malloc(sizeof(int)*(ns+1)); float X[N3], Y[N3], Z[N3], T[N3], D[N3], E[N3];
#pragma omp for collapse(3) schedule(dynamic, 64)
        for (int I = 0; I < nb[0]; I++) for (int J = 0; J < nb[1]; J++) for (int K = 0; K < nb[2]; K++) {
            float cx = lo[0] + (I*8+3.5f)*h, cy = lo[1] + (J*8+3.5f)*h, cz = lo[2] + (K*8+3.5f)*h; if (amp > 0) torcer(&cx, &cy, &cz, amp);
            float c0 = centro(&M, cx, cy, cz, dc, sc);
            if (fabsf(c0) > R*1.4f + margem) { for (int i = 0; i < 8; i++) for (int j = 0; j < 8; j++) { float *q = vol + ((I*8L+i)*ny + J*8L+j)*nz + K*8L; for (int k = 0; k < 8; k++) q[k] = c0; } continue; }
            cont++; int n = 0;
            for (int i = 0; i < 8; i++) for (int j = 0; j < 8; j++) for (int k = 0; k < 8; k++, n++) { X[n] = lo[0]+(I*8+i)*h; Y[n] = lo[1]+(J*8+j)*h; Z[n] = lo[2]+(K*8+k)*h; if (amp > 0) torcer(X+n, Y+n, Z+n, amp); }
            int first = 1;
            for (int g = 0; g < ng; g++) { int fg = 1; float kg = gf[g];
                for (int p = gi[2*g]; p < gi[2*g+1]; p++) { const float *f = pf + 20*p; float k = f[0] > kg ? f[0] : kg, lp = f[19], lim = (c0 > 0 ? c0 : 0) + R*(1.1f + 1.1f*lp) + k; int sub = pi[4*p+1];
                    if (dc[p] > (sub ? R*2.4f + k + (c0 < 0 ? -c0 : 0) : lim)) continue;
                    if (sub && fg) continue;
                    int nsel = 0; if (pi[4*p] == 0) { float ml = dc[p] + R*(1.1f + 1.1f*lp); for (int s = pi[4*p+2]; s < pi[4*p+3]; s++) if (sc[s] < ml) sel[nsel++] = s; }
                    prim(&M, p, pi[4*p] == 0 ? sel : 0, nsel, X, Y, Z, N3, E);
                    if (sub) for (int i = 0; i < N3; i++) D[i] = -smin_(-D[i], E[i], f[0]);
                    else if (fg) { memcpy(D, E, sizeof(E)); fg = 0; }
                    else for (int i = 0; i < N3; i++) D[i] = smin_(D[i], E[i], f[0]); }
                if (fg) continue;
                if (first) { memcpy(T, D, sizeof(D)); first = 0; } else for (int i = 0; i < N3; i++) T[i] = smin_(T[i], D[i], kg); }
            if (first) for (int i = 0; i < N3; i++) T[i] = c0;
            n = 0; for (int i = 0; i < 8; i++) for (int j = 0; j < 8; j++) { float *q = vol + ((I*8L+i)*ny + J*8L+j)*nz + K*8L; for (int k = 0; k < 8; k++) q[k] = T[n++]; } }
        free(dc); free(sc); free(sel); }
    return cont; }

/* distance of selected primitives (union, no smoothing) at arbitrary points: masks (bone, nail, tendon...) */
void pontos(int np, int ns, const int *pi, const float *pf, const float *sg, const float *tab, const float *P, long n, float amp, float *o, int th) {
    Mod M = {np, ns, 0, pi, pf, sg, 0, 0, tab};
#pragma omp parallel for num_threads(th) schedule(dynamic, 64)
    for (long b = 0; b < (n + N3 - 1) / N3; b++) { float X[N3], Y[N3], Z[N3], E[N3]; long a = b*N3; int m = n - a < N3 ? n - a : N3;
        for (int i = 0; i < m; i++) { X[i] = P[3*(a+i)]; Y[i] = P[3*(a+i)+1]; Z[i] = P[3*(a+i)+2]; if (amp > 0) torcer(X+i, Y+i, Z+i, amp); o[a+i] = 1e9f; }
        for (int p = 0; p < np; p++) { prim(&M, p, 0, 0, X, Y, Z, m, E); for (int i = 0; i < m; i++) if (E[i] < o[a+i]) o[a+i] = E[i]; } } }

void torcao_pontos(float *P, long n, float amp, int th) {
#pragma omp parallel for num_threads(th) schedule(static)
    for (long i = 0; i < n; i++) torcer(P + 3*i, P + 3*i + 1, P + 3*i + 2, amp); }

/* Fraction of the hemisphere around each normal that leaves the scene without touching any triangle (brute force). */
void visivel(const float *o, const float *n, int m, const float *t, int nt, const float *dirs, int nd, float *out) {
  float *S = malloc(sizeof(float) * 9 * nt);
  for (int i = 0; i < nt; i++) { const float *a = t + 9 * i; for (int c = 0; c < 3; c++) { S[c * nt + i] = a[c]; S[(3 + c) * nt + i] = a[3 + c] - a[c]; S[(6 + c) * nt + i] = a[6 + c] - a[c]; } }
  const float *ax = S, *ay = S + nt, *az = S + 2 * nt, *ux = S + 3 * nt, *uy = S + 4 * nt, *uz = S + 5 * nt, *vx = S + 6 * nt, *vy = S + 7 * nt, *vz = S + 8 * nt;
  #pragma omp parallel for schedule(dynamic, 32)
  for (int i = 0; i < m; i++) { int tot = 0, livre = 0; const float ox = o[3 * i], oy = o[3 * i + 1], oz = o[3 * i + 2];
    for (int k = 0; k < nd; k++) { const float dx = dirs[3 * k], dy = dirs[3 * k + 1], dz = dirs[3 * k + 2]; if (dx * n[3 * i] + dy * n[3 * i + 1] + dz * n[3 * i + 2] < .15f) continue; tot++; int bate = 0;
      for (int b = 0; b < nt && !bate; b += 512) { int e = b + 512 < nt ? b + 512 : nt, h = 0;
        #pragma omp simd reduction(+:h)
        for (int j = b; j < e; j++) { float px = dy * vz[j] - dz * vy[j], py = dz * vx[j] - dx * vz[j], pz = dx * vy[j] - dy * vx[j], det = ux[j] * px + uy[j] * py + uz[j] * pz, inv = 1.f / (det + (det >= 0 ? 1e-12f : -1e-12f));
          float sx = ox - ax[j], sy = oy - ay[j], sz = oz - az[j], u = (sx * px + sy * py + sz * pz) * inv, qx = sy * uz[j] - sz * uy[j], qy = sz * ux[j] - sx * uz[j], qz = sx * uy[j] - sy * ux[j];
          float v = (dx * qx + dy * qy + dz * qz) * inv, d = (vx[j] * qx + vy[j] * qy + vz[j] * qz) * inv; h += (u >= 0) & (v >= 0) & (u + v <= 1) & (d > .004f); }
        bate = h > 0; }
      livre += !bate; }
    out[i] = tot ? (float)livre / tot : 0; }
  free(S);
}
