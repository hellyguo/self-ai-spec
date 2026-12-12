#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>

static double now(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec / 1e9;
}

/* 采样窗口像素的哈希，stride 以字节为单位，避免整幅图全量扫描。 */
static uint64_t hash_image(XImage *img, int stride) {
    uint64_t h = 1469598103934665603ULL;
    unsigned char *data = (unsigned char *)img->data;
    long size = (long)img->bytes_per_line * img->height;
    for (long i = 0; i < size; i += stride) {
        h ^= data[i];
        h *= 1099511628211ULL;
    }
    return h;
}

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: %s <window-id> <seconds> [stride]\n", argv[0]);
        return 2;
    }
    Window win = (Window)strtoul(argv[1], NULL, 0);
    double duration = atof(argv[2]);
    int stride = argc > 3 ? atoi(argv[3]) : 97;

    Display *dpy = XOpenDisplay(NULL);
    if (!dpy) { fprintf(stderr, "cannot open display\n"); return 1; }
    XWindowAttributes attr;
    if (!XGetWindowAttributes(dpy, win, &attr)) {
        fprintf(stderr, "cannot get window attributes\n");
        return 1;
    }
    int w = attr.width, h = attr.height;
    int cx = 0, cy = 0, cw = w, ch = h;
    if (argc >= 7) {
        cx = atoi(argv[4]);
        cy = atoi(argv[5]);
        cw = atoi(argv[6]);
        ch = atoi(argv[7]);
        if (cx + cw > w) cw = w - cx;
        if (cy + ch > h) ch = h - cy;
    }
    fprintf(stderr, "window %dx%d crop %d,%d %dx%d\n", w, h, cx, cy, cw, ch);

    XImage *img = XGetImage(dpy, win, cx, cy, cw, ch, AllPlanes, ZPixmap);
    if (!img) { fprintf(stderr, "XGetImage failed\n"); return 1; }
    uint64_t prev = hash_image(img, stride);
    XDestroyImage(img);

    double start = now();
    long frames = 1;
    long samples = 1;
    while (now() - start < duration) {
        img = XGetImage(dpy, win, cx, cy, cw, ch, AllPlanes, ZPixmap);
        if (img) {
            uint64_t cur = hash_image(img, stride);
            if (cur != prev) { frames++; prev = cur; }
            samples++;
            XDestroyImage(img);
        }
        struct timespec ts = {0, 1000000};
        nanosleep(&ts, NULL);
    }
    double elapsed = now() - start;
    printf("frames=%ld samples=%ld seconds=%.3f fps=%.3f\n",
           frames, samples, elapsed, (double)frames / elapsed);
    XCloseDisplay(dpy);
    return 0;
}
