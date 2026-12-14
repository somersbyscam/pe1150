import api
import aitypes

proc construct(self: var PathFinder, region: BlockSource, b0: bool, b1: bool, b2: bool, b3: bool, b4: bool) {.impl: "pathfinder_construct".} =
  self.region = region
  construct(self.openSet)
  self.nodes = initHashMap[BlockPos, Node]()
  self.unkb0 = b0
  self.unkb1 = b1
  self.unkb2 = b2
  self.unkb3 = b3
  self.unkb4 = b4

proc destruct(self: var PathFinder) {.impl: "pathfinder_destruct".} =
  self.nodes.clear()
  destruct(self.openSet)

proc findPath(self: var PathFinder, entity: Entity, target: Entity, maxDist: float32): Path {.impl: "pathfinder_findPath".} =
  self.findPath(entity, target.pos.x, target.aabb.min.y, target.pos.z, maxDist)

proc findPath(self: var PathFinder, entity: Entity, x: float32, y: float32, z: float32, maxDist: float32): Path {.impl: "pathfinder_findPathV2".} =
  self.openSet.clear()
  self.nodes.clear()
  if entity.isSwimmer():
    let start = self.getNode(ifloor(entity.aabb.min.x), ifloor(entity.aabb.min.y + 0.5'f32), ifloor(entity.aabb.min.z))
    let ty = y + 0.5'f32
    let half = 0.5'f32 * entity.width
    let goal = self.getNode(ifloor(x - half), ifloor(ty), ifloor(z - half))
    let w = entity.width + 1.0'f32
    var size = initNode(initBlockPos(Vec3(x: w, y: 1.0'f32 + entity.height, z: w)))
    return self.findPath(entity, start, goal, addr size, maxDist)
  let savedB2 = self.unkb2
  var sy: int32
  if not self.unkb3 or not entity.isInWater():
    sy = ftoi(entity.aabb.min.y)
  else:
    sy = ftoi(entity.aabb.min.y)
    let fx = ifloor(entity.pos.x)
    let fz = ifloor(entity.pos.z)
    while self.region.getMaterial(fx, sy, fz).isType(MaterialType(5)):
      inc sy
    self.unkb2 = false
  var startPos = BlockPos(x: ifloor(entity.pos.x), y: sy, z: ifloor(entity.pos.z))
  let startIn = startPos
  if not self.findNearestPathableNeighbor(startPos, entity, startIn):
    return nil
  let start = self.getNode(startPos.x, startPos.y, startPos.z)
  var half = entity.width * 0.5'f32
  let tx = ifloor(x - half)
  let yi = ftoi(y)
  let ty = ifloor(y)
  let tz = ifloor(z - half)
  var goal: ptr Node = nil
  block pick:
    if self.region.getBlockID(tx, ty - 1, tz).value == 0 and not entity.canFly():
      half = entity.width * 0.5'f32
      let x2 = ifloor(x + half)
      let z2 = ifloor(half + z)
      if tx <= x2 and tz <= z2:
        var xx = tx
        while true:
          var zz = tz
          while true:
            if self.region.getBlockID(xx, ty - 1, zz).value != 0:
              goal = self.getNode(xx, ty, zz)
              break
            let more = zz < z2
            inc zz
            if not more: break
          let more = xx < x2
          inc xx
          if not more: break
        if goal != nil:
          break pick
      var yy = yi + 1 + (if not (float32(yi) > y): 0'i32 else: -1'i32)
      while true:
        let id = self.region.getBlockID(tx, yy - 2, tz)
        dec yy
        if yy < 1: break
        if id.value != 0: break
      goal = self.getNode(tx, yy, tz)
    else:
      goal = self.getNode(tx, ty, tz)
  let w = entity.width + 1.0'f32
  var size = initNode(initBlockPos(Vec3(x: w, y: 1.0'f32 + entity.height, z: w)))
  result = self.findPath(entity, start, goal, addr size, maxDist)
  self.unkb2 = savedB2

proc findPath(self: var PathFinder, entity: Entity, x: int32, y: int32, z: int32, maxDist: float32): Path {.impl: "pathfinder_findPathV3".} =
  self.findPath(entity, float32(x) + 0.5'f32, float32(y) + 0.05'f32, float32(z) + 0.5'f32, maxDist)

proc findNearestPathableNeighbor(self: var PathFinder, outPos: var BlockPos, entity: Entity, pos: BlockPos): bool {.impl: "pathfinder_findNearestPathableNeighbor".} =
  let p = pos
  outPos = p
  if self.classifyNode(entity, p, self.region.getBlockID(p), p) == 1:
    return true
  let ex = entity.pos.x
  let ey = entity.pos.y
  let ez = entity.pos.z
  var best = 3.4028235e38'f32
  result = false
  template tryAt(dx, dz: int32, cx, cz: float32) =
    block:
      let np = BlockPos(x: p.x + dx, y: p.y, z: p.z + dz)
      if self.classifyNode(entity, p, self.region.getBlockID(np), np) == 1:
        let fx = (cx - ex) + float32(p.x)
        let fz = (cz - ez) + float32(p.z)
        let d = fz * fz + fx * fx + (float32(p.y) - ey) * (float32(p.y) - ey)
        if not (d >= best):
          outPos.x = p.x + dx
          outPos.z = p.z + dz
          result = true
          best = d
  tryAt(0, -1, 0.5'f32, -0.5'f32)
  tryAt(0, 1, 0.5'f32, 1.5'f32)
  tryAt(1, 0, 1.5'f32, 0.5'f32)
  tryAt(-1, 0, -0.5'f32, 0.5'f32)

proc getNode(self: var PathFinder, x: int32, y: int32, z: int32): ptr Node {.impl: "pathfinder_getNode".} =
  let key = BlockPos(x: x, y: y, z: z)
  result = self.nodes.getPtr(key)
  if result.isNil:
    var n: Node
    construct(n, key)
    self.nodes[key] = n
    result = self.nodes.getPtr(key)

proc findPath(self: var PathFinder, entity: Entity, start: ptr Node, goal: ptr Node, size: ptr Node, maxDist: float32): Path {.impl: "pathfinder_findPathV4".} =
  start.unk10 = 0
  let d0 = start[].distanceTo(goal)
  start.unk14 = d0
  start.unk18 = d0
  self.openSet.clear()
  self.openSet.insert(start)
  if self.openSet.isEmpty():
    return nil
  var iterations = 0
  var closest = start
  while true:
    let cur = self.openSet.pop()
    if cur[].equals(goal):
      return self.reconstructPath(start, goal)
    if not (cur[].distanceTo(goal) >= closest[].distanceTo(goal)):
      closest = cur
    cur.closed = true
    let n = self.getNeighbors(entity, cur, size, goal, maxDist)
    for i in 0 ..< n:
      let nb = self.neighbors[i]
      let g = cur.unk10
      let step = cur[].distanceTo(nb)
      if not nb[].inOpenSet() or not (g + step >= nb.unk10):
        nb.unk1c = cur
        nb.unk10 = g + step
        nb.unk14 = nb[].distanceTo(goal)
        if not nb[].inOpenSet():
          nb.unk18 = nb.unk14 + nb.unk10
          self.openSet.insert(nb)
        else:
          self.openSet.changeCost(nb, nb.unk14 + nb.unk10)
    inc iterations
    let empty = self.openSet.isEmpty()
    if not (iterations < 200 and not empty):
      break
  if closest != start:
    return self.reconstructPath(start, closest)
  nil

proc reconstructPath(self: var PathFinder, start: ptr Node, goal: ptr Node): Path {.impl: "pathfinder_reconstructPath".} =
  var count = 0
  var n = goal
  while true:
    n = n.unk1c
    inc count
    if n == nil: break
  var nodes = newSeq[ptr Node](count)
  n = goal
  var i = count - 1
  while n != nil:
    nodes[i] = n
    n = n.unk1c
    dec i
  newPath(nodes)

proc getNeighbors(self: var PathFinder, entity: Entity, pos: ptr Node, size: ptr Node, target: ptr Node, maxDist: float32): int32 {.impl: "pathfinder_getNeighbors".} =
  result = 0
  if not entity.isSwimmer():
    let above = BlockPos(x: pos.pos.x, y: pos.pos.y + 1, z: pos.pos.z)
    let jump = int32(self.isFree(entity, pos.pos, above, size) == 1)
    let a = self.getNode(entity, pos.pos, pos.pos.x, pos.pos.y, pos.pos.z + 1, size, jump)
    let b = self.getNode(entity, pos.pos, pos.pos.x - 1, pos.pos.y, pos.pos.z, size, jump)
    let c = self.getNode(entity, pos.pos, pos.pos.x + 1, pos.pos.y, pos.pos.z, size, jump)
    let d = self.getNode(entity, pos.pos, pos.pos.x, pos.pos.y, pos.pos.z - 1, size, jump)
    for n in [a, b, c, d]:
      if n != nil and not n.closed and not (n[].distanceTo(target) >= maxDist):
        self.neighbors[result] = n
        inc result
  else:

    for face in [1'i8, 0, 2, 3, 4, 5]:
      let fx: float32 = if face == 4: -1.0'f32 elif face == 5: 1.0'f32 else: 0.0'f32
      let fy: float32 = if face == 0: -1.0'f32 elif face == 1: 1.0'f32 else: 0.0'f32
      let fz: float32 = if face == 2: -1.0'f32 elif face == 3: 1.0'f32 else: 0.0'f32
      let x = fx + float32(pos.pos.x)
      let y = fy + float32(pos.pos.y)
      let z = float32(pos.pos.z) + fz
      if self.isFree(entity, x, y, z):
        let n = self.getNode(ftoi(x), ftoi(y), ftoi(z))
        if n != nil and not n.closed and not (n[].distanceTo(target) >= maxDist):
          self.neighbors[result] = n
          inc result

proc isFree(self: var PathFinder, entity: Entity, lastPos: BlockPos, pos: BlockPos, size: ptr Node): int32 {.impl: "pathfinder_isFree".} =
  var flag = false
  var x = pos.x
  while x < size.pos.x + pos.x:
    var y = pos.y
    while y < size.pos.y + pos.y:
      var z = pos.z
      while z < size.pos.z + pos.z:
        let id = self.region.getBlockID(x, y, z)
        let blk = Block.mBlocks[id.value]
        var b = true
        if not blk.hasProperty(BlockProperty(0x10000)):
          if not (not self.unkb2 and blk.getMaterial().isType(MaterialType(5))):
            b = flag
        if entity.isFireImmune():
          if blk.isType(Block.mMagmaBlock):
            b = true
        if not self.unkb4:
          if blk.getMaterial().isType(MaterialType(0x19)):
            b = true
        flag = b
        let c = self.classifyNode(entity, lastPos, id, BlockPos(x: x, y: y, z: z))
        if c != 1:
          return c
        inc z
      inc y
    inc x
  int32(flag) + 1

proc getNode(self: var PathFinder, entity: Entity, lastPos: BlockPos, x: int32, y: int32, z: int32, size: ptr Node, jumpSize: int32): ptr Node {.impl: "pathfinder_getNodeV2".} =
  let r = self.isFree(entity, lastPos, BlockPos(x: x, y: y, z: z), size)
  if r == 2:
    return self.getNode(x, y, z)
  var node: ptr Node = nil
  if r == 1:
    node = self.getNode(x, y, z)
  var yy = y
  if (r and -2'i32) != -4'i32 and jumpSize > 0 and node == nil:
    yy = jumpSize + y
    if self.isFree(entity, lastPos, BlockPos(x: x, y: yy, z: z), size) != 1:
      return nil
    node = self.getNode(x, yy, z)
  if node == nil:
    return nil
  var drops = 0
  var cy = yy
  while true:
    if cy <= 0:
      return node
    dec cy
    let f = self.isFree(entity, lastPos, BlockPos(x: x, y: cy, z: z), size)
    if f == -1 and self.unkb2:
      return nil
    let fireImmune = entity.isFireImmune()
    if f == -5 and not fireImmune:
      return nil
    if f != 1:
      if f == -2:
        return nil
      return node
    if entity.canFly():
      return node
    if drops > 2:
      return nil
    inc drops
    if yy < 2:
      continue
    node = self.getNode(x, cy, z)
    yy = cy

proc getWaterNode(self: var PathFinder, entity: Entity, x: float32, y: float32, z: float32): ptr Node {.impl: "pathfinder_getWaterNode".} =
  if self.isFree(entity, x, y, z): self.getNode(ftoi(x), ftoi(y), ftoi(z))
  else: nil

proc isFree(self: var PathFinder, entity: Entity, x: float32, y: float32, z: float32): bool {.impl: "pathfinder_isFreeV2".} =
  let x0 = ftoi(x)
  let y0 = ftoi(y)
  let z0 = ftoi(z)
  var xx = x0
  while xx < ifloor(entity.width + 1.0'f32) +% x0:
    var yy = y0
    while yy < ifloor(entity.height + 1.0'f32) +% y0:
      var zz = z0
      while zz < ifloor(entity.width + 1.0'f32) +% z0:
        let bp = initBlockPos(Vec3(x: float32(xx), y: float32(yy), z: float32(zz)))
        if not entity.getRegion().getMaterial(bp).isType(MaterialType(5)):
          return false
        inc zz
      inc yy
    inc xx
  true

proc classifyNode(self: var PathFinder, entity: Entity, lastPos: BlockPos, pos: BlockPos): int32 {.impl: "pathfinder_classifyNode".} =
  self.classifyNode(entity, lastPos, self.region.getBlockID(pos), pos)

proc classifyNode(self: var PathFinder, entity: Entity, lastPos: BlockPos, id: BlockID, pos: BlockPos): int32 {.impl: "pathfinder_classifyNodeV2".} =
  if id.value == 0:
    return 1
  let blk = Block.mBlocks[id.value]
  if blk.getMaterial().isType(MaterialType(5)):
    return -1
  if blk.isType(Block.mMagmaBlock):
    return -5
  if self.unkb4 and blk.getMaterial().isType(MaterialType(0x19)):
    return 0
  if self.unkb1 and Village.isVillageDoor(blk):
    return 1
  if not self.unkb0 and blk.hasProperty(BlockProperty(0x400)):
    return 0
  if lastPos.x != pos.x or lastPos.y != pos.y or lastPos.z != pos.z:
    let lastId = self.region.getBlockID(lastPos)
    if lastId.value != 0:
      let lastBlk = Block.mBlocks[lastId.value]
      if lastBlk.hasProperty(BlockProperty(0x400)) and
          not (self.unkb1 and Village.isVillageDoor(lastBlk)) and
          not lastBlk.checkIsPathable(entity, pos, lastPos):
        return 0
  if blk.checkIsPathable(entity, lastPos, pos):
    return 1
  if blk.hasProperty(BlockProperty(0x80)):
    return -3
  if blk.hasProperty(BlockProperty(0x10)):
    let region = entity.getRegion()
    let state = Block.mFenceGateOak.getBlockState(BlockStateBlockStates(0x1a))
    return int32(state.getBool(region.getData(pos))) * 4 - 3
  if blk.hasProperty(BlockProperty(0x4000)):
    return -4
  if blk.getMaterial().isType(MaterialType(6)):
    return -2
  0
