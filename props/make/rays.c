/* Rays against triangles, for baking shade and rounded edges.
 * Built on demand by rays.py. Threads split the points between them. */
#include <math.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct { float lo[3], hi[3]; int32_t left, count; } Node; /* count 0: children at left, left+1 */
typedef struct { Node *node; int32_t *tri; float *v; int32_t *f; int used, nf; float *mid; } Bvh;

static void grow(Bvh *b, int n, int from, int count) {
	Node *q = &b->node[n];
	for (int k = 0; k < 3; k++) { q->lo[k] = 1e30f; q->hi[k] = -1e30f; }
	float cl[3] = {1e30f, 1e30f, 1e30f}, ch[3] = {-1e30f, -1e30f, -1e30f};
	for (int i = from; i < from + count; i++) {
		int t = b->tri[i];
		for (int c = 0; c < 3; c++) for (int k = 0; k < 3; k++) {
			float x = b->v[b->f[t * 3 + c] * 3 + k];
			if (x < q->lo[k]) q->lo[k] = x;
			if (x > q->hi[k]) q->hi[k] = x;
		}
		for (int k = 0; k < 3; k++) { float x = b->mid[t * 3 + k]; if (x < cl[k]) cl[k] = x; if (x > ch[k]) ch[k] = x; }
	}
	q->left = from; q->count = count;
	if (count <= 4) return;
	int axis = 0;
	for (int k = 1; k < 3; k++) if (ch[k] - cl[k] > ch[axis] - cl[axis]) axis = k;
	if (ch[axis] - cl[axis] < 1e-12f) return;
	/* binned surface area split */
	enum { B = 12 };
	int cnt[B] = {0}; float lo[B][3], hi[B][3];
	for (int i = 0; i < B; i++) for (int k = 0; k < 3; k++) { lo[i][k] = 1e30f; hi[i][k] = -1e30f; }
	float scale = B / (ch[axis] - cl[axis]);
	for (int i = from; i < from + count; i++) {
		int t = b->tri[i], s = (int)((b->mid[t * 3 + axis] - cl[axis]) * scale);
		if (s >= B) s = B - 1;
		cnt[s]++;
		for (int c = 0; c < 3; c++) for (int k = 0; k < 3; k++) {
			float x = b->v[b->f[t * 3 + c] * 3 + k];
			if (x < lo[s][k]) lo[s][k] = x;
			if (x > hi[s][k]) hi[s][k] = x;
		}
	}
	float best = 1e30f; int cut = -1;
	for (int c = 1; c < B; c++) {
		float cost = 0;
		for (int side = 0; side < 2; side++) {
			float l[3] = {1e30f, 1e30f, 1e30f}, h[3] = {-1e30f, -1e30f, -1e30f}; int n2 = 0;
			for (int i = side ? c : 0; i < (side ? B : c); i++) { n2 += cnt[i];
				for (int k = 0; k < 3; k++) { if (lo[i][k] < l[k]) l[k] = lo[i][k]; if (hi[i][k] > h[k]) h[k] = hi[i][k]; } }
			if (!n2) { cost = 1e30f; break; }
			float x = h[0] - l[0], y = h[1] - l[1], z = h[2] - l[2];
			cost += n2 * (x * y + y * z + z * x);
		}
		if (cost < best) { best = cost; cut = c; }
	}
	if (cut < 0) return;
	int i = from, j = from + count - 1;
	while (i <= j) {
		int s = (int)((b->mid[b->tri[i] * 3 + axis] - cl[axis]) * scale);
		if (s >= B) s = B - 1;
		if (s < cut) i++; else { int t = b->tri[i]; b->tri[i] = b->tri[j]; b->tri[j--] = t; }
	}
	int left = b->used; b->used += 2;
	q->left = left; q->count = 0;
	grow(b, left, from, i - from);
	grow(b, left + 1, i, from + count - i);
}

void *build(const float *v, int nv, const int32_t *f, int nf) {
	Bvh *b = calloc(1, sizeof *b);
	b->v = malloc(sizeof(float) * 3 * nv); memcpy(b->v, v, sizeof(float) * 3 * nv);
	b->f = malloc(sizeof(int32_t) * 3 * nf); memcpy(b->f, f, sizeof(int32_t) * 3 * nf);
	b->nf = nf; b->tri = malloc(sizeof(int32_t) * nf); b->mid = malloc(sizeof(float) * 3 * nf);
	b->node = malloc(sizeof(Node) * (2 * nf + 2));
	for (int t = 0; t < nf; t++) { b->tri[t] = t;
		for (int k = 0; k < 3; k++) b->mid[t * 3 + k] = (v[f[t * 3] * 3 + k] + v[f[t * 3 + 1] * 3 + k] + v[f[t * 3 + 2] * 3 + k]) / 3; }
	b->used = 1; grow(b, 0, 0, nf);
	return b;
}
void drop(void *p) { Bvh *b = p; free(b->v); free(b->f); free(b->tri); free(b->mid); free(b->node); free(b); }

/* nearest hit within far; returns triangle or -1 */
static int hit(const Bvh *b, const float *o, const float *d, float near, float *far, float *uu, float *vv, int any) {
	float inv[3] = {1 / (fabsf(d[0]) > 1e-12f ? d[0] : 1e-12f), 1 / (fabsf(d[1]) > 1e-12f ? d[1] : 1e-12f), 1 / (fabsf(d[2]) > 1e-12f ? d[2] : 1e-12f)};
	int stack[64], top = 0, found = -1; stack[top++] = 0;
	while (top) {
		const Node *q = &b->node[stack[--top]];
		float t0 = near, t1 = *far;
		for (int k = 0; k < 3; k++) {
			float a = (q->lo[k] - o[k]) * inv[k], c = (q->hi[k] - o[k]) * inv[k];
			if (a > c) { float s = a; a = c; c = s; }
			if (a > t0) t0 = a;
			if (c < t1) t1 = c;
		}
		if (t0 > t1) continue;
		if (!q->count) { if (top < 62) { stack[top++] = q->left; stack[top++] = q->left + 1; } continue; }
		for (int i = q->left; i < q->left + q->count; i++) {
			int t = b->tri[i];
			const float *A = &b->v[b->f[t * 3] * 3], *B = &b->v[b->f[t * 3 + 1] * 3], *C = &b->v[b->f[t * 3 + 2] * 3];
			float e1[3] = {B[0] - A[0], B[1] - A[1], B[2] - A[2]}, e2[3] = {C[0] - A[0], C[1] - A[1], C[2] - A[2]};
			float p[3] = {d[1] * e2[2] - d[2] * e2[1], d[2] * e2[0] - d[0] * e2[2], d[0] * e2[1] - d[1] * e2[0]};
			float det = e1[0] * p[0] + e1[1] * p[1] + e1[2] * p[2];
			if (fabsf(det) < 1e-20f) continue;
			float r = 1 / det, s[3] = {o[0] - A[0], o[1] - A[1], o[2] - A[2]};
			float u = (s[0] * p[0] + s[1] * p[1] + s[2] * p[2]) * r;
			if (u < 0 || u > 1) continue;
			float q2[3] = {s[1] * e1[2] - s[2] * e1[1], s[2] * e1[0] - s[0] * e1[2], s[0] * e1[1] - s[1] * e1[0]};
			float w = (d[0] * q2[0] + d[1] * q2[1] + d[2] * q2[2]) * r;
			if (w < 0 || u + w > 1) continue;
			float T = (e2[0] * q2[0] + e2[1] * q2[1] + e2[2] * q2[2]) * r;
			if (T > near && T < *far) { *far = T; found = t; *uu = u; *vv = w; if (any) return t; }
		}
	}
	return found;
}

static inline uint32_t next(uint32_t *s) { uint32_t x = *s; x ^= x << 13; x ^= x >> 17; x ^= x << 5; return *s = x; }
static inline float unit(uint32_t *s) { return (next(s) >> 8) * (1.0f / 16777216.0f); }
static void frame(const float *n, float *t, float *b) {
	float s = n[2] >= 0 ? 1.0f : -1.0f, a = -1 / (s + n[2]), c = n[0] * n[1] * a;
	t[0] = 1 + s * n[0] * n[0] * a; t[1] = s * c; t[2] = -s * n[0];
	b[0] = c; b[1] = s + n[1] * n[1] * a; b[2] = -n[1];
}

typedef struct { const Bvh *b; const float *p, *n, *fn; float *out; int from, to, rays, kind; float far, floor, pass; } Job;

static void *work(void *arg) {
	Job *j = arg;
	for (int i = j->from; i < j->to; i++) {
		const float *p = &j->p[i * 3], *n = &j->n[i * 3];
		uint32_t s = (uint32_t)i * 2654435761u + 12345u; if (!s) s = 1; next(&s); next(&s);
		float t[3], u[3]; frame(n, t, u);
		if (j->kind == 0) { /* share of the cosine-weighted sky that is open */
			float open = 0;
			float o[3]; for (int k = 0; k < 3; k++) o[k] = p[k] + n[k] * 1e-4f;
			for (int r = 0; r < j->rays; r++) {
				float a = (r + unit(&s)) / j->rays, h = 6.2831853f * unit(&s), rad = sqrtf(a), z = sqrtf(1 - a), d[3];
				for (int k = 0; k < 3; k++) d[k] = t[k] * rad * cosf(h) + u[k] * rad * sinf(h) + n[k] * z;
				float far = j->far, x, y;
				if (d[1] < 0 && o[1] > j->floor) { float g = (j->floor - o[1]) / d[1]; if (g < far) { open += 0.25f * g / far; continue; } }
				float light = 1, near = 1e-5f;
				for (int step = 0; step < 8; step++) { /* leaves let a share through */
					far = j->far;
					if (hit(j->b, o, d, near, &far, &x, &y, j->pass <= 0) < 0) break;
					light *= j->pass; near = far + 1e-3f;
					if (light < 0.02f) { light = 0; break; }
				}
				open += light;
			}
			j->out[i] = open / j->rays;
		} else { /* rounded edge: mean normal of what lies within far, out: normal, convexity */
			float sum[3] = {n[0], n[1], n[2]}; const float *fn = j->fn; float bend = 0;
			for (int r = 0; r < j->rays; r++) {
				/* a chord through the ball round p, along one of three axes */
				float a = 6.2831853f * unit(&s), rad = j->far * sqrtf(unit(&s)), l = sqrtf(fmaxf(j->far * j->far - rad * rad, 0));
				int ax = (r & 1) ? 2 : ((r & 2) ? 0 : 1);
				const float *A = ax == 0 ? t : ax == 1 ? u : n, *B = ax == 0 ? u : ax == 1 ? n : t, *C = ax == 0 ? n : ax == 1 ? t : u;
				float o[3], d[3];
				for (int k = 0; k < 3; k++) { o[k] = p[k] + (B[k] * cosf(a) + C[k] * sinf(a)) * rad + A[k] * l; d[k] = -A[k]; }
				float near = 0, x, y;
				for (int step = 0; step < 6; step++) {
					float far = 2 * l; int h = hit(j->b, o, d, near, &far, &x, &y, 0);
					if (h < 0) break;
					near = far + 1e-6f;
					const float *m = &fn[h * 3];
					float facing = fabsf(m[0] * A[0] + m[1] * A[1] + m[2] * A[2]);
					if (facing < 0.05f) continue;
					float w = 1 / fmaxf(facing, 0.2f);
					float same = m[0] * n[0] + m[1] * n[1] + m[2] * n[2];
					if (same < -0.3f) continue; /* the far side of a thin wall */
					for (int k = 0; k < 3; k++) sum[k] += m[k] * w;
					float q[3]; for (int k = 0; k < 3; k++) q[k] = o[k] + d[k] * far - p[k];
					bend -= (q[0] * n[0] + q[1] * n[1] + q[2] * n[2]) * w / j->far;
				}
			}
			float l = sqrtf(sum[0] * sum[0] + sum[1] * sum[1] + sum[2] * sum[2]) + 1e-9f;
			for (int k = 0; k < 3; k++) j->out[i * 4 + k] = sum[k] / l;
			j->out[i * 4 + 3] = bend / j->rays;
		}
	}
	return 0;
}

static void spread(Job proto, int count) {
	enum { T = 8 }; pthread_t id[T]; Job job[T * 1];
	/* interleaved blocks would share the load better, plain slices keep it simple */
	for (int t = 0; t < T; t++) { job[t] = proto; job[t].from = (int64_t)count * t / T; job[t].to = (int64_t)count * (t + 1) / T; pthread_create(&id[t], 0, work, &job[t]); }
	for (int t = 0; t < T; t++) pthread_join(id[t], 0);
}
void open_sky(void *b, const float *p, const float *n, int count, int rays, float far, float floor, float pass, float *out) {
	Job j = {b, p, n, 0, out, 0, 0, rays, 0, far, floor, pass}; spread(j, count);
}
void rounded(void *b, const float *facenormals, const float *p, const float *n, int count, int rays, float radius, float *out) {
	Job j = {b, p, n, facenormals, out, 0, 0, rays, 1, radius, -1e30f, 0}; spread(j, count);
}
void nearest(void *b, const float *o, const float *d, int count, float far, float *out) {
	for (int i = 0; i < count; i++) { float f = far, x, y; int h = hit(b, &o[i * 3], &d[i * 3], 1e-5f, &f, &x, &y, 0); out[i] = h < 0 ? -1 : f; }
}

/* first triangle along each ray: tri or -1, and (distance, u, v) */
typedef struct { const Bvh *b; const float *o, *d; int from, to; float far; int32_t *tri; float *at; } Look;
static void *looking(void *arg) {
	Look *j = arg;
	for (int i = j->from; i < j->to; i++) {
		float far = j->far, u = 0, v = 0;
		j->tri[i] = hit(j->b, &j->o[i * 3], &j->d[i * 3], 1e-6f, &far, &u, &v, 0);
		j->at[i * 3] = far; j->at[i * 3 + 1] = u; j->at[i * 3 + 2] = v;
	}
	return 0;
}
void look(void *b, const float *o, const float *d, int count, float far, int32_t *tri, float *at) {
	enum { T = 8 }; pthread_t id[T]; Look job[T];
	for (int t = 0; t < T; t++) { job[t] = (Look){b, o, d, (int64_t)count * t / T, (int64_t)count * (t + 1) / T, far, tri, at}; pthread_create(&id[t], 0, looking, &job[t]); }
	for (int t = 0; t < T; t++) pthread_join(id[t], 0);
}
