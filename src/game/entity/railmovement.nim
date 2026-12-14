import gamemath
import api

proc getPosOffs(T: typedesc[RailMovement], entity: Entity, outPos: var Vec3, pos: Vec3, offset: float32): bool {.impl: "railmovement_getPosOffs".} =
  var p = pos
  var cell = initBlockPos(p)
  let region = entity.getRegion()
  if BaseRailBlock.isRail(region, BlockPos(x: cell.x, y: cell.y -% 1, z: cell.z)):
    cell.y = cell.y -% 1
  let fb = region.getBlockAndData(cell)
  if not BaseRailBlock.isRail(int32(fb.id.value)):
    return false
  var data = fb.data
  if BaseRailBlock(Block.mBlocks[fb.id.value]).isUsesDataBit():
    data = data and 7
  p.y = float32(cell.y)
  if uint8(data - 2) < 4:
    p.y = p.y + 1.0'f32
  let ex = RailMovement.EXITS[data]
  let dx = float32(ex[1][0] - ex[0][0])
  let dz = float32(ex[1][2] - ex[0][2])
  let inv = 1.0'f32 / sqrt(dz * dz + dx * dx)
  p.x = dx * inv * offset + p.x
  p.z = inv * dz * offset + p.z
  proc floorOf(v: float32): int32 =
    let t = ftoi(v)
    if float32(t) > v: t -% 1 else: t
  var matched = false
  let fx = floorOf(p.x) -% cell.x
  let fz = floorOf(p.z) -% cell.z
  if data == 5 or data == 2:
    if fx == ex[0][0] and fz == ex[0][2]:
      p.y = p.y + float32(ex[0][1])
      matched = true
  if not matched and (data == 3 or data == 4):
    if fx == ex[1][0] and fz == ex[1][2]:
      p.y = p.y + float32(ex[1][1])
  RailMovement.getPos(entity, outPos, p)

proc getPos(T: typedesc[RailMovement], entity: Entity, outPos: var Vec3, pos: Vec3): bool {.impl: "railmovement_getPos".} =
  var p = pos
  var cell = initBlockPos(p)
  let region = entity.getRegion()
  if BaseRailBlock.isRail(region, BlockPos(x: cell.x, y: cell.y -% 1, z: cell.z)):
    cell.y = cell.y -% 1
  let fb = region.getBlockAndData(cell)
  if not BaseRailBlock.isRail(int32(fb.id.value)):
    return false
  p.y = float32(cell.y)
  var data = fb.data
  if BaseRailBlock(Block.mBlocks[fb.id.value]).isUsesDataBit():
    data = data and 7
  if uint8(data - 2) <= 3:
    p.y = float32(cell.y) + 1.0'f32
  let ex = RailMovement.EXITS[data]
  let x0 = float32(ex[0][0])
  let dxh = float32(ex[1][0] - ex[0][0])
  let z0 = float32(ex[0][2])
  let dzh = float32(ex[1][2] - ex[0][2])
  let e1 = float32(ex[0][1])
  let dy = float32(ex[1][1] - ex[0][1])
  let cx = float32(cell.x) + 0.5'f32
  let cz = float32(cell.z) + 0.5'f32
  let dxHalf = dxh * 0.5'f32
  let dzHalf = dzh * 0.5'f32
  let xc = x0 * 0.5'f32 + cx
  let zc = z0 * 0.5'f32 + cz
  let yf = float32(cell.y)
  var t: float32
  if zfEq(dxHalf, 0.0'f32):
    p.x = cx
    t = p.z - float32(cell.z)
  elif zfEq(dzHalf, 0.0'f32):
    p.z = cz
    t = p.x - float32(cell.x)
  else:
    var s = (p.z - zc) * dzHalf + (p.x - xc) * dxHalf
    s = s + s
    t = s
  p.x = dxHalf * t + xc
  p.y = ((e1 * 0.5'f32 + 0.5'f32) + yf) + t * dy
  p.z = dzHalf * t + zc
  if not (dy >= 0.0'f32):
    p.y = p.y + 1.0'f32
  if dy > 0.0'f32:
    p.y = p.y + 0.5'f32
  outPos = p
  true
