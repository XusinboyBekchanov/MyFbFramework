/*
 * nanosvg_impl.c - single translation unit that instantiates the
 * NanoSVG single-header implementation (parser + rasterizer).
 *
 * NanoSVG sources: https://github.com/memononen/nanosvg (vendored in
 * this folder, see LICENSE.txt). Build with the fbc bundled gcc and
 * archive into lib/win-<arch>/libnanosvg.a, see Build-NanoSVG.bat in
 * the framework root.
 */
#define NANOSVG_IMPLEMENTATION
#include "nanosvg.h"
#define NANOSVGRAST_IMPLEMENTATION
#include "nanosvgrast.h"
