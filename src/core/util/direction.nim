import api

proc getDirection(T: typedesc[Direction], x: float32, z: float32): int8 {.impl: "direction_getDirection".} =
  result = if x <= 0'f32: 3 else: 1
  if not (abs(x) > abs(z)):
    result = if not (0'f32 >= z): 2 else: 0

proc getDirection(T: typedesc[Direction], x0: int32, z0: int32, x1: int32, z1: int32): int8 {.impl: "direction_getDirectionV2".} =
  let dx = x0 -% x1
  let dz = z0 -% z1
  result = if dx <= 0: 3 else: 1
  if not (abs(float32(dx)) > abs(float32(dz))):
    result = if dz > 0: 2 else: 0
