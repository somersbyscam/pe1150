import api
import game/worldgen/worldgentypes

proc tsin(v: float32): float32 {.inline.} =
  Math.mSin[int(cast[uint32](ftoi(v)) and 0xffff'u32)]

proc ffloor(v: float32): int32 {.inline.} =
  result = ftoi(v)
  if v < float32(result): result = result -% 1

proc addRoom(self: var LargeHellCaveFeature, blocks: var BlockVolume, random: var Random, chunk: LevelChunk, vec: Vec3) {.impl: "largehellcavefeature_addRoom".} =
  let w = random.nextFloat() * 6.0'f32 + 1.0'f32
  self.addTunnel(blocks, random, chunk, vec, w, 0.0'f32, 0.0'f32, -1, -1, 0.5'f32)

proc addTunnel(self: var LargeHellCaveFeature, blocks: var BlockVolume, random: var Random, chunk: LevelChunk, vec: Vec3, f: float32, f2: float32, f3: float32, a7: int32, a8: int32, f4: float32) {.impl: "largehellcavefeature_addTunnel".} =
  let cpos = chunk.getPosition()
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
  let cx = float32((cpos.x shl 4) or 8)
  let cz = float32((cpos.z shl 4) or 8)
  split = split + cast[uint32](dist div 4)
  let limit = (18.0'f32 + f) * (18.0'f32 + f)
  let xLo = cx + -16.0'f32
  let zLo = -16.0'f32 + cz
  let xHi = cx + 16.0'f32
  let zHi = 16.0'f32 + cz
  let pi = Math.PI
  let scale = Math.mSinScale
  let pitchKeep = if steep: 0.9200000166893005'f32 else: 0.699999988079071'f32
  var yaw = f2
  var pitch = f3
  var yawDelta = 0.0'f32
  var pitchDelta = 0.0'f32
  let arr = volBlocks(blocks)
  let flowing = Block.mFlowingLava.blockId.value
  let still = Block.mStillLava.blockId.value
  while step < dist:
    let wave = tsin(((float32(step) * pi) / float32(dist)) * scale) * f
    let cosPitch = tsin(scale * pitch + 16384.0'f32)
    let cosYaw = tsin(scale * yaw + 16384.0'f32)
    y = y + tsin(scale * pitch)
    let sinYaw = tsin(scale * yaw)
    let n1 = rng.nextFloat()
    let n2 = rng.nextFloat()
    let n3 = rng.nextFloat()
    let n4 = rng.nextFloat()
    let n5 = rng.nextFloat()
    let n6 = rng.nextFloat()
    x = cosYaw * cosPitch + x
    z = cosPitch * sinYaw + z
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
    let rad = wave + 1.5'f32
    let rad2 = rad + rad
    if x >= xLo - rad2 and z >= zLo - rad2 and not (x > xHi + rad2) and not (z > rad2 + zHi):
      let yRad = rad * f4
      let cx16 = cpos.x * 16
      let cz16 = chunk.getPosition().z * 16
      let fx0 = ffloor(x - rad) - cx16
      let fx1 = ffloor(x + rad) - cx16
      let fy0 = ffloor(y - yRad)
      let fy1 = ffloor(y + yRad)
      let fz0 = ffloor(z - rad) - cz16
      let fz1 = ffloor(z + rad) - cz16
      var xMin = fx0 - 1
      if fx0 < 1: xMin = 0
      var xMax = fx1 + 1
      if fx1 > 0xf: xMax = 0x10
      var yMin = fy0 - 1
      if fy0 < 2: yMin = 1
      var yMax = fy1 + 1

      if cast[uint32](yMax) > 0x78'u32: yMax = 0x78
      var zMin = fz0 - 1
      if fz0 < 1: zMin = 0
      var zMax = fz1 + 1
      if fz1 > 0xf: zMax = 0x10
      if xMin < xMax:
        var lava = false
        template probe(xx, zz, yy: int32) =
          if cast[uint32](yy) < 0x80'u32:
            let b = arr[int(yy) + (int(zz) + int(xx) * 16) * 0x80]
            if b == flowing or b == still:
              lava = true
        block scan:
          for xx in xMin ..< xMax:
            if zMin < zMax:
              for zz in zMin ..< zMax:
                if yMin - 1 <= yMax + 1:
                  if zz == zMax - 1 or zz == zMin or xx == xMax - 1 or xx == xMin:
                    var yy = yMax + 1
                    while true:
                      probe(xx, zz, yy)
                      if lava: break scan
                      let cur = yy
                      yy = yy - 1
                      if not (yMin <= cur): break
                  else:
                    probe(xx, zz, yMax + 1)
                    if lava: break scan
                    probe(xx, zz, yMin - 1)
                    if lava: break scan
        if lava:
          step = step + 1
          continue
        let ox = 0.5 - float64(x)
        let oz = 0.5 - float64(z)
        let netherrack = Block.mNetherrack.blockId.value
        let dirt = Block.mDirt.blockId.value
        let grass = Block.mGrass.blockId.value
        for xx in xMin ..< xMax:
          if zMin < zMax and yMin < yMax:
            let dxn = (float64(cx16 + xx) + ox) / float64(rad)
            for zz in zMin ..< zMax:
              let dzn = (float64(cz16 + zz) + oz) / float64(rad)
              let col = (int(zz) + int(xx) * 16) * 0x80
              var yy = yMax
              while true:
                let y1 = yy - 1
                let dyn = ((float64(y1) + 0.5) - float64(y)) / float64(yRad)
                if -0.7 < dyn and not (dyn * dyn + (dzn * dzn + dxn * dxn) >= 1.0):
                  let b = arr[col + int(yy)]
                  if b == netherrack or b == dirt or b == grass:
                    arr[col + int(yy)] = 0
                yy = y1
                if not (yMin < y1): break
      if a7 == -1:
        return
    step = step + 1

proc addFeature(self: var LargeHellCaveFeature, blocks: var BlockVolume, chunk: LevelChunk, dimension: Dimension, random: var Random, a4: int32, a5: int32): uint32 {.impl: "largehellcavefeature_addFeature".} =
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  let r3 = random.genrand_int32()
  let count = r3 mod (r2 mod (r1 mod 10 + 1) + 1)
  let r4 = random.genrand_int32()
  if count == 0 or r4 mod 5 != 0:
    return
  let pi = Math.PI
  for i in 0 ..< int(count):
    let ra = random.genrand_int32()
    let rb = random.genrand_int32()
    let rc = random.genrand_int32()
    let origin = Vec3(
      x: float32(cast[int32]((rc and 0xf) or cast[uint32](a4 shl 4))),
      y: float32(cast[int32](rb and 0x7f)),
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
      let w = (g4 + g3) + g3
      self.addTunnel(blocks, random, chunk, origin, w + w, g1 * (pi + pi),
        (g2 + -0.5'f32) * 0.25'f32, 0, 0, 0.5'f32)
  result = count

proc apply(self: var LargeHellCaveFeature, blocks: var BlockVolume, chunk: LevelChunk, dimension: Dimension, random: var Random) {.impl: "largehellcavefeature_apply".} =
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
