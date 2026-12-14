import api
import game/worldgen/worldgentypes

proc construct(self: var SpikeFeatureEndSpike, centerX: int32, centerZ: int32, radius: int32, height: int32, guarded: bool) {.impl: "spikefeature_construct".} =
  self.centerX = centerX
  self.centerZ = centerZ
  self.radius = radius
  self.height = height
  self.guarded = guarded
  self.topBoundingBox = initAABB(initVec3(BlockPos(x: centerX - radius, y: 0, z: centerZ - radius)),
    initVec3(BlockPos(x: centerX + radius, y: 0x80, z: radius + centerZ)))

proc startsInChunk(self: SpikeFeatureEndSpike, chunkOrigin: BlockPos): bool {.impl: "spikefeature_startsInChunk".} =
  cast[uint32](chunkOrigin.x) == (cast[uint32](self.centerX - self.radius) and 0xfffffff0'u32) and
    cast[uint32](chunkOrigin.z) == (cast[uint32](self.centerZ - self.radius) and 0xfffffff0'u32)

proc getCenterX(self: SpikeFeatureEndSpike): int32 {.impl: "spikefeature_getCenterX".} =
  self.centerX

proc getCenterZ(self: SpikeFeatureEndSpike): int32 {.impl: "spikefeature_getCenterZ".} =
  self.centerZ

proc getRadius(self: SpikeFeatureEndSpike): int32 {.impl: "spikefeature_getRadius".} =
  self.radius

proc getHeight(self: SpikeFeatureEndSpike): int32 {.impl: "spikefeature_getHeight".} =
  self.height

proc isGuarded(self: SpikeFeatureEndSpike): bool {.impl: "spikefeature_isGuarded".} =
  self.guarded

proc getTopBoundingBox(self: SpikeFeatureEndSpike): AABB {.impl: "spikefeature_getTopBoundingBox".} =
  self.topBoundingBox

proc construct(self: SpikeFeature, spike: ptr SpikeFeatureEndSpike) {.impl: "spikefeature_constructV2".} =
  construct(Feature(self), nil)
  self.spike = spike
  self.crystalInvulnerable = false

proc setCrystalInvulnerable(self: SpikeFeature, invulnerable: bool) {.impl: "spikefeature_setCrystalInvulnerable".} =
  self.crystalInvulnerable = invulnerable

proc setCrystalBeamTarget(self: SpikeFeature, target: BlockPos) {.impl: "spikefeature_setCrystalBeamTarget".} =
  self.crystalBeamTarget = target

proc place(self: SpikeFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "spikefeature_place".} =
  let r = self.spike.radius
  for xx in pos.x - r .. pos.x + r:
    for yy in 0'i32 .. self.spike.height + 10:
      for zz in pos.z - r .. pos.z + r:
        let p = BlockPos(x: xx, y: yy, z: zz)
        let dx = float32(xx - pos.x)
        let dz = float32(zz - pos.z)
        if float32(r * r + 1) < dz * dz + dx * dx or self.spike.height <= yy:
          if 0x41 < yy:
            discard self.placeBlock(region, p, FullBlock.AIR)
        else:
          discard self.placeBlock(region, p, FullBlock(id: Block.mObsidian.blockId, data: 0))
  if self.spike.guarded:
    let fence = FullBlock(id: Block.mIronFence.blockId, data: 0)
    let h = self.spike.height
    for dx in -2'i32 .. 2'i32:
      for dz in -2'i32 .. 2'i32:
        if abs(dx) == 2 or abs(dz) == 2:
          discard self.placeBlock(region, BlockPos(x: pos.x + dx, y: h, z: pos.z + dz), fence)
          discard self.placeBlock(region, BlockPos(x: pos.x + dx, y: h + 1, z: pos.z + dz), fence)
          discard self.placeBlock(region, BlockPos(x: pos.x + dx, y: h + 2, z: pos.z + dz), fence)
        discard self.placeBlock(region, BlockPos(x: pos.x + dx, y: h + 3, z: pos.z + dz), fence)
  true

proc placeManually(self: SpikeFeature, region: BlockSource, pos: BlockPos, random: var Random, placer: Entity): bool {.impl: "spikefeature_placeManually".} =
  self.setManuallyPlaced(placer)
  result = self.place(region, pos, random)
  self.setManuallyPlaced(nil)

proc postProcessMobsAt(self: SpikeFeature, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "spikefeature_postProcessMobsAt".} =
  let identifier = initEntityDefinitionIdentifier(EntityType(0x47))
  let at = Vec3(x: float32(pos.x) + 0.5'f32, y: float32(self.spike.height) + 1.0'f32, z: float32(pos.z) + 0.5'f32)
  let rot = Vec2(x: 0.0'f32, y: random.nextFloat() * 360.0'f32)
  let crystal = EntityFactory.createSpawnedEntity(identifier, nil, at, rot)
  crystal.setStatusFlag(EntityFlags(0x24), true)
  crystal.invulnerable = self.crystalInvulnerable
  crystal.setBlockTarget(self.crystalBeamTarget)
  discard region.getLevel2().addGlobalEntity(region, crystal)
  discard self.placeBlock(region, BlockPos(x: pos.x, y: self.spike.height, z: pos.z), FullBlock(id: Block.mBedrock.blockId, data: 1))

proc destruct(self: SpikeFeature) {.impl: "spikefeature_destruct".} =
  discard
