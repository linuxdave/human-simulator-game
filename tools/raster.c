// Draws triangles seen straight on from one side into a depth picture and a "what is it" picture.  gcc -O3 -shared -fPIC
#include <math.h>
void raster(const double *t, const int *id, int n, float *depth, int *what, int w, int h, double ox, double oy, double cell) {
	for (int i = 0; i < n; i++) {
		const double *p = t + i * 9; double x0 = (p[0] - ox) / cell, y0 = (p[1] - oy) / cell, z0 = p[2], x1 = (p[3] - ox) / cell, y1 = (p[4] - oy) / cell, z1 = p[5], x2 = (p[6] - ox) / cell, y2 = (p[7] - oy) / cell, z2 = p[8];
		double a = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0); if (fabs(a) < 1e-9) continue;
		int lx = (int)fmax(floor(fmin(x0, fmin(x1, x2))), 0), hx = (int)fmin(ceil(fmax(x0, fmax(x1, x2))), w - 1), ly = (int)fmax(floor(fmin(y0, fmin(y1, y2))), 0), hy = (int)fmin(ceil(fmax(y0, fmax(y1, y2))), h - 1);
		for (int y = ly; y <= hy; y++) for (int x = lx; x <= hx; x++) {
			double cx = x + 0.5, cy = y + 0.5, b1 = ((cx - x0) * (y2 - y0) - (x2 - x0) * (cy - y0)) / a, b2 = ((x1 - x0) * (cy - y0) - (cx - x0) * (y1 - y0)) / a, b0 = 1 - b1 - b2;
			if (b0 < -1e-4 || b1 < -1e-4 || b2 < -1e-4) continue; float z = (float)(b0 * z0 + b1 * z1 + b2 * z2); int k = y * w + x; if (z > depth[k]) { depth[k] = z; what[k] = id[i]; }
		}
	}
}
