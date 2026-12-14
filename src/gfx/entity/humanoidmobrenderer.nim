import gamemath
import api
import gfxentitytypes
import ../models/gfxmodelstypes

proc construct(self: HumanoidMobRenderer, dispatcher: EntityRenderDispatcher, model: HumanoidModel, armor1: HumanoidModel, armor2: HumanoidModel, skin: MceTexturePtr, shadowRadius: float32) {.impl: "humanoidmobrenderer_construct".} =
  let skinCopy = newMceTexturePtr(skin)
  construct(MobRenderer(self), dispatcher, model, skinCopy, shadowRadius)
  destruct(skinCopy)
  self.babyModel = nil
  self.armorModel1 = armor1
  self.armorModel2 = armor2
  self.armorTextures = @[]
  self.elytraModel = nil
  self.elytraModel = newElytraModel()
  self.initTextures()

const armorTextureNames = [
  "textures/models/armor/leather_1",
  "textures/models/armor/leather_2",
  "textures/models/armor/chain_1",
  "textures/models/armor/chain_2",
  "textures/models/armor/iron_1",
  "textures/models/armor/iron_2",
  "textures/models/armor/diamond_1",
  "textures/models/armor/diamond_2",
  "textures/models/armor/gold_1",
  "textures/models/armor/gold_2",
  "textures/models/armor/elytra"]

const noValue = 3.4028235e38'f32

proc initTextures(self: HumanoidMobRenderer) {.impl: "humanoidmobrenderer_initTextures".} =
  let group = self.skin.getGroup()
  for name in armorTextureNames:
    self.armorTextures.add(group.getTexture(ResourceLocation(path: name), false))

proc heldItemTransform(mref: var MatrixStackMatrixStackRef, held: ptr ItemInstance, sideways: float32) =
  let item = held.item
  let blockObj = held.blockObj
  var shape: int32
  if blockObj == nil:
    shape = item.getBlockShape()
  else:
    shape = int32(BlockGraphics.mBlocks[blockObj.blockId.value].getBlockShape())
  if not BlockTessellator.canRender(BlockShape(shape)):
    if item == Item.mBow:
      glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
      glmRotate(mref.deref()[], -20'f32, 0, 1, 0)
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[4 + i] * 0.178125'f32 + m.m[12 + i] + m.m[8 + i] * -0.334375'f32
      matScale(mref.deref()[], 0.625'f32)
      glmRotate(mref.deref()[], 80'f32, 1, 0, 0)
      glmRotate(mref.deref()[], 45'f32, 0, 1, 0)
    elif item == Item.mFishingRod or item == Item.mCarrotOnAStick:
      glmRotate(mref.deref()[], 180'f32, 1, 0, 0)
      glmRotate(mref.deref()[], -15'f32, 1, 0, 0)
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[i] * 0.1'f32 + m.m[12 + i] + m.m[4 + i] * 0.265'f32
      matScale(mref.deref()[], 0.625'f32)
      glmRotate(mref.deref()[], 80'f32, 1, 0, 0)
      glmRotate(mref.deref()[], 45'f32, 0, 1, 0)
    elif item == nil or not item.isHandEquipped():
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = (m.m[4 + i] - m.m[8 + i]) * 0.1875'f32 + m.m[i] * sideways + m.m[12 + i]
      matScale(mref.deref()[], 0.375'f32)
      glmRotate(mref.deref()[], 60'f32, 0, 0, 1)
      glmRotate(mref.deref()[], -90'f32, 1, 0, 0)
      glmRotate(mref.deref()[], 20'f32, 0, 0, 1)
    else:
      glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[i] * 0.1'f32 + m.m[12 + i] + m.m[4 + i] * 0.265'f32
      matScale(mref.deref()[], 0.625'f32)
      glmRotate(mref.deref()[], 80'f32, 1, 0, 0)
      glmRotate(mref.deref()[], 45'f32, 0, 1, 0)
  else:
    var height: float32
    if blockObj == Block.mTopSnow or blockObj == Block.mWoolCarpet:
      height = 0.03125'f32
    else:
      height = 0.1875'f32
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = height * m.m[4 + i] + m.m[12 + i] + m.m[8 + i] * -0.3125'f32
    glmRotate(mref.deref()[], 200'f32, 1, 0, 0)
    glmRotate(mref.deref()[], 45'f32, 0, 1, 0)
    matScale(mref.deref()[], 0.375'f32)
    if shape == 0x53:
      glmRotate(mref.deref()[], 90'f32, 0, -1, 0)
      let top = mref.deref()
      for i in 0 .. 3:
        top.m[12 + i] = top.m[8 + i] * -0.75'f32 + top.m[12 + i] + (top.m[4 + i] * -0.5'f32 - top.m[i] * 0.25'f32)
    elif shape == 0x51:
      glmRotate(mref.deref()[], 45'f32, 1, 0, 0)
      glmRotate(mref.deref()[], 30'f32, 0, 0, 1)

proc construct(self: HumanoidMobRenderer, dispatcher: EntityRenderDispatcher, model: HumanoidModel, armor1: HumanoidModel, armor2: HumanoidModel, baby: HumanoidModel, skin: MceTexturePtr, shadowRadius: float32) {.impl: "humanoidmobrenderer_constructV2".} =
  let skinCopy = newMceTexturePtr(skin)
  construct(MobRenderer(self), dispatcher, model, skinCopy, shadowRadius)
  destruct(skinCopy)
  self.babyModel = baby
  self.armorModel1 = armor1
  self.armorModel2 = armor2
  self.armorTextures = @[]
  self.elytraModel = nil
  self.elytraModel = newElytraModel()
  self.initTextures()

proc destruct(self: HumanoidMobRenderer) {.impl: "humanoidmobrenderer_destruct".} =
  for texture in self.armorTextures:
    destruct(texture)
  self.armorTextures = @[]
  if self.elytraModel != nil:
    self.elytraModel.destruct()
  self.elytraModel = nil
  if self.armorModel2 != nil:
    self.armorModel2.destruct()
  self.armorModel2 = nil
  if self.armorModel1 != nil:
    self.armorModel1.destruct()
  self.armorModel1 = nil
  if self.babyModel != nil:
    self.babyModel.destruct()
  self.babyModel = nil
  MobRenderer_destruct(self)

proc offsetBetween(target: ModelPart, base: ModelPart): Vec3 =
  let a = target.getOrigin()
  let b = base.getOrigin()
  Vec3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z)

proc renderInternal(self: HumanoidMobRenderer, model: HumanoidModel, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "humanoidmobrenderer_renderInternal".} =
  self.prepareCarriedItem(model, Mob(entity), Mob(entity).getCarriedItem()[])
  let sneaking = entity.isSneaking()
  model.sneaking = sneaking
  self.armorModel2.sneaking = sneaking
  self.armorModel1.sneaking = sneaking
  var offsetX = 0'f32
  var offsetY = 0'f32
  var offsetZ = 0'f32
  if entity.isSneaking():
    offsetY = -0.2'f32
  if entity.getStatusFlag(EntityFlags(0x1e)):
    let height = entity.height
    let rotation = entity.getRotation()
    let yawIndex = Math.DEGRAD * rotation.y * mthSinScale()
    let pitchIndex = rotation.x * Math.DEGRAD * mthSinScale()
    offsetX = mthTable(ftoi(yawIndex)) * 0.5'f32 * mthTable(ftoi(16384'f32 + pitchIndex))
    offsetY = offsetY + height + 0.5'f32 * mthTable(ftoi(pitchIndex))
    offsetZ = mthTable(ftoi(yawIndex + 16384'f32)) * -0.5'f32 * mthTable(ftoi(16384'f32 + pitchIndex))
  self.elytraModel.unk3c.setOrigin(model.body.getOrigin())
  self.elytraModel.unk118.setOrigin(model.body.getOrigin())
  for armor in [self.armorModel1, self.armorModel2]:
    armor.leftArm.setOrigin(model.leftArm.getOrigin())
    armor.rightArm.setOrigin(model.rightArm.getOrigin())
    armor.leftLeg.setOrigin(model.leftLeg.getOrigin())
    armor.rightLeg.setOrigin(model.rightLeg.getOrigin())
    armor.body.setOrigin(model.body.getOrigin())
    armor.head.setOrigin(model.head.getOrigin())
    armor.waist.setOrigin(model.waist.getOrigin())
  self.elytraModel.unk3c.setOffset(offsetBetween(model.bodyArmorOffset, model.body))
  self.elytraModel.unk118.setOffset(offsetBetween(model.bodyArmorOffset, model.body))
  let outer = self.armorModel1
  outer.leftArm.setOffset(offsetBetween(model.leftArmArmorOffset, model.leftArm))
  outer.rightArm.setOffset(offsetBetween(model.rightArmArmorOffset, model.rightArm))
  outer.leftLeg.setOffset(offsetBetween(model.leftBootArmorOffset, model.leftLeg))
  outer.rightLeg.setOffset(offsetBetween(model.rightBootArmorOffset, model.rightLeg))
  outer.body.setOffset(offsetBetween(model.bodyArmorOffset, model.body))
  outer.head.setOffset(offsetBetween(model.helmetArmorOffset, model.head))
  outer.waist.setOffset(offsetBetween(model.waistArmorOffset, model.body))
  let inner = self.armorModel2
  inner.leftArm.setOffset(offsetBetween(model.leftArmArmorOffset, model.leftArm))
  inner.rightArm.setOffset(offsetBetween(model.rightArmArmorOffset, model.rightArm))
  inner.leftLeg.setOffset(offsetBetween(model.leftLegArmorOffset, model.leftLeg))
  inner.rightLeg.setOffset(offsetBetween(model.rightLegArmorOffset, model.rightLeg))

  inner.body.setOffset(offsetBetween(model.waistArmorOffset, model.body))
  inner.head.setOffset(offsetBetween(model.helmetArmorOffset, model.head))
  inner.waist.setOffset(offsetBetween(model.waistArmorOffset, model.body))
  if entity.hasType(EntityType(0x13f)):
    if Player(entity).getSkin().getGeometryName() == "geometry.AdventureTime.SusanStrong":
      inner.leftLeg.scale = 1.25'f32
      inner.rightLeg.scale = 1.25'f32
  let texture = addr self.getSkinPtr(entity)
  self.renderModel(model, texture[], entity, Vec3(x: offsetX + pos.x, y: offsetY + pos.y, z: offsetZ + pos.z), yaw, partialTicks)
  model.bowAndArrow = false
  inner.bowAndArrow = false
  outer.bowAndArrow = false
  model.sneaking = false
  inner.sneaking = false
  outer.sneaking = false
  outer.unk10cc = noValue
  outer.unk10d0 = noValue
  inner.unk10cc = noValue
  inner.unk10d0 = noValue
  model.unk10cc = noValue
  model.unk10d0 = noValue

proc setupRotations(self: HumanoidMobRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "humanoidmobrenderer_setupRotations".} =
  MobRenderer_setupRotations(self, entity, bob, bodyYaw, matrix, partialTicks)
  let mob = Mob(entity)
  if mob.isGliding():
    let ticks = float32(mob.getGlidingTicks())
    var progress = (ticks + partialTicks) * (ticks + partialTicks) * 0.01'f32
    let over = 1'f32 < progress
    progress = maxss(progress, 0'f32)
    if over:
      progress = 1'f32
    glmRotate(matrix, (-90'f32 - entity.rot.x) * progress, 1, 0, 0)
    let view = entity.getViewVector(partialTicks)
    if 0'f32 < view.z * view.z + view.x * view.x:
      let vx = entity.velocity.x
      let vz = entity.velocity.z
      let lengthSq = vz * vz + vx * vx
      if 0'f32 < lengthSq:
        var cross = vx * view.z - vz * view.x
        if abs(cross) < 0.0625'f32:
          cross = 0'f32
        var sign = 1'f32
        if not (cross >= 0'f32):
          sign = -1'f32
        if cross == 0'f32:
          sign = 0'f32
        let turn = arccos((vz * view.z + vx * view.x) / sqrt(lengthSq))
        glmRotate(matrix, sign * turn * Math.RADDEG, 0, 1, 0)

proc render(self: HumanoidMobRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "humanoidmobrenderer_render".} =
  var model = self.model
  if entity.isBaby() and self.babyModel != nil:
    model = self.babyModel
  self.renderInternal(HumanoidModel(model), entity, pos, yaw, partialTicks)

proc getModel(self: HumanoidMobRenderer, mob: Mob): HumanoidModel {.impl: "humanoidmobrenderer_getModel".} =
  if mob.isBaby() and self.babyModel != nil:
    return self.babyModel
  HumanoidModel(self.model)

proc prepareArmor(self: HumanoidMobRenderer, mob: Mob, slot: ArmorSlot, partialTicks: float32): int32 {.impl: "humanoidmobrenderer_prepareArmor".} =
  let item = mob.getArmor(slot)
  result = -1
  if item[].isArmorItem():
    let armorItem = ArmorItem(item.item)
    let tier = armorItem.modelIndex
    let index = int32(slot)
    var armor: Model
    if not ArmorItem.isElytra(item[]):
      let model = if index == 2: self.armorModel2 else: self.armorModel1
      let shown = (model.skinAdjustments.unk0 and 0x40) == 0
      model.head.visible = shown and index == 0
      model.body.visible = (index == 1 or index == 2) and shown
      model.rightArm.visible = index == 1 and shown
      model.leftArm.visible = index == 1 and shown
      model.rightLeg.visible = (index or 1) == 3 and shown
      model.leftLeg.visible = (index or 1) == 3 and shown
      let glint = item[].isGlint()
      if armorItem.modelIndex == 0:
        model.activeMaterial = if glint: addr model.armorLeatherEnchantedMaterial else: addr model.armorLeatherMaterial
      else:
        model.activeMaterial = if glint: addr model.armorEnchantedMaterial else: addr model.armorMaterial
      armor = model
    else:
      armor = self.elytraModel
    self.setArmor(armor)
    armor.riding = mob.isRiding()
    armor.activeTexture = addr self.armorTextures[(if index == 2: 1 else: 0) + tier * 2]
    let color = armorItem.getColor(item[])
    EntityShaderManager(self).setupFoilShaderParameters(mob, color, Vec2.ONE, partialTicks, false)
    self.unk70.deref2()[].bindTexture(MceRenderContextImmediate.get()[], 1'u32, 2'u32)
    result = 1

proc prepareCarriedItem(self: HumanoidMobRenderer, model: Model, mob: Mob, item: ItemInstance) {.impl: "humanoidmobrenderer_prepareCarriedItem".} =
  MobRenderer_prepareCarriedItem(self, model, mob, item)
  if item.valid and item.item != nil:
    if not item.isNull():
      if 0 < mob.getItemUseDuration():
        if int32(item.getUseAnimation()) == 4:
          HumanoidModel(model).bowAndArrow = true
          self.armorModel2.bowAndArrow = true
          self.armorModel1.bowAndArrow = true

proc prepareCarriedOffhandItem(self: HumanoidMobRenderer, model: Model, mob: Mob, item: ptr ItemInstance) {.impl: "humanoidmobrenderer_prepareCarriedOffhandItem".} =
  discard

proc additionalRendering(self: HumanoidMobRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "humanoidmobrenderer_additionalRendering".} =
  var headYaw = a6
  if mob.isRiding() and mob.getRide().inheritRotationWhenRiding:
    headYaw = a6 + 90'f32 + mob.yBodyRotOld
  model.setupAnim(a3, a4, a5, headYaw, a7, a8)
  let helmet = mob.getArmor(ArmorSlot(0))
  let helmetItem = helmet.item
  let helmetBlock = helmet.blockObj
  let chest = mob.getArmor(ArmorSlot(1))
  if helmet.valid and helmet.item != nil and not helmet[].isNull():
    var mref = worldStack().push()
    HumanoidModel(model).head.translateTo(mref.deref()[], 0.0625'f32)
    if helmetBlock == Block.mPumpkin:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 0.25'f32
      matScale(mref.deref()[], 0.625'f32, -0.625'f32, -0.625'f32)
      self.dispatcher.getItemInHandRenderer().renderItem(mob, helmet[], false, a2, false, true)
    elif helmetItem == Item.mSkull:
      matScale(mref.deref()[], 1.1875'f32, -1.1875'f32, -1.1875'f32)
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * cast[float32](0x38d1b717'u32)
      EntityShaderManager(self).setupShaderParameters(mob, a2)
      let walk = mob.unkd30
      let renderer = SkullBlockRenderer(BlockEntityRenderDispatcher.getInstance()[].getRenderer(BlockEntityRendererId(4)))
      renderer.renderSkull(Vec3(x: -0.5'f32, y: 0'f32, z: -0.5'f32), 1'i32, 180'f32, SkullBlockEntitySkullType(helmet[].getAuxValue()), a2, nil, nil, 0'i32, walk)
    destruct(mref)

  if chest.valid and chest.item != nil and not chest[].isNull() and cast[ArmorItem](chest.item).isElytra():
    self.elytraModel.activeTexture = addr self.armorTextures[10]
    self.elytraModel.prepareMobModel(mob, a3, a4, a2)
    self.elytraModel.render(mob, a3, a4, a5, headYaw, a7, a8)
  let carried = mob.getCarriedItem()
  if not carried.valid:
    return
  if carried.item == nil:
    return
  if carried[].isNull():
    return
  var mref = worldStack().push()
  if mob.isBaby():
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 0.125'f32
    glmRotate(mref.deref()[], -20'f32, -1, 0, 0)
    matScale(mref.deref()[], 0.5'f32)
  HumanoidModel(model).rightArm.translateTo(mref.deref()[], 0.0625'f32)
  HumanoidModel(model).rightItem.translateTo(mref.deref()[], 0.0625'f32)
  heldItemTransform(mref, carried, 0.25'f32)
  self.dispatcher.getItemInHandRenderer().renderItem(mob, carried[], false, a2, false, true)
  self.dispatcher.getItemInHandRenderer().renderItem(mob, carried[], true, a2, false, true)
  destruct(mref)
