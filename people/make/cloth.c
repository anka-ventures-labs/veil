/* Position based cloth (Macklin et al. 2016, XPBD with small steps) against a
   moving body given as points with normals. Built and called by cloth.py. */
#include <math.h>
#include <stdlib.h>
#include <string.h>

typedef struct { int n, size; int *head, *next; float cell; } Grid;

static unsigned hash3(int x, int y, int z, int size) {
	return ((unsigned)(x * 73856093) ^ (unsigned)(y * 19349663) ^ (unsigned)(z * 83492791)) % (unsigned)size;
}
static void grid_fill(Grid *g, const float *p, int n, float cell) {
	g->cell = cell;
	g->n = n;
	for (int i = 0; i < g->size; i++) g->head[i] = -1;
	for (int i = 0; i < n; i++) {
		unsigned h = hash3((int)floorf(p[3 * i] / cell), (int)floorf(p[3 * i + 1] / cell), (int)floorf(p[3 * i + 2] / cell), g->size);
		g->next[i] = g->head[h];
		g->head[h] = i;
	}
}
static Grid grid_new(int n) {
	Grid g;
	g.size = n * 2 + 1;
	g.head = malloc(sizeof(int) * g.size);
	g.next = malloc(sizeof(int) * n);
	return g;
}

/* One frame. x, v: cloth. w: inverse mass. e, rest, soft, squash: distance
   constraints, their compliance and the share that resists pushing.
   bx, bn, bv: body points, normals and velocities. gap: cloth to body.
   cinch: how close each point is held to the body, or a negative number.
   twin: rest place of each point on the pattern, for self contact. */
void cloth_frame(int n, float *x, float *v, const float *w,
		int m, const int *e, const float *rest, const float *soft, const float *squash,
		int b, const float *bx, const float *bn, const float *bv,
		const float *gap, const float *cinch, const float *twin,
		float dt, int steps, float gravity, float drag, float rub, float self, float fastest) {
	float h = dt / steps;
	float *old = malloc(sizeof(float) * 3 * n);
	int *near = malloc(sizeof(int) * n);
	Grid gb = grid_new(b), gs = grid_new(n);
	grid_fill(&gb, bx, b, 0.03f);
	int most = n * 12, pairs = 0;
	int *pair = malloc(sizeof(int) * 2 * most);
	for (int s = 0; s < steps; s++) {
		float past = (s + 1) * h - dt; /* the body is given at the end of the frame */
		if (s % 4 == 0) {
			for (int i = 0; i < n; i++) {
				const float *p = x + 3 * i;
				int cx = (int)floorf(p[0] / 0.03f), cy = (int)floorf(p[1] / 0.03f), cz = (int)floorf(p[2] / 0.03f);
				float best = 0.0081f; /* cells share buckets, so far points turn up */
				int who = -1;
				for (int r = 1; r <= 3 && (who < 0 || best > (r - 1) * (r - 1) * 0.0009f); r++)
					for (int a = -r; a <= r; a++) for (int c = -r; c <= r; c++) for (int d = -r; d <= r; d++) {
						if (abs(a) != r && abs(c) != r && abs(d) != r && !(r == 1)) continue;
						for (int k = gb.head[hash3(cx + a, cy + c, cz + d, gb.size)]; k >= 0; k = gb.next[k]) {
							float ux = p[0] - bx[3 * k] - bv[3 * k] * past, uy = p[1] - bx[3 * k + 1] - bv[3 * k + 1] * past, uz = p[2] - bx[3 * k + 2] - bv[3 * k + 2] * past;
							float dd = ux * ux + uy * uy + uz * uz;
							if (dd < best) { best = dd; who = k; }
						}
					}
				near[i] = who;
			}
		}
		if (self > 0 && s % 5 == 0) {
			grid_fill(&gs, x, n, self);
			pairs = 0;
			for (int i = 0; i < n; i++) {
				const float *p = x + 3 * i;
				int cx = (int)floorf(p[0] / self), cy = (int)floorf(p[1] / self), cz = (int)floorf(p[2] / self);
				for (int a = -1; a <= 1; a++) for (int c = -1; c <= 1; c++) for (int d = -1; d <= 1; d++)
					for (int k = gs.head[hash3(cx + a, cy + c, cz + d, gs.size)]; k >= 0; k = gs.next[k]) {
						if (k <= i || pairs >= most) continue;
						float ux = p[0] - x[3 * k], uy = p[1] - x[3 * k + 1], uz = p[2] - x[3 * k + 2];
						if (ux * ux + uy * uy + uz * uz > self * self * 1.4f) continue;
						float tx = twin[3 * i] - twin[3 * k], ty = twin[3 * i + 1] - twin[3 * k + 1], tz = twin[3 * i + 2] - twin[3 * k + 2];
						if (tx * tx + ty * ty + tz * tz < self * self * 4.0f) continue;
						pair[2 * pairs] = i;
						pair[2 * pairs + 1] = k;
						pairs++;
					}
			}
		}
		for (int i = 0; i < 3 * n; i++) old[i] = x[i];
		for (int i = 0; i < n; i++) if (w[i] > 0) {
			v[3 * i + 1] -= gravity * h;
			for (int k = 0; k < 3; k++) {
				v[3 * i + k] *= 1.0f - drag * h;
				x[3 * i + k] += v[3 * i + k] * h;
			}
		}
		for (int c = 0; c < m; c++) {
			int i = e[2 * c], j = e[2 * c + 1];
			float *p = x + 3 * i, *q = x + 3 * j;
			float dx = p[0] - q[0], dy = p[1] - q[1], dz = p[2] - q[2];
			float l = sqrtf(dx * dx + dy * dy + dz * dz) + 1e-9f, miss = l - rest[c];
			float a = soft[c];
			if (miss < 0) a = squash[c];
			if (a < 0) continue;
			float sum = w[i] + w[j];
			if (sum <= 0) continue;
			float k = -miss / (sum + a / (h * h)) / l;
			p[0] += w[i] * k * dx; p[1] += w[i] * k * dy; p[2] += w[i] * k * dz;
			q[0] -= w[j] * k * dx; q[1] -= w[j] * k * dy; q[2] -= w[j] * k * dz;
		}
		for (int c = 0; c < pairs; c++) {
			float *p = x + 3 * pair[2 * c], *q = x + 3 * pair[2 * c + 1];
			float dx = p[0] - q[0], dy = p[1] - q[1], dz = p[2] - q[2];
			float l = sqrtf(dx * dx + dy * dy + dz * dz) + 1e-9f;
			if (l >= self) continue;
			float k = 0.5f * 0.5f * (self - l) / l;
			p[0] += k * dx; p[1] += k * dy; p[2] += k * dz;
			q[0] -= k * dx; q[1] -= k * dy; q[2] -= k * dz;
		}
		for (int i = 0; i < n; i++) if (w[i] > 0) {
			float *p = x + 3 * i;
			int k = near[i];
			if (k >= 0) {
				const float *nn = bn + 3 * k;
				float cx = bx[3 * k] + bv[3 * k] * past, cy = bx[3 * k + 1] + bv[3 * k + 1] * past, cz = bx[3 * k + 2] + bv[3 * k + 2] * past;
				float d = (p[0] - cx) * nn[0] + (p[1] - cy) * nn[1] + (p[2] - cz) * nn[2];
				float push = 0;
				if (d < gap[i]) push = gap[i] - d;
				else if (cinch[i] >= 0 && d > cinch[i]) push = (cinch[i] - d) * 0.15f;
				if (push != 0) for (int a = 0; a < 3; a++) p[a] += push * nn[a];
				if (push > 0) { /* cloth drags along with what it lies on */
					float mx[3], along = 0;
					for (int a = 0; a < 3; a++) { mx[a] = p[a] - old[3 * i + a] - bv[3 * k + a] * h; along += mx[a] * nn[a]; }
					for (int a = 0; a < 3; a++) p[a] -= (mx[a] - along * nn[a]) * rub;
				}
			}
			if (p[1] < 0.004f) p[1] = 0.004f;
		}
		for (int i = 0; i < 3 * n; i++) v[i] = (x[i] - old[i]) / h;
		for (int i = 0; i < n; i++) { /* no explosions */
			float s2 = v[3 * i] * v[3 * i] + v[3 * i + 1] * v[3 * i + 1] + v[3 * i + 2] * v[3 * i + 2];
			if (s2 > fastest * fastest) { float k = fastest / sqrtf(s2); v[3 * i] *= k; v[3 * i + 1] *= k; v[3 * i + 2] *= k; }
		}
	}
	free(old); free(near); free(pair);
	free(gb.head); free(gb.next); free(gs.head); free(gs.next);
}
