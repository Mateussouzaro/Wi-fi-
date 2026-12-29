// vento.c: o Devorador de verdade. Marcha de raios num tornado volumétrico (funil, saia de poeira, nuvem-mãe girando, relâmpagos por dentro),
// guardando o que há até várias distâncias, para depois juntar com o 3D sem halo nas bordas. Também: quadros do meio (interpolação pelo movimento),
// borrão de movimento, brilho das luzes. Tudo em float linear. gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC vento.c -o vento.so -lm
// Story: LASTBUS-TRAILER
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

#define N3 64
static float R3[N3][N3][N3];
static int pronto = 0;

static uint32_t semente = 12345;
static float sorte(void) { semente = semente * 1664525u + 1013904223u; return (semente >> 8) / 16777216.f; }

void prepara(void) {
    if (pronto) return;
    for (int i = 0; i < N3; i++) for (int j = 0; j < N3; j++) for (int k = 0; k < N3; k++) R3[i][j][k] = sorte();
    pronto = 1;
}

static inline float mistura(float a, float b, float t) { return a + (b - a) * t; }
static inline float prende(float x, float a, float b) { return x < a ? a : x > b ? b : x; }
static inline float suave(float a, float b, float x) { float t = prende((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }

// ruído de valor periódico, em 0..1
static inline float ruido(float x, float y, float z) {
    float fx = floorf(x), fy = floorf(y), fz = floorf(z);
    int i = (int)fx & (N3 - 1), j = (int)fy & (N3 - 1), k = (int)fz & (N3 - 1), i1 = (i + 1) & (N3 - 1), j1 = (j + 1) & (N3 - 1), k1 = (k + 1) & (N3 - 1);
    float u = x - fx, v = y - fy, w = z - fz;
    u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w);
    float a = mistura(mistura(R3[i][j][k], R3[i][j][k1], w), mistura(R3[i][j1][k], R3[i][j1][k1], w), v);
    float b = mistura(mistura(R3[i1][j][k], R3[i1][j][k1], w), mistura(R3[i1][j1][k], R3[i1][j1][k1], w), v);
    return mistura(a, b, u);
}
static inline float fbm(float x, float y, float z, int n) {
    float s = 0, a = .5f, t = 0;
    for (int i = 0; i < n; i++) { s += a * ruido(x, y, z); t += a; a *= .52f; x = x * 2.03f + 11.3f; y = y * 2.01f + 5.7f; z = z * 2.05f + 3.1f; }
    return s / t;
}

typedef struct {
    float M[12];              // câmera -> mundo (3 linhas x 4)
    float tfy, asp;           // tangente de meia abertura vertical, largura/altura
    float t;                  // tempo
    float pos[2];             // onde o funil toca o chão
    float esc;                // tamanho
    float alt;                // altura da base da nuvem
    float raio0, raio1;       // raio no chão e lá em cima
    float inclina[2];         // para onde o alto do funil pende
    float giro;               // velocidade do giro
    float forca;              // densidade do funil
    float saia;               // densidade da poeira do chão
    float nuvem;              // densidade da nuvem
    float sol[3], corsol[3];  // luz quente do horizonte
    float ceu0[3], ceu1[3];   // ambiente de baixo (horizonte) e de cima
    float corfunil[3], corsaia[3], cornuvem[3];
    float raio[4][4];         // clarões por dentro da nuvem: x, y, z, força
    float corraio[3];
    float neblina, corneb[3]; // névoa geral por stud
    float longe;              // até onde marchar
    float chuva;              // cortina de chuva ao longe
    float quadro;             // número do quadro (sorteio do passo)
    float corta;              // nada de vento nem poeira para lá deste v (o lado de dentro do abrigo)
} Vento;

static inline void eixo(const Vento *v, float z, float *x, float *y) {
    float h = z / (v->alt * v->esc), e = v->esc;
    float a = h * 2.2f - v->t * .55f, b = h * 4.6f - v->t * .9f;
    *x = v->pos[0] + v->inclina[0] * h * h * v->alt * e + e * (26 * sinf(a) + 9 * sinf(b + 1)) * suave(0, .5f, h) * (1.15f - .5f * h);
    *y = v->pos[1] + v->inclina[1] * h * h * v->alt * e + e * (22 * cosf(a * .9f + .6f) + 8 * cosf(b)) * suave(0, .5f, h) * (1.15f - .5f * h);
}

static inline float raiofunil(const Vento *v, float h) {
    float q = powf(prende(h, 0, 1.3f), 1.75f);
    return v->esc * (v->raio0 * (1 + .55f * expf(-h * 16)) + (v->raio1 - v->raio0) * (.30f * h + .70f * q * h));
}

static inline float crista(float n) { return 1 - fabsf(2 * n - 1); }

// densidades: funil (d[0]), poeira (d[1]), nuvem (d[2])
static inline void campo(const Vento *v, float x, float y, float z, int det, float *d) {
    float e = v->esc, ALT = v->alt * e, h = z / ALT, ex, ey;
    d[0] = d[1] = d[2] = 0;
    if (z < -2 || h > 1.55f || y > v->corta) return;
    eixo(v, z, &ex, &ey);
    float dx = x - ex, dy = y - ey, r = sqrtf(dx * dx + dy * dy), R = raiofunil(v, h);
    if (h < 1.12f && r < R * 1.55f && v->forca > 0) {
        // o giro: cada camada roda na sua velocidade; as estrias sobem em hélice, como cordas torcidas
        float w = v->giro / (.45f + .55f * R / (v->raio0 * e)), a = w * v->t + h * 4.2f, c = cosf(a), s = sinf(a);
        float X = (dx * c + dy * s) / R, Y = (-dx * s + dy * c) / R, Z = z / (e * 120);
        float n = fbm(X * 1.9f + 20, Y * 1.9f + 20, Z * 1.5f + .30f * v->t, det);
        float a2 = w * 1.6f * v->t + h * 15, c2 = cosf(a2), s2 = sinf(a2);
        float X2 = (dx * c2 + dy * s2) / R, Y2 = (-dx * s2 + dy * c2) / R;
        float f = crista(ruido(X2 * 4.2f + 9, Y2 * 4.2f + 9, Z * 2.2f)) * .55f + crista(ruido(X2 * 8.5f + 3, Y2 * 8.5f + 3, Z * 5.0f)) * .30f + (det > 3 ? crista(ruido(X2 * 17 + 3, Y2 * 17 + 3, Z * 11)) * .15f : .07f);
        float borda = R * (.84f + .60f * (n - .5f) + .26f * (f - .5f));
        float g = 1 - suave(borda * .86f, borda * 1.03f, r);
        float casca = .35f + .65f * suave(.20f, .80f, r / R);
        d[0] = v->forca * g * casca * (.16f + 1.9f * suave(.30f, .80f, n * .45f + f * .55f)) * (1 - suave(1.02f, 1.12f, h));
    }
    float RS = v->raio0 * e * 4.4f, hz = z / (e * 95);
    if (v->saia > 0 && hz < 1.9f && r < RS * 1.35f) {
        // a poeira do chão: rola para fora embaixo e sobe em volta do funil
        float w = v->giro * .85f / (.7f + r / (v->raio0 * e)), a = w * v->t + r / (e * 60), c = cosf(a), s = sinf(a), X = dx * c + dy * s, Y = -dx * s + dy * c, k = 1 / (e * 38);
        float wx = ruido(X * k * .7f + 3, Y * k * .7f + 3, z * k + v->t * .4f) - .5f;
        float n = fbm(X * k + 40 + wx * 1.4f, Y * k + 40 - wx, z * k * 1.25f - v->t * .55f, det + 1);
        float topo = 1.35f * expf(-powf(r / (RS * .50f), 2)) + .26f;
        float g = (1 - suave(topo * .35f, topo * 1.20f, hz + 1.0f * (n - .5f))) * (1 - suave(RS * .50f, RS * 1.25f, r * (1 + .9f * (n - .5f))));
        d[1] = v->saia * g * (.10f + 1.25f * suave(.38f, .66f, n));
    }
    if (v->nuvem > 0 && h > .60f) {
        float w = v->giro * .05f / (.35f + r / (1500 * e)), a = w * v->t + 760 * e / (r + 240 * e), c = cosf(a), s = sinf(a), X = dx * c + dy * s, Y = -dx * s + dy * c, k = 1 / (e * 260);
        float n = fbm(X * k + 60, Y * k + 60, z * k * 1.2f + v->t * .02f, det + 1), m = crista(ruido(X * k * .55f + 9, Y * k * .55f + 9, 3.3f));
        // a base desce em volta do funil (nuvem-parede), com braços que giram, e sobe para longe
        float base = ALT * (1.00f - .22f * expf(-powf(r / (330 * e), 2)) - .10f * expf(-powf(r / (900 * e), 2)) + .16f * suave(500 * e, 2400 * e, r)) + (n - .5f) * 300 * e - (m - .5f) * 90 * e;
        d[2] = v->nuvem * suave(base, base + 90 * e, z) * (.45f + 1.1f * suave(.25f, .75f, n));
    }
}

#define GX 72
#define GY 72
#define GZ 56
typedef struct { float o[3], p[3]; float T[GZ][GY][GX]; } Sombra;

// luz do sol que chega a cada ponto: grade grossa em volta do funil
static void sombras(const Vento *v, Sombra *s) {
    float e = v->esc, L = 1500 * e, A = v->alt * e * 1.35f;
    s->o[0] = v->pos[0] - L / 2; s->o[1] = v->pos[1] - L / 2; s->o[2] = 0;
    s->p[0] = L / GX; s->p[1] = L / GY; s->p[2] = A / GZ;
#pragma omp parallel for schedule(dynamic, 2)
    for (int k = 0; k < GZ; k++) for (int j = 0; j < GY; j++) for (int i = 0; i < GX; i++) {
        float x = s->o[0] + (i + .5f) * s->p[0], y = s->o[1] + (j + .5f) * s->p[1], z = s->o[2] + (k + .5f) * s->p[2], tau = 0, d[3], ds = 26 * e;
        for (int q = 1; q <= 9; q++) {
            float f = ds * (q - .5f) * (1 + .18f * q);
            campo(v, x + v->sol[0] * f, y + v->sol[1] * f, z + v->sol[2] * f, 2, d);
            tau += (d[0] + d[1] + d[2] * .8f) * ds * (1 + .36f * q);
        }
        s->T[k][j][i] = .82f * expf(-tau * .75f) + .18f * expf(-tau * .14f);
    }
}
static inline float luz(const Sombra *s, float x, float y, float z) {
    float a = (x - s->o[0]) / s->p[0] - .5f, b = (y - s->o[1]) / s->p[1] - .5f, c = (z - s->o[2]) / s->p[2] - .5f;
    if (a < 0 || b < 0 || a > GX - 1.001f || b > GY - 1.001f || c > GZ - 1.001f) return 1;
    if (c < 0) c = 0;
    int i = (int)a, j = (int)b, k = (int)c; float u = a - i, w = b - j, q = c - k;
#define TT(K, J, I) s->T[K][J][I]
    return mistura(mistura(mistura(TT(k, j, i), TT(k, j, i + 1), u), mistura(TT(k, j + 1, i), TT(k, j + 1, i + 1), u), w),
                   mistura(mistura(TT(k + 1, j, i), TT(k + 1, j, i + 1), u), mistura(TT(k + 1, j + 1, i), TT(k + 1, j + 1, i + 1), u), w), q);
}

// o céu visto numa direção (atrás de tudo)
static void ceu(const Vento *v, const float *d, float *c) {
    float z = d[2], h = suave(-.02f, .42f, z), so = d[0] * v->sol[0] + d[1] * v->sol[1];
    float n = fbm(d[0] / (fabsf(z) + .16f) * 1.1f + 7 + v->t * .012f, d[1] / (fabsf(z) + .16f) * 1.1f + 7, z * 2.2f, 5);
    float quente = suave(-.35f, .95f, so) * expf(-prende(z, 0, 1) * 9.5f), f = .55f + .95f * n;
    for (int k = 0; k < 3; k++) {
        c[k] = mistura(v->ceu0[k], v->ceu1[k], h) * f + v->corsol[k] * quente * (.55f + .75f * suave(.35f, .7f, n));
        for (int q = 0; q < 4; q++) if (v->raio[q][3] > 0) {
            float rx = v->raio[q][0] - v->M[3], ry = v->raio[q][1] - v->M[7], rz = v->raio[q][2] - v->M[11], rr = sqrtf(rx * rx + ry * ry + rz * rz);
            float cs = (rx * d[0] + ry * d[1] + rz * d[2]) / rr;
            c[k] += v->corraio[k] * v->raio[q][3] * 2.4e-7f * (.4f + 1.2f * n) * expf((cs - 1) * 14) * suave(-.05f, .1f, z);
        }
    }
}

/* marcha: w x h x K x 4 (cor já somada + transparência) até as distâncias corte[K]; o último corte é o infinito, com o céu junto em fundo (w x h x 3) */
void marcha(const Vento *v, int w, int h, int K, const float *corte, float *S, float *fundo, int passos) {
    prepara();
    Sombra *sb = malloc(sizeof(Sombra));
    sombras(v, sb);
#pragma omp parallel for schedule(dynamic, 4)
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
        float px = (2 * (i + .5f) / w - 1) * v->tfy * v->asp, py = (1 - 2 * (j + .5f) / h) * v->tfy, d[3], o[3];
        for (int k = 0; k < 3; k++) { d[k] = v->M[k * 4] * px + v->M[k * 4 + 1] * py - v->M[k * 4 + 2]; o[k] = v->M[k * 4 + 3]; }
        float inv = 1 / sqrtf(d[0] * d[0] + d[1] * d[1] + d[2] * d[2]), prof = inv; // prof: distância ao longo do eixo da câmera por unidade andada
        for (int k = 0; k < 3; k++) d[k] *= inv;
        float *s = S + (size_t)(j * w + i) * K * 4, C[3] = {0, 0, 0}, T = 1, t = 2, fim = v->longe;
        if (d[2] < -1e-4f) fim = fminf(fim, -(o[2] + 1) / d[2]);
        float jt = 52.9829189f * fmodf(.06711056f * (i + 5.588238f * v->quadro) + .00583715f * (j + 5.588238f * v->quadro), 1.f); jt -= floorf(jt); // ruído de gradiente intercalado
        int kc = 0;
        float base = v->longe / passos;
        t += jt * 6;
        while (t < fim && T > .012f) {
            float x = o[0] + d[0] * t, y = o[1] + d[1] * t, z = o[2] + d[2] * t, dn[3];
            float ex = v->pos[0] - x, ey = v->pos[1] - y, dist = sqrtf(ex * ex + ey * ey);
            float ds = prende(3.5f + t * .012f, 4, base * 1.6f);
            float R = raiofunil(v, z / (v->alt * v->esc));
            if (dist > R * 2.4f + 500 * v->esc && z < v->alt * v->esc * .72f) ds = fmaxf(ds, prende((dist - R * 2.4f - 480 * v->esc) * .5f, ds, 90));
            else if (z > v->alt * v->esc * .62f) ds *= 1.25f;
            while (kc < K - 1 && t * prof > corte[kc]) { s[kc * 4] = C[0]; s[kc * 4 + 1] = C[1]; s[kc * 4 + 2] = C[2]; s[kc * 4 + 3] = T; kc++; }
            campo(v, x, y, z, 4, dn);
            float nb = y > v->corta ? 0 : v->neblina * expf(-prende(z, 0, 4000) / 420), som = dn[0] + dn[1] + dn[2] + nb;
            if (som > 1e-6f) {
                float a = 1 - expf(-som * ds), L = luz(sb, x, y, z), hh = prende(z / (v->alt * v->esc), 0, 1.4f);
                float cs = d[0] * v->sol[0] + d[1] * v->sol[1] + d[2] * v->sol[2], fase = .45f + .9f * powf(prende(.5f + .5f * cs, 0, 1), 5);
                for (int k = 0; k < 3; k++) {
                    float amb = mistura(v->ceu0[k], v->ceu1[k], hh), alb = (v->corfunil[k] * dn[0] + v->corsaia[k] * dn[1] + v->cornuvem[k] * dn[2]) / fmaxf(som - nb, 1e-6f);
                    float li = amb * (.75f + .4f * hh) + v->corsol[k] * L * fase * (1.25f - .75f * prende(hh, 0, 1));
                    for (int q2 = 0; q2 < 4; q2++) if (v->raio[q2][3] > 0) {
                        float rx = v->raio[q2][0] - x, ry = v->raio[q2][1] - y, rz = v->raio[q2][2] - z, r2 = rx * rx + ry * ry + rz * rz;
                        li += v->corraio[k] * v->raio[q2][3] / (r2 + 9000);
                    }
                    float cor = (alb * li * (som - nb) + v->corneb[k] * nb) / som;
                    C[k] += T * a * cor;
                }
                T *= 1 - a;
            }
            t += ds * (.75f + .5f * jt);
        }
        for (; kc < K; kc++) { s[kc * 4] = C[0]; s[kc * 4 + 1] = C[1]; s[kc * 4 + 2] = C[2]; s[kc * 4 + 3] = T; }
        if (fundo) ceu(v, d, fundo + (size_t)(j * w + i) * 3);
    }
    free(sb);
}

/* panorama (equiretangular) para iluminar a cena e aparecer nos vidros e poças */
void panorama(const Vento *v0, int w, int h, float *C) {
    prepara();
    Sombra *sb = malloc(sizeof(Sombra));
    sombras(v0, sb);
#pragma omp parallel for schedule(dynamic, 2)
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
        const Vento *v = v0;
        float th = (.5f - (j + .5f) / h) * (float)M_PI, ph = -((i + .5f) / w * 2 - 1) * (float)M_PI, d[3] = {cosf(th) * cosf(ph), cosf(th) * sinf(ph), sinf(th)}, T = 1, cc[3] = {0, 0, 0}, f[3];
        float t = 10, *c = C + (size_t)(j * w + i) * 3;
        while (t < v->longe && T > .02f && d[2] > -.02f) {
            float x = v->M[3] + d[0] * t, y = v->M[7] + d[1] * t, z = v->M[11] + d[2] * t, dn[3], ds = 6 + t * .03f;
            campo(v, x, y, z, 3, dn);
            float som = dn[0] + dn[1] + dn[2];
            if (som > 1e-6f) {
                float a = 1 - expf(-som * ds), L = luz(sb, x, y, z), hh = prende(z / (v->alt * v->esc), 0, 1.4f);
                for (int k = 0; k < 3; k++) {
                    float amb = mistura(v->ceu0[k], v->ceu1[k], hh), alb = (v->corfunil[k] * dn[0] + v->corsaia[k] * dn[1] + v->cornuvem[k] * dn[2]) / som;
                    cc[k] += T * a * alb * (amb * (.75f + .4f * hh) + v->corsol[k] * L * .8f * (1.25f - .75f * prende(hh, 0, 1)));
                }
                T *= 1 - a;
            }
            t += ds;
        }
        ceu(v, d, f);
        for (int k = 0; k < 3; k++) c[k] = cc[k] + T * f[k] * (d[2] < 0 ? .25f : 1);
    }
    free(sb);
}

/* junta: 3D (W x H, cor já multiplicada pelo alfa, alfa, profundidade) com o vento (w x h x K x 4), na resolução do 3D */
void junta(int W, int H, const float *rgba, const float *Z, int w, int h, int K, const float *corte, const float *S, const float *fundo, float *saida) {
#pragma omp parallel for schedule(static)
    for (int J = 0; J < H; J++) for (int I = 0; I < W; I++) {
        float x = (I + .5f) * w / W - .5f, y = (J + .5f) * h / H - .5f;
        x = prende(x, 0, w - 1.001f); y = prende(y, 0, h - 1.001f);
        int i = (int)x, j = (int)y; float u = x - i, v = y - j;
        size_t p = (size_t)J * W + I;
        const float *q = rgba + p * 4; float z = Z[p], a = prende(q[3], 0, 1), *o = saida + p * 3;
        float kf;
        if (!(z < corte[K - 1])) kf = K - 1;
        else { int k = 0; while (k < K - 1 && z > corte[k]) k++; kf = k == 0 ? prende(z / corte[0], 0, 1) - 1 : k - 1 + (z - corte[k - 1]) / (corte[k] - corte[k - 1]); }
        float A[4] = {0, 0, 0, 0}, B[4] = {0, 0, 0, 0}, F[3] = {0, 0, 0};
        for (int c = 0; c < 4; c++) {
            int ii = i + (c & 1), jj = j + (c >> 1); float pe = ((c & 1) ? u : 1 - u) * ((c >> 1) ? v : 1 - v);
            const float *s = S + (size_t)(jj * w + ii) * K * 4;
            for (int k = 0; k < 4; k++) B[k] += pe * s[(K - 1) * 4 + k];
            float V[4];
            if (kf < 0) { for (int k = 0; k < 4; k++) V[k] = mistura(k == 3 ? 1.f : 0.f, s[k], kf + 1); }
            else { int k0 = (int)kf, k1 = k0 + 1 < K ? k0 + 1 : K - 1; float g = kf - k0; for (int k = 0; k < 4; k++) V[k] = mistura(s[k0 * 4 + k], s[k1 * 4 + k], g); }
            for (int k = 0; k < 4; k++) A[k] += pe * V[k];
            for (int k = 0; k < 3; k++) F[k] += pe * fundo[(size_t)(jj * w + ii) * 3 + k];
        }
        for (int k = 0; k < 3; k++) o[k] = q[k] * A[3] + A[k] * a + (B[k] + B[3] * F[k]) * (1 - a);
    }
}

/* quadro do meio: cada pixel dos dois vizinhos vai para onde o seu objeto está no instante do meio (mA e mB, em pixels, já calculados com as
   posições certas); quem está na frente fica, e os dois lados se misturam. id = número do objeto de cada pixel */
void meio(int W, int H, int C, const float *A, const float *zA, const int *iA, const float *mA, const float *B, const float *zB, const int *iB, const float *mB, float f, float *saida, float *zS, int *iS) {
    size_t n = (size_t)W * H;
    float *acu = calloc(n * (C + 1), sizeof(float)), *zb = malloc(n * sizeof(float));
    for (size_t p = 0; p < n; p++) { zb[p] = 1e30f; iS[p] = 0; }
    for (int passo = 0; passo < 2; passo++)                    // 0: descobre o que está na frente; 1: soma
        for (int lado = 0; lado < 2; lado++) {
            const float *Q = lado ? B : A, *z = lado ? zB : zA, *m = lado ? mB : mA; const int *id = lado ? iB : iA; float peso = lado ? f : 1 - f;
            for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {
                size_t p = (size_t)j * W + i;
                float x = i + m[p * 2], y = j + m[p * 2 + 1]; if (!(x > -2 && y > -2 && x < W + 1 && y < H + 1)) continue;
                int x0 = (int)floorf(x), y0 = (int)floorf(y); float u = x - x0, v = y - y0;
                for (int c = 0; c < 4; c++) {
                    int a = x0 + (c & 1), b = y0 + (c >> 1); if (a < 0 || b < 0 || a >= W || b >= H) continue;
                    float w = ((c & 1) ? u : 1 - u) * ((c >> 1) ? v : 1 - v); if (w < .03f) continue;
                    size_t d = (size_t)b * W + a;
                    if (!passo) { if (w > .2f && z[p] < zb[d]) { zb[d] = z[p]; iS[d] = id[p]; } }
                    else if (z[p] < zb[d] * 1.02f + .25f) { float g = w * peso; float *s = acu + d * (C + 1); for (int q = 0; q < C; q++) s[q] += g * Q[p * C + q]; s[C] += g; }
                }
            }
        }
#pragma omp parallel for schedule(static)
    for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {
        size_t p = (size_t)j * W + i; float *s = acu + p * (C + 1);
        if (s[C] > .06f) { for (int q = 0; q < C; q++) saida[p * C + q] = s[q] / s[C]; zS[p] = zb[p] < 1e29f ? zb[p] : zA[p]; }
        else { for (int q = 0; q < C; q++) saida[p * C + q] = mistura(A[p * C + q], B[p * C + q], f); zS[p] = fmaxf(zA[p], zB[p]); iS[p] = zA[p] > zB[p] ? iA[p] : iB[p]; }
    }
    free(acu); free(zb);
}

/* para onde vai cada pixel: posição no mundo pela profundidade, objeto pela tabela. MV[id] = (matriz no outro instante) * (inversa da matriz agora), 3x4;
   cam = câmera agora (3x4), P = mundo -> câmera do outro instante (3x4). tf = tangente de meia abertura agora e lá. longe = distância usada no céu */
void movimento(int W, int H, const float *Z, const int *id, int nid, const float *MV, const float *cam, const float *Pv, float tf0, float tf1, float asp, float longe, float *mov) {
#pragma omp parallel for schedule(static)
    for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {
        size_t p = (size_t)j * W + i; float z = Z[p]; if (!(z < longe)) z = longe;
        float x = (2 * (i + .5f) / W - 1) * tf0 * asp * z, y = (1 - 2 * (j + .5f) / H) * tf0 * z, w[3], q[3], c[3]; int k = id[p]; if (k < 0 || k >= nid || Z[p] >= longe) k = 0;
        for (int a = 0; a < 3; a++) w[a] = cam[a * 4] * x + cam[a * 4 + 1] * y - cam[a * 4 + 2] * z + cam[a * 4 + 3];
        const float *M = MV + k * 12;
        for (int a = 0; a < 3; a++) q[a] = M[a * 4] * w[0] + M[a * 4 + 1] * w[1] + M[a * 4 + 2] * w[2] + M[a * 4 + 3];
        for (int a = 0; a < 3; a++) c[a] = Pv[a * 4] * q[0] + Pv[a * 4 + 1] * q[1] + Pv[a * 4 + 2] * q[2] + Pv[a * 4 + 3];
        if (c[2] > -.05f) { mov[p * 2] = mov[p * 2 + 1] = 0; continue; }
        mov[p * 2] = ((c[0] / -c[2]) / (tf1 * asp) + 1) * .5f * W - .5f - i; mov[p * 2 + 1] = (1 - (c[1] / -c[2]) / tf1) * .5f * H - .5f - j;
    }
}

/* borrão de movimento: junta ao longo do maior movimento da vizinhança, com o que está na frente mandando. mov em pixels por quadro */
void borra(int W, int H, const float *C, const float *Z, const float *mov, float obt, int amostras, float *saida) {
    const int L = 24; int tw = (W + L - 1) / L, th = (H + L - 1) / L;
    float *mx = calloc((size_t)tw * th * 2, sizeof(float)), *nx = calloc((size_t)tw * th * 2, sizeof(float));
#pragma omp parallel for
    for (int b = 0; b < th; b++) for (int a = 0; a < tw; a++) { float best = 0; for (int j = b * L; j < (b + 1) * L && j < H; j++) for (int i = a * L; i < (a + 1) * L && i < W; i++) {
        const float *m = mov + ((size_t)j * W + i) * 2; float q = m[0] * m[0] + m[1] * m[1]; if (q > best) { best = q; mx[(b * tw + a) * 2] = m[0]; mx[(b * tw + a) * 2 + 1] = m[1]; } } }
    for (int b = 0; b < th; b++) for (int a = 0; a < tw; a++) { float best = -1; for (int y = b - 1; y <= b + 1; y++) for (int x = a - 1; x <= a + 1; x++) if (x >= 0 && y >= 0 && x < tw && y < th) {
        float *m = mx + (y * tw + x) * 2, q = m[0] * m[0] + m[1] * m[1]; if (q > best) { best = q; nx[(b * tw + a) * 2] = m[0]; nx[(b * tw + a) * 2 + 1] = m[1]; } } }
#pragma omp parallel for schedule(dynamic, 8)
    for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {
        size_t p = (size_t)j * W + i; const float *n = nx + ((j / L) * tw + i / L) * 2; float vx = n[0] * obt, vy = n[1] * obt, l = sqrtf(vx * vx + vy * vy);
        if (l < .6f) { memcpy(saida + p * 3, C + p * 3, 12); continue; }
        if (l > 90) { vx *= 90 / l; vy *= 90 / l; l = 90; }
        uint32_t q = (uint32_t)(i * 73856093) ^ (uint32_t)(j * 19349663); q = q * 1664525u + 1013904223u; q ^= q >> 13; float jt = ((q >> 9) & 255) / 255.f - .5f;
        const float *m0 = mov + p * 2; float l0 = sqrtf(m0[0] * m0[0] + m0[1] * m0[1]) * obt, z0 = Z[p], w = amostras / (l0 * 1.2f + 1.5f) * .35f + .4f, s[3] = {C[p * 3] * w, C[p * 3 + 1] * w, C[p * 3 + 2] * w};
        for (int k = 0; k < amostras; k++) {
            float t = (k + .5f + jt) / amostras - .5f; int x = (int)(i + vx * t + .5f), y = (int)(j + vy * t + .5f); if (x < 0 || y < 0 || x >= W || y >= H) continue;
            size_t r = (size_t)y * W + x; const float *m1 = mov + r * 2; float l1 = sqrtf(m1[0] * m1[0] + m1[1] * m1[1]) * obt, d = fabsf(t) * l, dz = (Z[r] - z0) / (fminf(Z[r], z0) * .06f + .4f);
            float frente = prende(1 - dz, 0, 1), tras = prende(1 + dz, 0, 1), c1 = prende(1 - (d - l1 * .5f), 0, 1), c0 = prende(1 - (d - l0 * .5f), 0, 1);
            float a = frente * c1 + tras * c0; if (a <= 0) continue;
            w += a; for (int c = 0; c < 3; c++) s[c] += a * C[r * 3 + c];
        }
        for (int c = 0; c < 3; c++) saida[p * 3 + c] = s[c] / w;
    }
    free(mx); free(nx);
}

/* riscos de chuva, folhas e faíscas: n x 12 (x0, y0, prof0, x1, y1, prof1, largura0, largura1, r, g, b, alfa), com teste de profundidade */
void riscos(int W, int H, float *C, const float *Z, int n, const float *L) {
    for (int k = 0; k < n; k++) {
        const float *q = L + k * 12; float x0 = q[0], y0 = q[1], x1 = q[3], y1 = q[4], dx = x1 - x0, dy = y1 - y0, c2 = dx * dx + dy * dy, lm = fmaxf(q[6], q[7]) * .5f + 1;
        int a = (int)floorf(fminf(x0, x1) - lm), b = (int)ceilf(fmaxf(x0, x1) + lm), c = (int)floorf(fminf(y0, y1) - lm), d = (int)ceilf(fmaxf(y0, y1) + lm);
        if (b < 0 || d < 0 || a >= W || c >= H || (b - a) > 900 || (d - c) > 1600) continue;
        if (a < 0) a = 0; if (c < 0) c = 0; if (b >= W) b = W - 1; if (d >= H) d = H - 1;
        for (int j = c; j <= d; j++) for (int i = a; i <= b; i++) {
            float t = c2 > 1e-6f ? prende(((i - x0) * dx + (j - y0) * dy) / c2, 0, 1) : 0, ex = i - x0 - dx * t, ey = j - y0 - dy * t, r = sqrtf(ex * ex + ey * ey), l = mistura(q[6], q[7], t) * .5f;
            float al = prende(l - r + .5f, 0, 1) * fminf(1, l * 2 + .15f) * q[11]; if (al <= 0) continue;
            size_t p = (size_t)j * W + i; float z = mistura(q[2], q[5], t); if (z > Z[p]) continue;
            for (int m = 0; m < 3; m++) C[p * 3 + m] = mistura(C[p * 3 + m], q[8 + m], al);
        }
    }
}

/* brilho das luzes: pirâmide de reduções, só do que passa do limiar */
void brilho(int W, int H, float *C, float limiar, float forca) {
    enum { NN = 7 }; int w[NN], h[NN]; float *P[NN]; w[0] = W / 2; h[0] = H / 2;
    for (int k = 0; k < NN; k++) { if (k) { w[k] = (w[k - 1] + 1) / 2; h[k] = (h[k - 1] + 1) / 2; } P[k] = calloc((size_t)w[k] * h[k] * 3, sizeof(float)); }
#pragma omp parallel for
    for (int j = 0; j < h[0]; j++) for (int i = 0; i < w[0]; i++) for (int m = 0; m < 3; m++) {
        float s = 0; for (int b = 0; b < 2; b++) for (int a = 0; a < 2; a++) { const float *c = C + ((size_t)(j * 2 + b) * W + i * 2 + a) * 3; float l = fmaxf(c[0], fmaxf(c[1], c[2])), g = l > limiar ? (l - limiar) / l : 0; s += fminf(c[m], 40) * g; }
        P[0][((size_t)j * w[0] + i) * 3 + m] = s * .25f; }
    for (int k = 1; k < NN; k++) {
#pragma omp parallel for
        for (int j = 0; j < h[k]; j++) for (int i = 0; i < w[k]; i++) for (int m = 0; m < 3; m++) { float s = 0, t = 0; for (int b = -1; b <= 2; b++) for (int a = -1; a <= 2; a++) {
            int x = i * 2 + a, y = j * 2 + b; if (x < 0 || y < 0 || x >= w[k - 1] || y >= h[k - 1]) continue; float g = ((a == 0 || a == 1) ? 3 : 1) * ((b == 0 || b == 1) ? 3 : 1); s += g * P[k - 1][((size_t)y * w[k - 1] + x) * 3 + m]; t += g; }
            P[k][((size_t)j * w[k] + i) * 3 + m] = s / t; }
    }
    static const float PE[NN] = {.10f, .16f, .20f, .20f, .16f, .12f, .10f};
    for (int k = NN - 1; k >= 0; k--) {                       // sobe somando
        float *up = k + 1 < NN ? P[k + 1] : 0;
#pragma omp parallel for
        for (int j = 0; j < h[k]; j++) for (int i = 0; i < w[k]; i++) for (int m = 0; m < 3; m++) {
            float s = PE[k] * P[k][((size_t)j * w[k] + i) * 3 + m];
            if (up) { float x = prende((i + .5f) * .5f - .5f, 0, w[k + 1] - 1.001f), y = prende((j + .5f) * .5f - .5f, 0, h[k + 1] - 1.001f); int a = (int)x, b = (int)y; float u = x - a, v = y - b; int a1 = a + 1 < w[k + 1] ? a + 1 : a, b1 = b + 1 < h[k + 1] ? b + 1 : b;
#define UU(X, Y) up[((size_t)(Y) * w[k + 1] + (X)) * 3 + m]
                s += mistura(mistura(UU(a, b), UU(a1, b), u), mistura(UU(a, b1), UU(a1, b1), u), v); }
            P[k][((size_t)j * w[k] + i) * 3 + m] = s;
        }
    }
#pragma omp parallel for
    for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) { float x = prende((i + .5f) * .5f - .5f, 0, w[0] - 1.001f), y = prende((j + .5f) * .5f - .5f, 0, h[0] - 1.001f); int a = (int)x, b = (int)y; float u = x - a, v = y - b;
        for (int m = 0; m < 3; m++) { const float *q = P[0]; float s = mistura(mistura(q[((size_t)b * w[0] + a) * 3 + m], q[((size_t)b * w[0] + a + 1) * 3 + m], u), mistura(q[((size_t)(b + 1) * w[0] + a) * 3 + m], q[((size_t)(b + 1) * w[0] + a + 1) * 3 + m], u), v); C[((size_t)j * W + i) * 3 + m] += forca * s; } }
    for (int k = 0; k < NN; k++) free(P[k]);
}

/* revelação: exposição, AgX, saturação, contraste e tom das sombras e das luzes. cor = {exposicao (stops), saturacao, contraste, rs, gs, bs (sombras), rl, gl, bl (luzes), vinheta} */
void revela(int W, int H, const float *C, const float *g, float *saida) {
    static const float A[9] = {.842479062253094f, .0784335999999992f, .0792237451477643f, .0423282422610123f, .878468636469772f, .0791661274605434f, .0423756549057051f, .0784336f, .879142973793104f};
    static const float B[9] = {1.19687900512017f, -.0980208811401368f, -.0990297440797205f, -.0528968517574562f, 1.15190312990417f, -.0989611768448433f, -.0529716355144438f, -.0980434501171241f, 1.15107367264116f};
    float ex = powf(2, g[0]);
#pragma omp parallel for schedule(static)
    for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {
        const float *c = C + ((size_t)j * W + i) * 3; float *o = saida + ((size_t)j * W + i) * 3, x[3], y[3];
        float vx = (i + .5f) / W * 2 - 1, vy = (j + .5f) / H * 2 - 1, vi = 1 - g[9] * suave(.55f, 1.55f, sqrtf(vx * vx * .9f + vy * vy));
        for (int k = 0; k < 3; k++) { float s = 0; for (int m = 0; m < 3; m++) s += A[k * 3 + m] * fmaxf(c[m], 0) * ex * vi; s = prende((log2f(fmaxf(s, 1e-10f)) + 12.47393f) / 16.499999f, 0, 1);
            float x2 = s * s, x4 = x2 * x2; x[k] = 15.5f * x4 * x2 - 40.14f * x4 * s + 31.96f * x4 - 6.868f * x2 * s + .4298f * x2 + .1191f * s - .00232f; }
        for (int k = 0; k < 3; k++) y[k] = prende(B[k * 3] * x[0] + B[k * 3 + 1] * x[1] + B[k * 3 + 2] * x[2], 0, 1);
        float l = .2126f * y[0] + .7152f * y[1] + .0722f * y[2];
        for (int k = 0; k < 3; k++) {
            float q = l + (y[k] - l) * g[1]; q = prende(q, 0, 1);
            q = mistura(q, q * q * (3 - 2 * q), g[2]);
            q += g[3 + k] * (1 - l) * (1 - l) * .5f + g[6 + k] * l * l * .5f;
            o[k] = prende(q, 0, 1);
        }
    }
}
