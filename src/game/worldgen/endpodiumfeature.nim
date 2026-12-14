import api
import game/worldgen/worldgentypes

proc construct(self: EndPodiumFeature, active: bool) {.impl: "endpodiumfeature_construct".} =
  construct(Feature(self), nil)
  self.active = active

proc place(self: EndPodiumFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "endpodiumfeature_place".} =
  let air = FullBlock(id: Block.mAir.blockId, data: 0)
  let bedrock = FullBlock(id: Block.mBedrock.blockId, data: 1)
  var radius = EndPodiumFeature.PODIUM_RADIUS
  var dx = -radius
  if dx <= radius:
    while true:
      for dy in -1'i32 .. 0x20'i32:
        var dz = -radius
        if dz <= radius:
          while true:
            let p = BlockPos(x: pos.x + dx, y: pos.y + dy, z: pos.z + dz)
            let dist = float32(dz) * float32(dz) + float32(dx) * float32(dx)
            let rounding = EndPodiumFeature.CORNER_ROUNDING
            if not (dist > (float32(radius) - rounding) * (float32(radius) - rounding)):
              let inner = float32(radius - EndPodiumFeature.RIM_RADIUS) - rounding
              if dy < 0:
                if not (dist > inner * inner):
                  discard self.setBlockAndData(region, p, bedrock)
                else:
                  discard self.setBlockAndData(region, p, FullBlock(id: Block.mEndStone.blockId, data: 0))
              elif dy < 1:
                if inner * inner < dist:
                  discard self.setBlockAndData(region, p, bedrock)
                elif not self.active:
                  discard self.setBlockAndData(region, p, air)
                else:
                  discard self.setBlockAndData(region, p, air)
                  discard self.setBlockAndData(region, p, FullBlock(id: Block.mEndPortal.blockId, data: 0))
              else:
                discard self.setBlockAndData(region, p, air)
            radius = EndPodiumFeature.PODIUM_RADIUS
            let more = dz < radius
            dz = dz + 1
            if not more: break
      let more = dx < radius
      dx = dx + 1
      if not more: break
  var pillar = EndPodiumFeature.PODIUM_PILLAR_HEIGHT
  var i = 0'i32
  while i < pillar:
    discard self.setBlockAndData(region, BlockPos(x: pos.x, y: pos.y + i, z: pos.z), bedrock)
    i = i + 1
    pillar = EndPodiumFeature.PODIUM_PILLAR_HEIGHT
  let center = BlockPos(x: pos.x, y: pillar div 2 + pos.y, z: pos.z)
  let torch = Block.mTorch.blockId
  discard self.setBlockAndData(region, center.relative(2, 1), FullBlock(id: torch, data: 4))
  discard self.setBlockAndData(region, center.relative(3, 1), FullBlock(id: torch, data: 3))
  discard self.setBlockAndData(region, center.relative(5, 1), FullBlock(id: torch, data: 1))
  discard self.setBlockAndData(region, center.relative(4, 1), FullBlock(id: torch, data: 2))
  true

proc destruct(self: EndPodiumFeature) {.impl: "endpodiumfeature_destruct".} =
  discard
