import api
import game/worldgen/worldgentypes

proc construct(self: OreFeature, blockId: BlockID, count: int32) {.impl: "orefeature_construct".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.blockData = 0
  self.count = count
  self.countF = float32(count)
  self.countInv = 1.0'f32 / float32(count)

proc construct(self: OreFeature, blockId: BlockID, blockData: uint8, count: int32) {.impl: "orefeature_constructV2".} =
  construct(Feature(self), nil)
  self.blockId = blockId
  self.blockData = blockData
  self.count = count
  self.countF = float32(count)
  self.countInv = 1.0'f32 / float32(count)

proc place(self: OreFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "orefeature_place".} =
  let pi = Math.PI
  let scale = Math.mSinScale
  let a = random.nextFloat() * pi * scale
  let k = self.countF * 0.125'f32
  let sx = Math.mSin[int(cast[uint32](ftoi(a)) and 0xffff'u32)] * k
  let cz = k * Math.mSin[int(cast[uint32](ftoi(a + 16384.0'f32)) and 0xffff'u32)]
  let v1 = initVec3(pos)
  let x0h = sx + 8.0'f32
  let r1 = random.genrand_int32()
  let x0 = x0h + v1.x
  let z0 = (cz + 8.0'f32) + v1.z
  let v2 = initVec3(pos)
  let r2 = random.genrand_int32()
  if self.count == 0:
    return true
  let y0 = float32(cast[int32](r1 mod 3) - 2) + v1.y
  let dx = ((8.0'f32 - sx) - x0) + v2.x
  let dy = (v2.y - y0) + float32(cast[int32](r2 mod 3) - 2)
  let dz = ((8.0'f32 - cz) - z0) + v2.z
  let stone = Block.mStone.blockId.value
  let netherrack = Block.mNetherrack.blockId.value
  for i in 0'i32 ..< self.count:
    let fi = float32(i)
    let cx = (fi * dx) * self.countInv + x0
    let cy = (fi * dy) * self.countInv + y0
    let czz = (fi * dz) * self.countInv + z0
    let f = random.nextFloat()
    let s = Math.mSin[int(cast[uint32](ftoi(((fi * pi) * self.countInv) * scale)) and 0xffff'u32)]
    let rad = (((s + 1.0'f32) * f) * (self.countF * 0.0625'f32) + 1.0'f32) * 0.5'f32
    let lo = initBlockPos(Vec3(x: cx - rad, y: cy - rad, z: czz - rad))
    let hi = initBlockPos(Vec3(x: rad + cx, y: rad + cy, z: rad + czz))
    if lo.x > hi.x:
      continue
    let rad2 = rad * rad
    let ox = 0.5'f32 - cx
    let oy = 0.5'f32 - cy
    let oz = 0.5'f32 - czz
    var x = lo.x
    while true:
      let fx = float32(x) + ox
      let fx2 = fx * fx
      if not (fx2 >= rad2) and lo.z <= hi.z and not (hi.y < lo.y):
        var z = lo.z
        while true:
          let fz = float32(z) + oz
          let d = fz * fz + fx2
          if not (d >= rad2):
            var y = lo.y
            while true:
              let fy = float32(y) + oy
              if not (fy * fy + d >= rad2):
                let p = BlockPos(x: x, y: y, z: z)
                let cur = region.getBlockAndData(p)
                if (cur.id.value == stone or cur.id.value == netherrack) and
                    not (cur.id.value == self.blockId.value and cur.data == self.blockData):
                  discard self.setBlockAndData(region, p, FullBlock(id: self.blockId, data: self.blockData))
              let more = y < hi.y
              y = y + 1
              if not more: break
          let more = z < hi.z
          z = z + 1
          if not more: break
      let more = x < hi.x
      x = x + 1
      if not more: break
  true

proc isDiggable(T: typedesc[OreFeature], blockId: BlockID): bool {.impl: "orefeature_isDiggable".} =
  blockId.value == Block.mStone.blockId.value or blockId.value == Block.mNetherrack.blockId.value

proc destruct(self: OreFeature) {.impl: "orefeature_destruct".} =
  discard
