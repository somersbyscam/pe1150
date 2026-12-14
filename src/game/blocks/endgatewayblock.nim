import api
import game/blocks/blockstypes

proc construct(self: EndGatewayBlock, name: string, id: int32) {.impl: "endgatewayblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0x19)))
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(0x1000800)
  self.blockEntityType = BlockEntityType(0x18)
  discard self.setLightEmission(1'f32)
  discard self.setMapColor(Color.BLACK)
  self.renderLayer = BlockRenderLayer(4)

proc getResourceCount(self: EndGatewayBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "endgatewayblock_getResourceCount".} =
  0

proc addCollisionShapes(self: EndGatewayBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "endgatewayblock_addCollisionShapes".} =
  if entity == nil:
    return false
  let be = region.getBlockEntity(pos)
  if be == nil:
    return false
  if int32(be.getType()) == 0x18:
    if not EndGatewayBlockEntity(be).canTeleport(entity, region):
      return Block_addCollisionShapes(self, region, pos, intersectTestBox, shapes, entity)
    return false
  false

proc animateTick(self: EndGatewayBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "endgatewayblock_animateTick".} =
  let be = region.getBlockEntity(pos)
  if be != nil and int32(be.getType()) == 0x18:
    var n = EndGatewayBlockEntity(be).getParticleAmount(region, pos)
    if 0 < n:
      while true:
        let u14 = random.genrand_int32()
        let u15 = random.genrand_int32()
        let u16 = random.genrand_int32()
        let u17 = random.genrand_int32()
        let u18 = random.genrand_int32()
        let u19 = random.genrand_int32()
        let u20 = random.genrand_int32()
        let sign = int32(u20 and 1) * 2 + -1
        let u21 = random.genrand_int32()
        let c = 2.3283064365386963e-10
        var px, pz, vx, vz: float32
        if (u21 and 0x8000000'u32) == 0:
          pz = float32(pos.z) + float32(float64(u16) * c)
          let s = float32(sign)
          px = float32(pos.x) + 0.5'f32 + s * 0.25'f32
          vz = (float32(float64(u19) * c) + -0.5'f32) * 0.5'f32
          let f = randUnit(random)
          vx = (f + f) * s
        else:
          px = float32(pos.x) + float32(float64(u14) * c)
          let s = float32(sign)
          pz = float32(pos.z) + 0.5'f32 + s * 0.25'f32
          vx = (float32(float64(u17) * c) + -0.5'f32) * 0.5'f32
          let f = randUnit(random)
          vz = (f + f) * s
        let vy = (float32(float64(u18) * c) + -0.5'f32) * 0.5'f32
        let py = float32(float64(u15) * c) + float32(pos.y)
        discard region.getLevel2().addParticle(ParticleType(0x14), Vec3(x: px, y: py, z: pz), Vec3(x: vx, y: vy, z: vz), 0)
        dec n
        if n == 0:
          break

proc shouldRenderFace(self: EndGatewayBlock, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "endgatewayblock_shouldRenderFace".} =
  let blk = region.getBlock(pos.relative(face, 1))
  if blk.isSolid():
    return false
  blk.blockId.value != Block.mEndGateway.blockId.value

proc isWaterBlocking(self: EndGatewayBlock): bool {.impl: "endgatewayblock_isWaterBlocking".} =
  true

proc asItemInstance(self: EndGatewayBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "endgatewayblock_asItemInstance".} =
  initItemInstance()

proc destruct(self: EndGatewayBlock) {.impl: "endgatewayblock_destruct".} =
  Block_destruct(self)
