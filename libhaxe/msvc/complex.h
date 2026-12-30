/*
 * Instead of the one of MSVC, which has other types than the C standard that ctypes needs.
 * Nothing in Haxe uses complex numbers, so they only have to compile: they lose their imaginary part.
 */
#pragma once

#include <math.h>

#define _Complex

#define CMPLX(real, imaginary) (real)
#define CMPLXF(real, imaginary) (real)
#define CMPLXL(real, imaginary) (real)

#define creal(z) (z)
#define crealf(z) (z)
#define creall(z) (z)
#define cimag(z) (0.0)
#define cimagf(z) (0.0f)
#define cimagl(z) (0.0L)
#define conj(z) (z)
#define conjf(z) (z)
#define conjl(z) (z)
#define cargl(z) (0.0L)
#define cexpl(z) expl(z)
#define clogl(z) logl(z)
#define cpowl(x, y) powl(x, y)
#define csqrtl(z) sqrtl(z)
