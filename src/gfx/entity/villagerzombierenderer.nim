import ../models/gfxmodelstypes
import api

proc construct(self: VillagerZombieRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: GeometryPtr, a4: GeometryPtr, a5: float32) {.impl: "villagerzombierenderer_construct".} =
  let model = newVillagerZombieModel(a2)
  let armor1 = newVillagerZombieModel(a3)
  let armor2 = newVillagerZombieModel(a4)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/zombie_villager/zombie_smith"), false)
  construct(HumanoidMobRenderer(self), dispatcher, model, armor1, armor2, skin, a5)
  destruct(skin)
  self.textures = @[newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr()]
  var smith = textures.getTexture(ResourceLocation(path: "textures/entity/zombie_villager/zombie_smith"), false)
  self.textures[3].assign(smith)
  destruct(smith)
  var butcher = textures.getTexture(ResourceLocation(path: "textures/entity/zombie_villager/zombie_butcher"), false)
  self.textures[4].assign(butcher)
  destruct(butcher)
  var librarian = textures.getTexture(ResourceLocation(path: "textures/entity/zombie_villager/zombie_librarian"), false)
  self.textures[1].assign(librarian)
  destruct(librarian)
  var priest = textures.getTexture(ResourceLocation(path: "textures/entity/zombie_villager/zombie_priest"), false)
  self.textures[2].assign(priest)
  destruct(priest)
  var farmer = textures.getTexture(ResourceLocation(path: "textures/entity/zombie_villager/zombie_farmer"), false)
  self.textures[0].assign(farmer)
  destruct(farmer)

proc render(self: VillagerZombieRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "villagerzombierenderer_render".} =
  let mob = ZombieVillager(entity)
  let overlay = self.getOverlayColor(entity, partialTicks)
  let profession = int(mob.getProfession())
  self.setupShaderParameters(entity, overlay, VillagerZombieRenderer.professionColors[profession], partialTicks, false)
  let item = mob.getCarriedItem()
  let humanoid = self.getModel(mob)
  self.prepareCarriedItem(humanoid, mob, item[])
  let sneaking = entity.isSneaking()
  humanoid.sneaking = sneaking
  self.armorModel2.sneaking = sneaking
  self.armorModel1.sneaking = sneaking
  self.renderModel(self.model, self.textures[int(mob.getProfession())], entity, pos, yaw, partialTicks)
  let flagMax = cast[float32](0x7f7fffff'u32)
  for m in [humanoid, self.armorModel2, self.armorModel1]:
    m.bowAndArrow = false
  for m in [humanoid, self.armorModel2, self.armorModel1]:
    m.sneaking = false
  for m in [self.armorModel1, self.armorModel2, humanoid]:
    m.unk10cc = flagMax
    m.unk10d0 = flagMax

proc setupRotations(self: VillagerZombieRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "villagerzombierenderer_setupRotations".} =
  var yawAdjusted = bodyYaw
  if ZombieVillager(entity).isConverting():
    yawAdjusted = bodyYaw + mthTable(ftoi(float32(entity.tickCount) * 3.25'f32 * Math.mSinScale + 16384'f32)) * 0.25'f32 * Math.PI
  HumanoidMobRenderer_setupRotations(self, entity, bob, yawAdjusted, matrix, partialTicks)

proc destruct(self: VillagerZombieRenderer) {.impl: "villagerzombierenderer_destruct".} =
  for texture in self.textures:
    destruct(texture)
  self.textures = @[]
  HumanoidMobRenderer_destruct(self)
