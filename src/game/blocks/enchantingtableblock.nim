import api
import game/blocks/blockstypes

proc construct(self: EnchantingTableBlock, name: string, id: int32) {.impl: "enchantingtableblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.75'f32, z: 1'f32))
  discard self.setLightBlock(Brightness.MAX)
  discard self.setLightEmission(0.8'f32)
  discard self.setDestroyTime(5'f32)
  self.blockEntityType = BlockEntityType(9)
  self.properties = BlockProperty(0x1000000)
  self.setSolid(false)
  self.setPushesOutItems(true)

proc use(self: EnchantingTableBlock, player: Player, pos: BlockPos): bool {.impl: "enchantingtableblock_use".} =
  if not player.getLevel().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil and be.isType(BlockEntityType(9)):
      player.openEnchanter(be.getPosition())
  true

proc animateTick(self: EnchantingTableBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "enchantingtableblock_animateTick".} =
  Block_animateTick(self, region, pos, random)
  let base = initVec3(pos)
  let emit = Vec3(x: base.x + 0.5'f32, y: base.y + 2.0'f32, z: 0.5'f32 + base.z)
  let level = region.getLevel2()
  for book in EnchantUtils.getBookCasePositions(region, initVec3(pos)):
    if (random.genrand_int32() and 3) != 0:
      let fx = randUnit(random)
      let fy = randUnit(random)
      let fz = randUnit(random)
      let p = initVec3(pos)
      let vel = Vec3(x: ((fx + -0.5'f32) + book.x) - p.x, y: ((fy + -2.0'f32) + book.y) - p.y, z: ((fz + -0.5'f32) + book.z) - p.z)
      discard level.addParticle(ParticleType(0x22), emit, vel, 0)

proc isInteractiveBlock(self: EnchantingTableBlock): bool {.impl: "enchantingtableblock_isInteractiveBlock".} =
  true

proc isCraftingBlock(self: EnchantingTableBlock): bool {.impl: "enchantingtableblock_isCraftingBlock".} =
  true

proc canBeSilkTouched(self: EnchantingTableBlock): bool {.impl: "enchantingtableblock_canBeSilkTouched".} =
  false

proc destruct(self: EnchantingTableBlock) {.impl: "enchantingtableblock_destruct".} =
  Block_destruct(self)
