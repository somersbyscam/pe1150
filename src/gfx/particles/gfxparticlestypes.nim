import api

func f2i*(f: float32): int32 =
  if f >= -2147483648.0'f32 and f < 2147483648.0'f32: ftoi(f) else: low(int32)

proc nextFloat01*(r: var Random): float32 {.inline.} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

func vec3*(x, y, z: float32): Vec3 {.inline.} = Vec3(x: x, y: y, z: z)

func d2i*(f: float64): int32 =
  if f >= -2147483648.0 and f < 2147483648.0: int32(f) else: low(int32)

func sat*(f: float32): float32 {.inline.} =
  minss(maxss(0'f32, f), 1'f32)

func argbColor*(data: int32): Color {.inline.} =
  let d = cast[uint32](data)
  Color(
    r: float32(int32((d shr 16) and 0xff)) * 0.003921568859368563'f32,
    g: float32(int32((d shr 8) and 0xff)) * 0.003921568859368563'f32,
    b: float32(int32(d and 0xff)) * 0.003921568859368563'f32,
    a: float32(int32(d shr 24)) * 0.003921568859368563'f32)
