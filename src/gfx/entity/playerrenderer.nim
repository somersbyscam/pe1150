import gamemath
import api
import gfxentitytypes
import ../models/gfxmodelstypes

const noValue = 3.4028235e38'f32

proc useAlphaTestMaterial(model: PlayerModel, skin: SkinInfoData) =
  if not skin.unk4:
    model.activeMaterial = addr model.defaultMaterial
  else:
    model.activeMaterial = addr model.playerAlphatestMaterial

proc construct(self: PlayerRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryGroup, a3: PlayerModel, a4: float32) {.impl: "playerrenderer_construct".} =
  let armor1 = newHumanoidModel(1'f32, 0'f32, 0x40'i32, 0x20'i32)
  let armor2 = newHumanoidModel(0.5'f32, 0'f32, 0x40'i32, 0x20'i32)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/steve"), false)
  construct(HumanoidMobRenderer(self), dispatcher, a3, armor1, armor2, skin, a4)
  destruct(skin)
  self.skinTextureGroup = textures
  self.geometryGroup = a2

proc getModel(self: PlayerRenderer, skin: SkinInfoData): PlayerModel {.impl: "playerrenderer_getModel".} =
  result = skin.getVisualModel()
  if result == nil:
    var geometry = self.geometryGroup.tryGetGeometry(skin.getGeometryName())
    var cape = self.geometryGroup.getGeometry("geometry.cape")
    if geometry.geometry == nil:
      var fallback = self.geometryGroup.getGeometry("geometry.humanoid.custom")
      discard geometry.assign(fallback)
      destruct(fallback)
    let created = newPlayerModel(geometry, cape)
    skin.setVisualModel(created)
    result = skin.getVisualModel()
    destruct(cape)
    destruct(geometry)

proc setupPosition(self: PlayerRenderer, entity: Entity, pos: Vec3, matrix: var Matrix) {.impl: "playerrenderer_setupPosition".} =
  if entity.isAlive() and Mob(entity).isSleeping():
    let bed = Player(entity).bedOffset
    MobRenderer_setupPosition(self, entity, Vec3(x: bed.x + pos.x, y: bed.y + pos.y, z: bed.z + pos.z), matrix)
  else:
    MobRenderer_setupPosition(self, entity, pos, matrix)

proc setupRotations(self: PlayerRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "playerrenderer_setupRotations".} =
  let model = self.getModel(Player(entity).getSkin())
  if (model.skinAdjustments.unk0 and 0x100) != 0:
    glmRotate(matrix, 180'f32, 0, 0, 1)
    glmRotate(matrix, (180'f32 - self.unkc0) * -2'f32, 0, 1, 0)
    let lift = -0.1'f32 - entity.height
    for i in 0 .. 3:
      matrix.m[12 + i] = lift * matrix.m[4 + i] + matrix.m[12 + i]
  if not entity.isAlive() or not Mob(entity).isSleeping():
    HumanoidMobRenderer_setupRotations(self, entity, bob, bodyYaw, matrix, partialTicks)
    return
  glmRotate(matrix, Player(entity).getSleepRotation(), 0, 1, 0)
  glmRotate(matrix, self.getFlipDegrees(Mob(entity)), 0, 0, 1)
  glmRotate(matrix, 270'f32, 0, 1, 0)

proc prepareCarriedItem(self: PlayerRenderer, model: Model, mob: Mob, item: ItemInstance) {.impl: "playerrenderer_prepareCarriedItem".} =
  HumanoidMobRenderer_prepareCarriedItem(self, model, mob, item)
  proc holding(item: ItemInstance): float32 =
    if item.item == nil or item.isNull(): noValue else: 1'f32
  if not item.valid:
    self.armorModel1.unk10d0 = noValue
    self.armorModel2.unk10d0 = noValue
    HumanoidModel(model).unk10d0 = noValue
  else:
    self.armorModel1.unk10d0 = holding(item)
    self.armorModel2.unk10d0 = holding(item)
    HumanoidModel(model).unk10d0 = holding(item)

proc prepareCarriedOffhandItem(self: PlayerRenderer, model: Model, mob: Mob, item: ptr ItemInstance) {.impl: "playerrenderer_prepareCarriedOffhandItem".} =
  HumanoidMobRenderer_prepareCarriedOffhandItem(self, model, mob, item)

  let holding = item != nil and item.valid and item.item != nil and item.count != 0
  let value = if holding: 1'f32 else: noValue
  self.armorModel1.unk10cc = value
  self.armorModel2.unk10cc = value
  HumanoidModel(model).unk10cc = value

proc getSkinPtr(self: PlayerRenderer, skin: SkinInfoData): var MceTexturePtr {.impl: "playerrenderer_getSkinPtr".} =
  if PlayerRenderer.skinPtr == nil:
    PlayerRenderer.skinPtr = newMceTexturePtr()
  var wrapper = MceTexturePtr.makeTemporaryWrapper(cast[ptr MceTexture](skin.getTexturePair())[])
  PlayerRenderer.skinPtr.assign(wrapper)
  destruct(wrapper)
  PlayerRenderer.skinPtr

proc getSkinPtr(self: PlayerRenderer, entity: Entity): var MceTexturePtr {.impl: "playerrenderer_getSkinPtrV2".} =
  self.getSkinPtr(Player(entity).getSkin())

proc renderRightHand(self: PlayerRenderer, player: Player, partialTicks: float32) {.impl: "playerrenderer_renderRightHand".} =
  let model = self.getModel(player.getSkin())
  model.attackTime = 0
  model.setupAnim(0'f32, 0'f32, 0'f32, 0'f32, 0'f32, 0.0625'f32)
  EntityShaderManager(self).setupShaderParameters(Entity(player), partialTicks)
  let skin = player.getSkin()
  useAlphaTestMaterial(self.getModel(skin), skin)
  model.activeTexture = addr MobRenderer(self).getSkinPtr(Entity(player))
  model.rightArm.render(model, 0.0625'f32, false)
  model.getRightSleeve().render(model, 0.0625'f32, false)

proc updateAlphaTest(self: PlayerRenderer, skin: SkinInfoData) {.impl: "playerrenderer_updateAlphaTest".} =
  useAlphaTestMaterial(self.getModel(skin), skin)

proc renderLeftHand(self: PlayerRenderer, player: Player, partialTicks: float32) {.impl: "playerrenderer_renderLeftHand".} =
  let model = self.getModel(player.getSkin())
  model.attackTime = 0
  model.setupAnim(0'f32, 0'f32, 0'f32, 0'f32, 0'f32, 0.0625'f32)
  EntityShaderManager(self).setupShaderParameters(Entity(player), partialTicks)
  let skin = player.getSkin()
  useAlphaTestMaterial(self.getModel(skin), skin)
  model.activeTexture = addr MobRenderer(self).getSkinPtr(Entity(player))
  model.leftArm.render(model, 0.0625'f32, false)
  model.getLeftSleeve().render(model, 0.0625'f32, false)

proc render(self: PlayerRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "playerrenderer_render".} =
  let skin = Player(entity).getSkin()
  useAlphaTestMaterial(self.getModel(skin), skin)
  let model = self.getModel(skin)
  self.prepareCarriedOffhandItem(model, Mob(entity), Mob(entity).getOffhandSlot())
  model.skinAdjustments = Player(entity).getSkinAdjustments()[]
  model.prepareSkinAdjustments()
  self.armorModel1.skinAdjustments = model.skinAdjustments
  self.armorModel2.skinAdjustments = model.skinAdjustments
  self.renderInternal(model, entity, pos, yaw, partialTicks)

proc renderGui(self: PlayerRenderer, skin: SkinInfoData, a1: float32, a2: bool, a3: float32, a4: float32) {.impl: "playerrenderer_renderGui".} =
  let model = self.getModel(skin)
  discard self.getSkinPtr(skin)
  model.activeTexture = addr PlayerRenderer.skinPtr
  model.prepareSkinAdjustments()
  var mref = worldStack().push()
  if (model.skinAdjustments.unk0 and 0x100) != 0:
    glmRotate(mref.deref()[], 180'f32, 0, 0, 1)
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 15'f32
  useAlphaTestMaterial(self.getModel(skin), skin)
  model.renderGui(nil, a1, a2, a3, a4)
  let capeName = skin.getCapeName()
  if capeName.len != 0:
    var capeTexture = self.skinTextureGroup.getTexture(ResourceLocation(path: capeName, fileSystem: ResourceFileSystem(1)), false)
    model.getCape().rot.x = Math.DEGRAD * -6'f32
    model.activeTexture = addr capeTexture
    glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
    model.renderCape(1'f32)
    destruct(capeTexture)
  destruct(mref)

proc additionalRendering(self: PlayerRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "playerrenderer_additionalRendering".} =
  HumanoidMobRenderer_additionalRendering(self, model, mob, a2, a3, a4, a5, a6, a7, a8)
  var hand = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  var adjust = 0'f32
  if self.unk88:
    mob.unke0 = true
    adjust = model.getHeightAdjustment()
  let origin = Vec3(x: -0'f32, y: -(adjust + mob.heightOffset), z: -0'f32)
  self.setupPosition(mob, origin, hand)
  let bob = self.getBob(mob, a2)
  self.setupRotations(mob, bob, self.unkc0, hand, a2)
  for i in 0 .. 7:
    hand.m[i] = -hand.m[i]
  let scale = mob.getEntityData().getFloat(0x27)
  self.setupScale(mob, hand, a2)
  let lift = scale * -1.5'f32 + -0.0078125'f32
  for i in 0 .. 3:
    hand.m[12 + i] = lift * hand.m[4 + i] + hand.m[12 + i]
  HumanoidModel(model).rightArm.translateTo(hand, 0.0625'f32)
  let handX = hand.m[4] * 0.625'f32 + hand.m[12] + (hand.m[8] - hand.m[0]) * 0.0625'f32
  let handY = hand.m[5] * 0.625'f32 + hand.m[13] + (hand.m[9] - hand.m[1]) * 0.0625'f32
  let handZ = 0.625'f32 * hand.m[6] + hand.m[14] + (hand.m[10] - hand.m[2]) * 0.0625'f32
  Player(mob).unk10ec = handX
  Player(mob).unk10f0 = handY
  Player(mob).unk10f4 = handZ
  let selected = Player(mob).getSelectedItem()
  if selected[].getId() == int32(Item.mBow.id) and mob.getItemUseDuration() > 0:
    return
  let offhand = mob.getOffhandSlot()
  if offhand[].isNull():
    return
  if not offhand.valid:
    return
  var mref = worldStack().push()
  if mob.isBaby():
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 0.125'f32
    glmRotate(mref.deref()[], -20'f32, -1, 0, 0)
    matScale(mref.deref()[], 0.5'f32)
  HumanoidModel(model).leftArm.translateTo(mref.deref()[], 0.0625'f32)
  HumanoidModel(model).leftItem.translateTo(mref.deref()[], 0.0625'f32)
  let item = offhand.item
  let blockObj = offhand.blockObj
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
        m.m[12 + i] = (m.m[4 + i] - m.m[8 + i]) * 0.1875'f32 + m.m[i] * 0.3125'f32 + m.m[12 + i]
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
    if blockObj == Block.mTopSnow:
      height = 0.03125'f32
    elif blockObj == Block.mWoolCarpet:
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
  self.dispatcher.getItemInHandRenderer().renderItem(mob, offhand[], false, a2, false, true)
  destruct(mref)

proc renderLayers(self: PlayerRenderer, entity: Entity, a1: float32, a2: float32, a3: float32, a4: float32, a5: float32) {.impl: "playerrenderer_renderLayers".} =
  let skin = Player(entity).getSkin()
  let capeName = skin.getCapeName()
  if capeName.len == 0:
    return
  let chest = Mob(entity).getArmor(ArmorSlot(1))
  if chest.valid and chest.item != nil:
    if not chest[].isNull():
      if chest[].isArmorItem():
        if ArmorItem(chest.item).isElytra():
          return
  var capeTexture = self.skinTextureGroup.getTexture(ResourceLocation(path: capeName, fileSystem: ResourceFileSystem(1)), false)
  var mref = worldStack().push()
  let capePos = Player(entity).getCapePos(a1)
  let position = entity.getInterpolatedPosition(a1)
  let dx = capePos.x - position.x
  let dz = capePos.z - position.z
  let sneaking = entity.isSneaking()
  let rise = (capePos.y - position.y) * 40'f32
  var flap = rise
  flap = maxss(rise, -6'f32)
  if 120'f32 < rise:
    flap = 120'f32
  if sneaking:
    flap = flap + 25'f32
  let rotation = entity.getRotation()
  let facing = Vec3.directionFromRotation(Vec2(x: 0'f32, y: rotation.y))
  let length = sqrt(dz * dz + dx * dx)
  var away: Vec3
  if cast[float32](0x38d1b717'u32) <= length:
    let inv = 1'f32 / length
    away = Vec3(x: (-dx) * inv, y: 0'f32, z: inv * (-dz))
  else:
    away = Vec3.ZERO
  let model = self.getModel(skin)
  let cape = addr model.getCape()
  let dot = away.y * facing.y + (away.x * facing.x + away.z * facing.z)
  var forward = maxss(dot, 0'f32)
  if 1'f32 < dot:
    forward = 1'f32
  let swing = (abs(dz) + abs(dx)) * 50'f32 * forward
  var swingClamped = maxss(0'f32, swing)
  if 90'f32 < swing:
    swingClamped = 90'f32
  flap = swingClamped + flap
  let limited = maxss(flap, -6'f32)
  var angle = -6'f32 - limited
  if 120'f32 < flap:
    angle = -126'f32
  cape.rot.x = angle * Math.DEGRAD
  model.activeTexture = addr capeTexture
  glmRotate(mref.deref()[], 180'f32, 0, 1, 0)
  if not Mob(entity).getArmor(ArmorSlot(1))[].isNull():
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = (m.m[4 + i] * -0.1'f32 + m.m[12 + i]) - m.m[8 + i] * 0.1'f32
  if entity.isSneaking():
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - m.m[4 + i] * 0.1'f32
  model.renderCape(a5)
  destruct(mref)
  destruct(capeTexture)

proc destruct(self: PlayerRenderer) {.impl: "playerrenderer_destruct".} =
  HumanoidMobRenderer_destruct(self)
