import api, structurestypes

proc construct(self: PortalForcer, level: Level) {.impl: "portalforcer_construct".} =
  self.id = PortalForcer.PORTAL_FILE_ID
  self.level = level
  self.random.setSeed(level.getSeed())
  for i in 0 ..< 3:
    self.portalRecords[i] = initHashSetStd[PortalRecord](10)

proc force(self: PortalForcer, entity: Entity) {.impl: "portalforcer_force".} =
  if entity.getDimensionId() == DimensionId(2):
    let bp = initBlockPos(entity.getPos())
    let target = BlockPos(x: bp.x, y: bp.y - 1, z: bp.z)
    let region = entity.getRegion()
    for dz in -2'i32 .. 2'i32:
      let z = bp.z - dz
      for dx in -2'i32 .. 2'i32:
        let x = bp.x + dx
        discard region.setBlock(x, bp.y - 2, z, bid(mObsidian), 3)
        discard region.setBlock(x, bp.y - 1, z, BlockID.AIR, 3)
        discard region.setBlock(x, bp.y, z, BlockID.AIR, 3)
        discard region.setBlock(x, bp.y + 1, z, BlockID.AIR, 3)
    let at = initVec3(target)
    let rot = entity.getRotation()
    entity.moveTo(at, Vec2(x: 0.0'f32, y: rot.y))
    entity.velocity = Vec3.ZERO
    return
  let dim = entity.getDimensionId()
  let bp = initBlockPos(entity.getPos())
  var target = BlockPos.ZERO
  var best = -1.0'f32
  for rec in self.portalRecords[ord(dim)]:
    let count = int32(rec.span)
    if count > 0:
      let xa = int32(rec.xa)
      let za = int32(rec.za)
      var ox = 0'i32
      var oz = 0'i32
      for i in 0'i32 ..< count:
        let dx = (ox -% bp.x) +% rec.pos.x
        var adx = (bp.x -% ox) -% rec.pos.x
        if dx >= 0:
          adx = dx
        let dz = (oz -% bp.z) +% rec.pos.z
        var adz = (bp.z -% oz) -% rec.pos.z
        if dz >= 0:
          adz = dz
        if adx <= 0x80 and adz <= 0x80:
          let fx = float32(dx)
          let fy = float32(rec.pos.y -% bp.y)
          let fz = float32(dz)
          let d = (fy * fy + fx * fx) + fz * fz
          if not (best >= 0.0'f32) or not (d >= best):
            target = BlockPos(x: rec.pos.x +% ox, y: rec.pos.y, z: rec.pos.z +% oz)
            best = d
        oz = oz +% za
        ox = ox +% xa
  if best >= 0.0'f32:
    self.travelPortal(entity, target, entity.getDimensionId())
    return
  let rec = self.createPortal(entity, 16)
  var near = initBlockPos(entity.getPos())
  let count = int32(rec.span)
  if count > 0:
    var x = rec.pos.x
    let y = rec.pos.y
    var z = rec.pos.z
    let za = int32(rec.za)
    let xa = int32(rec.xa)
    let half = 0.5'f32
    var dy2 = (float32(y) + half) - entity.pos.y
    dy2 = dy2 * dy2
    let offZ = half - entity.pos.z
    let offX = half - entity.pos.x
    var nearest = -1.0'f32
    for i in 0'i32 ..< count:
      var fx = float32(x) + offX
      var fz = float32(z) + offZ
      fx = fx * fx + dy2
      fz = fz * fz + fx
      if not (nearest >= 0.0'f32) or not (fz >= nearest):
        near = BlockPos(x: x, y: y, z: z)
        nearest = fz
      z = z +% za
      x = x +% xa
  target = near
  self.travelPortal(entity, target, entity.getDimensionId())

proc findPortal(self: PortalForcer, dimension: DimensionId, pos: BlockPos, radius: int32, outPos: var BlockPos): bool {.impl: "portalforcer_findPortal".} =
  outPos = BlockPos.ZERO
  var best = -1.0'f32
  for rec in self.portalRecords[ord(dimension)]:
    let count = int32(rec.span)
    if count > 0:
      let za = int32(rec.za)
      let xa = int32(rec.xa)
      var ox = 0'i32
      var oz = 0'i32
      for i in 0'i32 ..< count:
        let dx = (rec.pos.x -% pos.x) +% ox
        var adx = (pos.x -% rec.pos.x) -% ox
        if dx >= 0:
          adx = dx
        let dz = (rec.pos.z -% pos.z) +% oz
        var adz = (pos.z -% rec.pos.z) -% oz
        if dz >= 0:
          adz = dz
        if adx <= radius and adz <= radius:
          let fx = float32(dx)
          let fy = float32(rec.pos.y -% pos.y)
          let fz = float32(dz)
          let d = (fy * fy + fx * fx) + fz * fz
          if not (best >= 0.0'f32) or not (d >= best):
            outPos = BlockPos(x: rec.pos.x +% ox, y: rec.pos.y, z: rec.pos.z +% oz)
            best = d
        ox = ox +% xa
        oz = oz +% za
  best >= 0.0'f32

proc travelPortal(self: PortalForcer, entity: Entity, pos: BlockPos, dimension: DimensionId) {.impl: "portalforcer_travelPortal".} =
  let v = initVec3(pos)
  let half = 0.5'f32
  let target = Vec3(x: v.x + half, y: v.y + half, z: half + v.z)
  let region = entity.getRegion()
  let entrance = entity.getPortalEntranceAxis()
  let blk = region.getBlockAndData(pos)
  let axis = cast[int32](PortalBlock.getAxis(int32(blk.data)))
  if axis != entrance and entrance != 0 and axis != 0:
    let turn = if dimension == DimensionId(0): 90.0'f32 else: -90.0'f32
    entity.setRot(Vec2(x: entity.rot.x, y: entity.rot.y + turn))
  entity.fallDistance = 0.0'f32
  entity.moveTo(target, entity.rot)

proc floorInt(v: float32): int32 {.inline.} =
  let t = ftoi(v)
  if float32(t) > v: t -% 1 else: t

proc lowestEmpty(region: BlockSource, x: int32, top: int32, z: int32): int32 =
  result = top
  while result > 0 and region.isEmptyBlock(x, result - 1, z):
    dec result

proc columnFree(region: BlockSource, x: int32, y: int32, z: int32): bool =
  if not region.getMaterial(x, y - 1, z).isSolid():
    return false
  for dy in 0'i32 .. 3'i32:
    discard region.getMaterial(x, y + dy, z)
    if not region.isEmptyBlock(x, y + dy, z):
      return false
  true

proc createPortal(self: PortalForcer, entity: Entity, radius: int32): PortalRecord {.impl: "portalforcer_createPortal".} =
  var bestX = floorInt(entity.pos.x)
  var bestY = floorInt(entity.pos.y)
  let ez = floorInt(entity.pos.z)
  var bestZ = ez
  let r = self.random.genrand_int32()
  let region = entity.getRegion()
  let dimension = entity.getRegion().getDimensionConst()
  let x0 = bestX -% radius
  let x1 = bestX +% radius
  var best = -1.0'f32
  var bestDir = 0'i32
  let half = 0.5'f32
  if x0 <= x1:
    let rdir = cast[int32](r and 3'u32)
    let z0 = ez -% radius
    let z1 = ez +% radius
    var x = x0
    while true:
      if z0 <= z1:
        var dx2 = (float32(x) + half) - entity.pos.x
        dx2 = dx2 * dx2
        var z = z0
        while true:
          var dxz = (float32(z) + half) - entity.pos.z
          dxz = dxz * dxz + dx2
          var y = int32(dimension.height)
          while y > 0:
            dec y
            if not region.isEmptyBlock(x, y, z):
              continue
            y = lowestEmpty(region, x, y, z)
            let fy = float32(y) + half
            block dirs:
              for d in rdir ..< (rdir or 4):
                var a = 1 - d mod 2
                var b = d mod 2
                if d mod 4 > 1:
                  a = -a
                  b = -b
                for i in 0'i32 .. 2'i32:
                  var xx = (x - b) + i * a
                  var zz = (z - a) - i * b
                  for j in 0'i32 .. 3'i32:
                    if not columnFree(region, xx, y, zz):
                      break dirs
                    zz += a
                    xx += b
                var dist = fy - entity.pos.y
                dist = dist * dist + dxz
                if not (best >= 0.0'f32) or not (dist >= best):
                  bestDir = d mod 4
                  bestZ = z
                  bestY = y
                  bestX = x
                  best = dist
          if z >= z1:
            break
          inc z
      if x >= x1:
        break
      inc x
    if not (best >= 0.0'f32):
      x = x0
      while true:
        if z0 <= z1:
          var dx2 = (float32(x) + half) - entity.pos.x
          dx2 = dx2 * dx2
          var z = z0
          while true:
            var dxz = (float32(z) + half) - entity.pos.z
            dxz = dxz * dxz + dx2
            var y = int32(dimension.height)
            while y > 0:
              dec y
              if not region.isEmptyBlock(x, y, z):
                continue
              y = lowestEmpty(region, x, y, z)
              let fy = float32(y) + half
              block dirs:
                for d in rdir .. rdir + 1:
                  let b = d mod 2
                  let a = 1 - b
                  var xx = x - b
                  var zz = z - a
                  for j in 0'i32 .. 3'i32:
                    if not columnFree(region, xx, y, zz):
                      break dirs
                    zz += a
                    xx += b
                  var dist = fy - entity.pos.y
                  dist = dist * dist + dxz
                  if not (best >= 0.0'f32) or not (dist >= best):
                    bestDir = b
                    bestZ = z
                    bestY = y
                    bestX = x
                    best = dist
            if z >= z1:
              break
            inc z
        if x >= x1:
          break
        inc x
  let odd = bestDir mod 2
  var s = odd
  var t = 1 - odd
  if bestDir mod 4 > 1:
    s = -s
    t = -t
  if not (best >= 0.0'f32):
    bestY = min(max(bestY, 70), int32(dimension.height) - 10)
    let y = bestY
    var xc = bestX -% t
    var zc = bestZ
    for k in 0 ..< 3:
      discard region.setBlock(xc, y -% 1, s +% zc, bid(mObsidian), 3)
      discard region.setBlock(xc, y, s +% zc, BlockID.AIR, 3)
      discard region.setBlock(xc, y +% 1, s +% zc, BlockID.AIR, 3)
      discard region.setBlock(xc, y +% 2, s +% zc, BlockID.AIR, 3)
      discard region.setBlock(s +% xc, y -% 1, (s +% t) +% zc, bid(mObsidian), 3)
      discard region.setBlock(s +% xc, y, (s +% t) +% zc, BlockID.AIR, 3)
      discard region.setBlock(s +% xc, y +% 1, (s +% t) +% zc, BlockID.AIR, 3)
      discard region.setBlock(s +% xc, y +% 2, (s +% t) +% zc, BlockID.AIR, 3)
      xc = xc +% t
      zc = zc -% s
    var z = bestZ -% 2 *% s
    var x = bestX -% 2 *% t
    for m in 0'i32 .. 4'i32:
      if (m or 4) == 4:
        if region.getBlockID(x, y -% 1, z) == BlockID.AIR:
          discard region.setBlock(x, y -% 1, z, bid(mNetherrack), 3)
        if region.getBlockID(s +% x, y -% 1, t +% z) == BlockID.AIR:
          discard region.setBlock(s +% x, y -% 1, t +% z, bid(mNetherrack), 3)
      else:
        if region.getBlockID(x -% s, y -% 1, z -% t) == BlockID.AIR:
          discard region.setBlock(x -% s, y -% 1, z -% t, bid(mNetherrack), 3)
        if region.getBlockID(x, y -% 1, z) == BlockID.AIR:
          discard region.setBlock(x, y -% 1, z, bid(mNetherrack), 3)
        if region.getBlockID(s +% x, y -% 1, t +% z) == BlockID.AIR:
          discard region.setBlock(s +% x, y -% 1, t +% z, bid(mNetherrack), 3)
        if region.getBlockID(2 *% s +% x, y -% 1, 2 *% t +% z) == BlockID.AIR:
          discard region.setBlock(2 *% s +% x, y -% 1, 2 *% t +% z, bid(mNetherrack), 3)
      z = z +% s
      x = x +% t
  let y = bestY
  let data = if odd == 0: 2'u8 else: 1'u8
  for n in 0 ..< 4:
    for i in 0'i32 .. 3'i32:
      let xx = (i -% 1) *% s +% bestX
      let zz = (i -% 1) *% t +% bestZ
      if i == 0 or i == 3:
        for dy in -1'i32 .. 3'i32:
          discard region.setBlockAndData(xx, y +% dy, zz, bid(mObsidian), 0'u8, 2)
      else:
        discard region.setBlockAndData(xx, y -% 1, zz, bid(mObsidian), 0'u8, 2)
        discard region.setBlockAndData(xx, y, zz, bid(mPortal), data, 2)
        discard region.setBlockAndData(xx, y +% 1, zz, bid(mPortal), data, 2)
        discard region.setBlockAndData(xx, y +% 2, zz, bid(mPortal), data, 2)
        discard region.setBlockAndData(xx, y +% 3, zz, bid(mObsidian), 0'u8, 2)
    for i in -1'i32 .. 2'i32:
      for dy in -1'i32 .. 3'i32:
        region.updateNeighborsAt(BlockPos(x: bestX +% i *% s, y: y +% dy, z: bestZ +% i *% t))
  self.addPortalRecord(region, bestX, bestY, bestZ, abs(s), abs(t))

proc addPortalRecord(self: PortalForcer, region: BlockSource, x: int32, y: int32, z: int32, xSpan: int32, zSpan: int32): PortalRecord {.impl: "portalforcer_addPortalRecord".} =
  let portal = bid(mPortal)
  var py = y
  while region.getBlockID(x, py - 1, z) == portal:
    dec py
  var px = x
  var pz = z
  while region.getBlockID(px - xSpan, py, pz - zSpan) == portal:
    px -= xSpan
    pz -= zSpan
  var span = 1'i32
  while region.getBlockID(px + span * xSpan, py, pz + span * zSpan) == portal:
    inc span
  self.dirty = true
  let dim = ord(region.getDimensionId())
  let rec = initPortalRecord(BlockPos(x: px, y: py, z: pz), span, xSpan, zSpan)
  self.portalRecords[dim].incl(rec)
  self.portalRecords[dim].nodeKey(self.portalRecords[dim].findNode(rec))

proc removePortalRecord(self: PortalForcer, region: BlockSource, pos: BlockPos) {.impl: "portalforcer_removePortalRecord".} =
  let dim = ord(region.getDimensionId())
  let node = self.portalRecords[dim].findNode(initPortalRecord(pos))
  if node == 0:
    discard region.getDimensionId()
    return
  discard region.getDimensionId()
  discard region.getDimensionId()
  discard self.portalRecords[dim].delNode(node)
  self.dirty = true

proc printPortalRecords(self: PortalForcer, dimension: int32) {.impl: "portalforcer_printPortalRecords".} =
  discard

proc load(self: PortalForcer, tag: CompoundTag) {.impl: "portalforcer_load".} =
  for i in 0 ..< 3:
    self.portalRecords[i].clear()
  let list = tag.getList("PortalRecords")
  if list.isNil:
    return
  var i = 0'i32
  while i < list.size():
    let entry = list.get(i)
    if entry.getId() == tagCompound:
      let rec = CompoundTag(entry)
      let dim = rec.getInt("DimId")
      let x = rec.getInt("TpX")
      let y = rec.getInt("TpY")
      let z = rec.getInt("TpZ")
      let span = int32(rec.getByte("Span"))
      let xa = int32(rec.getByte("Xa"))
      let za = int32(rec.getByte("Za"))
      self.portalRecords[dim].incl(initPortalRecord(BlockPos(x: x, y: y, z: z), span, xa, za))
    inc i

proc save(self: PortalForcer, tag: CompoundTag) {.impl: "portalforcer_save".} =
  if self.level.isClientSide():
    return
  let list = newListTag()
  for dim in 0'i32 .. 2'i32:
    for rec in self.portalRecords[dim]:
      let entry = newCompoundTag()
      entry.putInt("DimId", dim)
      entry.putInt("TpX", rec.pos.x)
      entry.putInt("TpY", rec.pos.y)
      entry.putInt("TpZ", rec.pos.z)
      entry.putByte("Span", cast[uint8](rec.span))
      entry.putByte("Xa", cast[uint8](rec.xa))
      entry.putByte("Za", cast[uint8](rec.za))
      list.add(entry)
  tag.put("PortalRecords", list)

proc destruct(self: PortalForcer) {.impl: "portalforcer_destruct".} =
  discard
