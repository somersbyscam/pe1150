import api
import game/blocks/blockstypes

proc construct(self: EndPortalBlock, name: string, id: int32) {.impl: "endportalblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0x19)))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0x1000800)
  discard self.setLightEmission(1'f32)
  discard self.setMapColor(Color.BLACK)
  self.renderLayer = BlockRenderLayer(4)
  self.blockEntityType = BlockEntityType(0x16)
  self.particleQuantityScalar = 0'f32

proc addCollisionShapes(self: EndPortalBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "endportalblock_addCollisionShapes".} =
  discard Block_addCollisionShapes(self, region, pos, intersectTestBox, shapes, entity)
  false

proc animateTick(self: EndPortalBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "endportalblock_animateTick".} =
  for i in 0 ..< 10:
    let r1 = randUnit(random)
    let r2 = randUnit(random)
    let p = Vec3(x: r1 + float32(pos.x), y: float32(pos.y) + 0.8'f32, z: r2 + float32(pos.z))
    discard region.getLevel2().addParticle(ParticleType(4), p, Vec3(x: 0, y: 0, z: 0), 0)

proc entityInside(self: EndPortalBlock, region: BlockSource, pos: BlockPos, entity: Entity) {.impl: "endportalblock_entityInside".} =
  if not region.getLevel2().isClientSide():
    var box = initAABB()
    discard self.getCollisionShape(box, region, pos, entity)
    box = box.grow(Vec3(x: 0'f32, y: 0.05'f32, z: 0'f32))
    if not entity.isRiding():
      if not entity.isRide():
        if entity.canChangeDimensions():
          if entity.aabb.intersects(box):
            let dim = int32(entity.getRegion().getDimension2().getId())
            let typeId = entity.getEntityTypeId()
            if dim == 2 and typeId == 0x13f:
              Player(entity).changeDimensionWithCredits(DimensionId(0))
            else:
              entity.changeDimension(DimensionId(int32(dim != 2) * 2))

proc getResource(self: EndPortalBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "endportalblock_getResource".} =
  0

proc getResourceCount(self: EndPortalBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "endportalblock_getResourceCount".} =
  0

proc isWaterBlocking(self: EndPortalBlock): bool {.impl: "endportalblock_isWaterBlocking".} =
  true

proc getAABB(self: EndPortalBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "endportalblock_getAABB".} =
  bufferAABB.set(float32(pos.x), float32(pos.y), float32(pos.z), float32(pos.x) + 1.0'f32, 0.05'f32 + float32(pos.y), 1.0'f32 + float32(pos.z))
  bufferAABB

proc getCollisionShape(self: EndPortalBlock, outAABB: var AABB, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "endportalblock_getCollisionShape".} =
  discard self.getAABB(region, pos, outAABB, 0, false, 0)
  true

proc asItemInstance(self: EndPortalBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "endportalblock_asItemInstance".} =
  initItemInstance()

proc destruct(self: EndPortalBlock) {.impl: "endportalblock_destruct".} =
  Block_destruct(self)
