import gamemath
import api
import game/worldgen/worldgentypes

proc apply(self: var LargeCaveFeature, blocks: var BlockVolume, chunk: LevelChunk, dimension: Dimension, random: var Random) {.impl: "largecavefeature_apply".} =
  random.setSeed(dimension.getBiomes().getLocal().seed)
  let a = random.genrand_int32() shr 1 or 1
  let b = random.genrand_int32() shr 1 or 1
  let pos = chunk.getPosition()
  var x = pos.x - 8
  while true:
    var z = pos.z - 8
    while true:
      random.setSeed((cast[uint32](z) * b + cast[uint32](x) * a) xor dimension.getBiomes().getLocal().seed)
      discard self.addFeature(blocks, chunk, dimension, random, x, z)
      let more = z < pos.z + 8
      z = z + 1
      if not more: break
    let more = x < pos.x + 8
    x = x + 1
    if not more: break

proc addFeature(self: var LargeCaveFeature, blocks: var BlockVolume, chunk: LevelChunk, dimension: Dimension, random: var Random, a4: int32, a5: int32): uint32 {.impl: "largecavefeature_addFeature".} =
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  let r3 = random.genrand_int32()
  let count = r3 mod (r2 mod (r1 mod 40 + 1) + 1)
  let r4 = random.genrand_int32()
  if count == 0 or r4 mod 15 != 0:
    return
  let pi = Math.PI
  for i in 0 ..< int(count):
    let ra = random.genrand_int32()
    let rb = random.genrand_int32()
    let rc = random.genrand_int32()
    let rd = random.genrand_int32()
    let origin = Vec3(
      x: float32(cast[int32]((rd and 0xf) or cast[uint32](a4 shl 4))),
      y: float32(cast[int32](rc mod (rb mod 0x78 + 8))),
      z: float32(cast[int32]((ra and 0xf) or cast[uint32](a5 shl 4))))
    var tunnels = 1'i32
    if (random.genrand_int32() and 3) == 0:
      let w = random.nextFloat() * 6.0'f32 + 1.0'f32
      self.addTunnel(blocks, random, chunk, origin, w, 0.0'f32, 0.0'f32, -1, -1, 0.5'f32)
      tunnels = cast[int32](random.genrand_int32() and 3) + 1
    for j in 0 ..< tunnels:
      let g1 = random.nextFloat()
      let g2 = random.nextFloat()
      let g3 = random.nextFloat()
      let g4 = random.nextFloat()
      self.addTunnel(blocks, random, chunk, origin, (g4 + g3) + g3, g1 * (pi + pi),
        (g2 + -0.5'f32) * 0.25'f32, 0, 0, 1.0'f32)

proc addRoom(self: var LargeCaveFeature, blocks: var BlockVolume, random: var Random, chunk: LevelChunk, vec: Vec3) {.impl: "largecavefeature_addRoom".} =
  let w = random.nextFloat() * 6.0'f32 + 1.0'f32
  self.addTunnel(blocks, random, chunk, vec, w, 0.0'f32, 0.0'f32, -1, -1, 0.5'f32)

proc addTunnel(self: var LargeCaveFeature, blocks: var BlockVolume, random: var Random, chunk: LevelChunk, vec: Vec3, f: float32, f2: float32, f3: float32, a7: int32, a8: int32, f4: float32) {.impl: "largecavefeature_addTunnel".} =
  let cpos = chunk.getPosition()
  let cx16 = cpos.x * 16
  let cz16 = cpos.z * 16
  let cx = float32((cpos.x shl 4) or 8)
  let cz = float32((cpos.z shl 4) or 8)
  var x = vec.x
  var y = vec.y
  var z = vec.z
  var rng: Random
  rng.setSeed(random.genrand_int32() shr 1)
  var dist = a8
  if dist < 1:
    dist = 0x70 - cast[int32](rng.genrand_int32() mod 0x1c)
  var step = a7
  if a7 == -1:
    step = dist div 2
  var split = 0'u32
  if cast[uint32](dist + 1) > 2:
    split = rng.genrand_int32() mod cast[uint32](dist div 2)
  let steep = rng.genrand_int32() mod 6 == 0
  if step >= dist:
    return
  split = split + cast[uint32](dist div 4)
  let limit = (18.0'f32 + f) * (18.0'f32 + f)
  let xLo = cx + -16.0'f32
  let zLo = -16.0'f32 + cz
  let xHi = cx + 16.0'f32
  let zHi = 16.0'f32 + cz
  let pi = Math.PI
  let pitchKeep = if steep: 0.9200000166893005'f32 else: 0.699999988079071'f32
  var yaw = f2
  var pitch = f3
  var yawDelta = 0.0'f32
  var pitchDelta = 0.0'f32
  let arr = volBlocks(blocks)
  let nib = volData(blocks)
  let depth = blocks.depth
  let height = blocks.height
  let flowing = Block.mFlowingWater.blockId.value
  let still = Block.mStillWater.blockId.value
  let grass = Block.mGrass.blockId.value
  let dirt = Block.mDirt.blockId.value
  let sand = Block.mSand.blockId.value
  while step < dist:
    let wave = sin(float64((float32(step) * pi) / float32(dist)))
    let cosPitch = float64(cos(pitch))
    let sinPitch = sin(pitch)
    let cosYaw = cos(float64(yaw))
    let sinYaw = sin(float64(yaw))
    let n1 = rng.nextFloat()
    let n2 = rng.nextFloat()
    let n3 = rng.nextFloat()
    let n4 = rng.nextFloat()
    let n5 = rng.nextFloat()
    let n6 = rng.nextFloat()
    x = float32(float64(x) + cosYaw * cosPitch)
    y = y + sinPitch
    z = float32(float64(z) + cosPitch * sinYaw)
    let pd = -n2 + n1
    let pitchAdd = (pd + pd) * n3
    let yawAdd = (n6 * 4.0'f32) * (-n5 + n4)
    yaw = yaw + yawDelta * 0.10000000149011612'f32
    pitch = pitch * pitchKeep + pitchDelta * 0.10000000149011612'f32
    yawDelta = yawAdd + yawDelta * 0.75'f32
    pitchDelta = pitchAdd + pitchDelta * 0.8999999761581421'f32
    if a7 != -1:
      let r = rng.genrand_int32()
      if 1.0'f32 < f and cast[uint32](step) == split:
        let origin = Vec3(x: x, y: y, z: z)
        let half = pi * 0.5'f32
        let pitch3 = pitch * 0.3333333432674408'f32
        let w1 = float32(float64(r) * 2.3283064365386963e-10) * 0.5'f32 + 0.5'f32
        self.addTunnel(blocks, rng, chunk, origin, w1, yaw - half, pitch3, cast[int32](split), dist, 1.0'f32)
        let w2 = rng.nextFloat() * 0.5'f32 + 0.5'f32
        self.addTunnel(blocks, rng, chunk, origin, w2, half + yaw, pitch3, cast[int32](split), dist, 1.0'f32)
        return
      if (r and 3) == 0:
        step = step + 1
        continue
    let dx = x - cx
    let dz = z - cz
    let rem = float32(dist - step)
    if (dx * dx - rem * rem) + dz * dz > limit:
      return
    let rad = float32(wave * float64(f) + 1.5)
    let rad2 = rad + rad
    if x >= xLo - rad2 and z >= zLo - rad2 and not (x > xHi + rad2) and not (z > rad2 + zHi):
      let yRad = rad * f4
      let fz = ftoi(floor(z - rad))
      let zRel = fz - cz16
      var zMin = zRel - 1
      if zRel == 0 or fz < cz16:
        zMin = 0
      let fx = ftoi(floor(x - rad))
      var xMin = fx - cx16 - 1
      if fx <= cx16:
        xMin = 0
      let fx1 = ftoi(floor(x + rad)) - cx16
      var xMax = fx1 + 1
      let yLow = ftoi(floor(y - yRad)) - 1
      let fy1 = ftoi(floor(y + yRad))
      var yMax = fy1 + 1
      let fz1 = ftoi(floor(z + rad)) - cz16
      if fx1 > 0xf: xMax = 0x10
      if yMax < 1: yMax = 1
      if fy1 > 0x77: yMax = 0x78
      var yMin = 1'i32
      if yLow > 0: yMin = yLow
      if yMax < yLow: yMin = yMax
      var zMax = fz1 + 1
      if fz1 > 0xf: zMax = 0x10
      if xMin < xMax:
        var water = false
        template probe(i: int) =
          if arr[i] == flowing or arr[i] == still:
            arr[i] = flowing
            water = true
        for xx in xMin ..< xMax:
          if zMin < zMax and yMin - 1 <= yMax + 1:
            for zz in zMin ..< zMax:
              let col = (int(depth) * int(xx) + int(zz)) * int(height)
              if zz == zMax - 1 or zz == zMin or xx == xMax - 1:
                var yy = yMax + 1
                while true:
                  probe(col + int(yy))
                  let cur = yy
                  yy = yy - 1
                  if not (yMin <= cur): break
              else:
                var yy = yMax + 1
                while true:
                  probe(col + int(yy))
                  var nxt = yMin
                  if yy == yMin - 1: nxt = yy
                  if xx == xMin: nxt = yy
                  yy = nxt - 1
                  if not (yMin <= nxt): break
        if water:
          step = step + 1
          continue
        let ox = 0.5'f32 - x
        let oz = 0.5'f32 - z
        for xx in xMin ..< xMax:
          if zMin < zMax:
            let dxn = (float32(cx16 + xx) + ox) / rad
            for zz in zMin ..< zMax:
              let dzn = (float32(cz16 + zz) + oz) / rad
              let d2 = dzn * dzn + dxn * dxn
              if not (d2 >= 1.0'f32) and yMin < yMax:
                let col = (int(depth) * int(xx) + int(zz)) * int(height)
                var sawGrass = false
                var yy = yMax
                while true:
                  let y1 = yy - 1
                  let dyn = ((float32(y1) + 0.5'f32) - y) / yRad
                  if -0.7 < float64(dyn) and not (dyn * dyn + d2 >= 1.0'f32):
                    let b = arr[col + int(yy)]
                    let above = arr[col + int(yy) + 1]
                    if b == grass: sawGrass = true
                    if self.isDiggable(BlockID(value: b), BlockID(value: above)):
                      if yy < 0xb:
                        arr[col + int(yy)] = Block.mStillLava.blockId.value
                      else:
                        if int(yy) <= int(cast[int16](height)) - 3 and above == sand and
                            above == arr[col + int(yy) + 2] and above == arr[col + int(yy) + 3]:
                          arr[col + int(yy) + 1] = Block.mSandStone.blockId.value
                          let n = cast[uint32](yy + height * (depth * xx + zz))
                          var d = nib[n shr 1]
                          if (n and 1) == 0: d = d and 0xf
                          else: d = d shr 4
                          if d == 1:
                            arr[col + int(yy) + 1] = Block.mRedSandstone.blockId.value
                        arr[col + int(yy)] = 0
                        if sawGrass and arr[col + int(y1)] == dirt:
                          arr[col + int(y1)] = grass
                  yy = y1
                  if not (yMin < y1): break
      if a7 == -1:
        return
    step = step + 1

proc thinSand(T: typedesc[LargeCaveFeature], a0: Buffer_span_BlockID, a1: int16, a2: int32): bool {.impl: "largecavefeature_thinSand".} =
  if int32(a1) - 3 <= a2:
    return false
  let p = cast[ptr UncheckedArray[uint8]](a0.data)
  let c = p[1]
  if c != Block.mSand.blockId.value:
    return false
  if c == p[2]:
    return c == p[3]
  false

proc isDiggable(self: var LargeCaveFeature, blockId: BlockID, blockId2: BlockID): bool {.impl: "largecavefeature_isDiggable".} =
  let c = blockId.value
  if c == Block.mStone.blockId.value or c == Block.mDirt.blockId.value or c == Block.mGrass.blockId.value or
      c == Block.mHardenedClay.blockId.value or c == Block.mStainedClay.blockId.value or
      c == Block.mSandStone.blockId.value or c == Block.mRedSandstone.blockId.value or
      c == Block.mMycelium.blockId.value or c == Block.mPodzol.blockId.value:
    return true
  if c == Block.mSand.blockId.value:
    return blockId2.value != Block.mStillWater.blockId.value
  false
