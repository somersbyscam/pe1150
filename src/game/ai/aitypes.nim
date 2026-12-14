import api
import gamemath

func ifloor*(f: float32): int32 {.inline.} =
  let i = ftoi(f)
  if f < float32(i): i -% 1 else: i

const aiPi* = 3.1415927410125732'f32

const aiRadDeg* = 57.2957763671875'f32

proc wrapDegrees*(x: float32): float32 {.raises: [].} =
  var f = x mod 360.0'f32
  f = if f < 180.0'f32: f else: -360.0'f32 + f
  if f < -180.0'f32: 360.0'f32 + f else: f

func clampSym*(v, lim: float32): float32 {.inline.} =
  maxss(-lim, minss(v, lim))

template nextIntBound*(rng: var Random, n: untyped): int32 =
  cast[int32](rng.genrand_int32() mod uint32(n))

template nextFloat01*(rng: var Random): float32 =
  float32(float64(rng.genrand_int32()) * 2.3283064365386963e-10)

func ftrunc*(f: float32): int32 {.inline.} =
  if f != f or f >= 2147483648.0'f32 or f < -2147483648.0'f32: int32.low else: ftoi(f)

proc distKey(mob, e: Entity): float32 {.inline, raises: [].} =
  let dx = mob.pos.x - e.pos.x
  let dy = mob.pos.y - e.pos.y
  let dz = mob.pos.z - e.pos.z
  dz * dz + dx * dx + dy * dy

proc sortByDistance*(list: var seq[Unowned[Entity]], mob: Entity) {.raises: [].} =
  stdSort(list, proc (x, y: Unowned[Entity]): bool {.closure, raises: [].} = not (distKey(mob, x) >= distKey(mob, y)))

proc nextRepath*(r: uint32, distSq: float32): int32 {.inline, raises: [].} =
  result = int32(r mod 7'u32) + 4
  if not (distSq > 1024.0'f32):
    if 256.0'f32 < distSq:
      result = int32(r mod 7'u32) + 9
  else:
    result = int32(r mod 7'u32) + 14
