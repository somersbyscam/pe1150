import std/math except sin, cos, tan, arcsin, arccos, arctan, arctan2, pow, exp, ln, log2, log10,
  sinh, cosh, tanh, arcsinh, arccosh, arctanh, cbrt, hypot, erf, erfc, gamma, lgamma, sincos
export math except sin, cos, tan, arcsin, arccos, arctan, arctan2, pow, exp, ln, log2, log10,
  sinh, cosh, tanh, arcsinh, arccosh, arctanh, cbrt, hypot, erf, erfc, gamma, lgamma, sincos

from core/libm import nil

func sin*(x: float32): float32 {.inline.} = libm.sinf(x)
func sin*(x: float64): float64 {.inline.} = libm.sin(x)
func cos*(x: float32): float32 {.inline.} = libm.cosf(x)
func cos*(x: float64): float64 {.inline.} = libm.cos(x)
func tan*(x: float32): float32 {.inline.} = libm.tanf(x)
func arcsin*(x: float32): float32 {.inline.} = libm.asinf(x)
func arccos*(x: float32): float32 {.inline.} = libm.acosf(x)
func arccos*(x: float64): float64 {.inline.} = libm.acos(x)
func arctan*(x: float32): float32 {.inline.} = libm.atanf(x)
func arctan2*(y, x: float32): float32 {.inline.} = libm.atan2f(y, x)
func arctan2*(y, x: float64): float64 {.inline.} = libm.atan2(y, x)
func pow*(x, y: float32): float32 {.inline.} = libm.powf(x, y)
func pow*(x, y: float64): float64 {.inline.} = libm.pow(x, y)
func exp*(x: float32): float32 {.inline.} = libm.expf(x)
func ln*(x: float32): float32 {.inline.} = libm.logf(x)
