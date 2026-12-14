import api
import game/worldgen/worldgentypes

proc place(self: EndGatewayFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "endgatewayfeature_place".} =
  let air = FullBlock(id: Block.mAir.blockId, data: 0)
  let gateway = FullBlock(id: Block.mEndGateway.blockId, data: 0)
  let bedrock = FullBlock(id: Block.mBedrock.blockId, data: 1)
  for dx in -1'i32 .. 1'i32:
    for dy in -2'i32 .. 2'i32:
      if dy == 0:
        discard self.setBlockAndData(region, BlockPos(x: pos.x + dx, y: pos.y, z: pos.z - 1), air)
        discard self.setBlockAndData(region, BlockPos(x: pos.x + dx, y: pos.y, z: pos.z), (if dx == 0: gateway else: air))
        discard self.setBlockAndData(region, BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + 1), air)
      else:
        for dz in -1'i32 .. 1'i32:
          let p = BlockPos(x: pos.x + dx, y: pos.y + dy, z: pos.z + dz)
          if dz == 0 and dx == 0 and (dy == -2 or dy == 2):
            discard self.setBlockAndData(region, p, bedrock)
          elif (dx == 0 or dz == 0) and dy != 2 and dy != -2:
            discard self.setBlockAndData(region, p, bedrock)
          else:
            discard self.setBlockAndData(region, p, air)
  true

proc testEnd(self: EndGatewayFeature, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "endgatewayfeature_testEnd".} =
  let air = FullBlock(id: Block.mAir.blockId, data: 0)
  for dx in -300'i32 .. 300'i32:
    for dz in -300'i32 .. 300'i32:
      discard self.setBlockAndData(region, BlockPos(x: pos.x + dx, y: 4, z: pos.z + dz), air)

proc destruct(self: EndGatewayFeature) {.impl: "endgatewayfeature_destruct".} =
  discard
