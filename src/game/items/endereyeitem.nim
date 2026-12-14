import api

proc construct(self: EnderEyeItem, name: string, id: int32) {.impl: "endereyeitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))

proc use(self: EnderEyeItem, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "endereyeitem_use".} =
  player.swing()
  let level = player.getLevel()
  MinecraftEventing.fireEventItemUsed(player, inst, MinecraftEventingUseMethod(4))
  player.playSynchronizedSound(LevelSoundEvent(0x26), player.getAttachPos(EntityLocation(4)), -1, false)
  if not level.isClientSide():
    var target = initBlockPos(player.getPos())
    let source = player.getDimension().getChunkSource()
    if source.findNearestFeature(StructureFeatureType(5), player.getRegion(), initBlockPos(player.getPos()), target):
      let ident = initEntityDefinitionIdentifier(EntityType(0x46))
      let p = player.getPos()
      let eye = EntityFactory.createSpawnedEntity(ident, nil, Vec3(x: p.x + 0.5'f32, y: p.y + 0.5'f32, z: 0.5'f32 + p.z), Vec2.ZERO)
      EyeOfEnder(eye).signalTo(player, target)
      discard level.addEntity(player.getRegion(), eye)
  player.useItem(inst)
  addr inst

proc isThrowable(self: EnderEyeItem): bool {.impl: "endereyeitem_isThrowable".} = true

proc destruct(self: EnderEyeItem) {.impl: "endereyeitem_destruct".} = Item_destruct(self)
