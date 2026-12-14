import api
import gfxmodelstypes
import gamemath

proc destruct(self: HumanoidModel) {.impl: "humanoidmodel_destruct".} =
  destruct(self.leftLegArmorOffset)
  destruct(self.rightLegArmorOffset)
  destruct(self.waistArmorOffset)
  destruct(self.leftBootArmorOffset)
  destruct(self.rightBootArmorOffset)
  destruct(self.leftArmArmorOffset)
  destruct(self.rightArmArmorOffset)
  destruct(self.helmetArmorOffset)
  destruct(self.bodyArmorOffset)
  destruct(self.waist)
  destruct(self.leftItem)
  destruct(self.rightItem)
  destruct(self.leftLeg)
  destruct(self.rightLeg)
  destruct(self.leftArm)
  destruct(self.rightArm)
  destruct(self.body)
  destruct(self.hat)
  destruct(self.head)
  destruct(self.armorLeatherEnchantedMaterial)
  destruct(self.armorEnchantedMaterial)
  destruct(self.armorLeatherMaterial)
  destruct(self.armorMaterial)
  Model_destruct(self)

template constructParts(self: HumanoidModel) {.dirty.} =
  self.armorMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "armor")
  self.armorLeatherMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "armor_leather")
  self.armorEnchantedMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "armor_enchanted")
  self.armorLeatherEnchantedMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "armor_leather_enchanted")

proc constructRest(self: HumanoidModel) =
  construct(self.rightItem, 0, 0, 64, 32)
  construct(self.leftItem, 0, 0, 64, 32)
  construct(self.waist, 0, 0, 64, 32)
  construct(self.bodyArmorOffset, 0, 0, 64, 32)
  construct(self.helmetArmorOffset, 0, 0, 64, 32)
  construct(self.rightArmArmorOffset, 0, 0, 64, 32)
  construct(self.leftArmArmorOffset, 0, 0, 64, 32)
  construct(self.rightBootArmorOffset, 0, 0, 64, 32)
  construct(self.leftBootArmorOffset, 0, 0, 64, 32)
  construct(self.waistArmorOffset, 0, 0, 64, 32)
  construct(self.rightLegArmorOffset, 0, 0, 64, 32)
  construct(self.leftLegArmorOffset, 0, 0, 64, 32)
  self.sneaking = false
  self.bowAndArrow = false
  self.gliding = false
  self.glidingSpeedScale = 1.0
  self.useItemStartupProgress = 0
  self.useItemIntervalProgress = 0
  construct(self.skinAdjustments)
  construct(self.geometrySkinAdjustments)
  self.registerParts(self.head)
  self.registerParts(self.body)
  self.registerParts(self.rightArm)
  self.registerParts(self.leftArm)
  self.registerParts(self.rightLeg)
  self.registerParts(self.leftLeg)
  self.registerParts(self.hat)

proc construct(self: HumanoidModel, inflate: float32, yOffset: float32, texWidth: int32, texHeight: int32) {.impl: "humanoidmodel_construct".} =
  construct(Model(self))
  constructParts(self)
  construct(self.head, 0, 0, texWidth, texHeight)
  construct(self.hat, 32, 0, texWidth, texHeight)
  construct(self.body, 16, 16, texWidth, texHeight)
  construct(self.rightArm, 40, 16, texWidth, texHeight)
  construct(self.leftArm, 40, 16, texWidth, texHeight)
  construct(self.rightLeg, 0, 16, texWidth, texHeight)
  construct(self.leftLeg, 0, 16, texWidth, texHeight)
  constructRest(self)
  self.head.addBox(v3(-4, -8, -4), v3(8, 8, 8), inflate)
  self.head.setPos(v3(0, yOffset, 0))
  self.hat.addBox(v3(-4, -8, -4), v3(8, 8, 8), 0.5'f32 + inflate)
  self.hat.setPos(v3(0, yOffset, 0))
  self.hat.setNeverRender(true)
  self.body.addBox(v3(-4, 0, -2), v3(8, 12, 4), inflate)
  self.body.setPos(v3(0, yOffset, 0))
  let limbInflate = inflate + -0.001'f32
  self.rightArm.addBox(v3(-3, -2, -2), v3(4, 12, 4), limbInflate)
  let armY = 2.0'f32 + yOffset
  self.rightArm.setPos(v3(-5, armY, 0))
  self.leftArm.mirror = true
  self.leftArm.addBox(v3(-1, -2, -2), v3(4, 12, 4), limbInflate)
  self.leftArm.setPos(v3(5, armY, 0))
  self.rightLeg.addBox(v3(-2, 0, -2), v3(4, 12, 4), limbInflate)
  let legY = yOffset + 12.0'f32
  self.rightLeg.setPos(v3(-1.9, legY, 0))
  self.leftLeg.mirror = true
  self.leftLeg.addBox(v3(-2, 0, -2), v3(4, 12, 4), limbInflate)
  self.leftLeg.setPos(v3(1.9, legY, 0))
  self.unk10d0 = 3.4028235e38
  self.unk10cc = 3.4028235e38

proc construct(self: HumanoidModel, geometry: GeometryPtr) {.impl: "humanoidmodel_constructV2".} =
  construct(Model(self))
  constructParts(self)
  construct(self.head, 0, 0, 64, 32)
  construct(self.hat, 0, 0, 64, 32)
  construct(self.body, 0, 0, 64, 32)
  construct(self.rightArm, 0, 0, 64, 32)
  construct(self.leftArm, 0, 0, 64, 32)
  construct(self.rightLeg, 0, 0, 64, 32)
  construct(self.leftLeg, 0, 0, 64, 32)
  constructRest(self)
  discard self.head.load(geometry, "head", nil)
  discard self.hat.load(geometry, "hat", nil)
  discard self.body.load(geometry, "body", nil)
  discard self.rightArm.load(geometry, "rightArm", nil)
  discard self.leftArm.load(geometry, "leftArm", nil)
  discard self.rightLeg.load(geometry, "rightLeg", nil)
  discard self.leftLeg.load(geometry, "leftLeg", nil)
  if not self.rightItem.load(geometry, "rightItem", addr self.rightArm):
    self.rightItem.setOrigin(v3(-6, 9, 1))
    let o = self.rightItem.getOrigin()
    self.rightItem.setPos(v3(o.x - self.rightArm.unk0c.x, o.y - self.rightArm.unk0c.y, o.z - self.rightArm.unk0c.z))
    self.rightArm.addChild(addr self.rightItem)
  self.leftItem.pos = self.rightItem.pos
  self.leftItem.rot = self.rightItem.rot
  self.leftArm.addChild(addr self.leftItem)
  if not self.waist.load(geometry, "waist", nil):
    self.waist.setPos(v3(0, 12, 0))
    self.waist.setOrigin(v3(0, 12, 0))
  if not self.bodyArmorOffset.load(geometry, "bodyArmorOffset", nil):
    self.bodyArmorOffset.setPos(self.body.pos)
    self.bodyArmorOffset.setOrigin(self.body.getOrigin())
  if not self.waistArmorOffset.load(geometry, "waistArmorOffset", nil):
    self.waistArmorOffset.setPos(self.body.pos)
    self.waistArmorOffset.setOrigin(self.body.getOrigin())
  if not self.helmetArmorOffset.load(geometry, "helmetArmorOffset", nil):
    self.helmetArmorOffset.setPos(self.head.pos)
    self.helmetArmorOffset.setOrigin(self.head.getOrigin())
  if not self.rightArmArmorOffset.load(geometry, "rightArmArmorOffset", nil):
    self.rightArmArmorOffset.setPos(self.rightArm.pos)
    self.rightArmArmorOffset.setOrigin(self.rightArm.getOrigin())
  if not self.leftArmArmorOffset.load(geometry, "leftArmArmorOffset", nil):
    self.leftArmArmorOffset.setPos(self.leftArm.pos)
    self.leftArmArmorOffset.setOrigin(self.leftArm.getOrigin())
  if not self.rightLegArmorOffset.load(geometry, "rightLegArmorOffset", nil):
    self.rightLegArmorOffset.setPos(self.rightLeg.pos)
    self.rightLegArmorOffset.setOrigin(self.rightLeg.getOrigin())
  if not self.leftLegArmorOffset.load(geometry, "leftLegArmorOffset", nil):
    self.leftLegArmorOffset.setPos(self.leftLeg.pos)
    self.leftLegArmorOffset.setOrigin(self.leftLeg.getOrigin())
  if not self.rightBootArmorOffset.load(geometry, "rightBootArmorOffset", nil):
    self.rightBootArmorOffset.setPos(self.rightLeg.pos)
    self.rightBootArmorOffset.setOrigin(self.rightLeg.getOrigin())
  if not self.leftBootArmorOffset.load(geometry, "leftBootArmorOffset", nil):
    self.leftBootArmorOffset.setPos(self.leftLeg.pos)
    self.leftBootArmorOffset.setOrigin(self.leftLeg.getOrigin())
  self.unk10d0 = 3.4028235e38
  self.unk10cc = 3.4028235e38
  self.geometrySkinAdjustments = geometry.geometry.skinAdjustments

proc render(self: HumanoidModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "humanoidmodel_render".} =
  var yRot = yRot
  if entity.hasCategory(EntityCategory(2)) and entity.isRiding() and entity.getRide().inheritRotationWhenRiding:
    yRot = yRot + 90.0'f32 + Mob(entity).yBodyRotOld
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  if not self.young:
    self.head.render(self, scale, false)
  else:
    var mref = MatrixStack.World.push()
    matScale(mref.deref()[], 0.046875'f32 / scale)
    self.head.render(self, scale, false)
    destruct(mref)
  self.body.render(self, scale, false)
  self.rightArm.render(self, scale, false)
  self.leftArm.render(self, scale, false)
  self.rightLeg.render(self, scale, false)
  self.leftLeg.render(self, scale, false)
  self.hat.render(self, scale, false)

proc prepareMobModel(self: HumanoidModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "humanoidmodel_prepareMobModel".} =
  self.sneaking = mob.isSneaking()
  let ticks = mob.getGlidingTicks()
  self.gliding = 4 < ticks
  block speed:
    if 4 < ticks:
      let v = mob.velocity
      var s = (v.z * v.z + v.x * v.x + v.y * v.y) * 5.0'f32
      s = s * s * s
      self.glidingSpeedScale = s
      if 1.0'f32 <= s:
        break speed
    self.glidingSpeedScale = 1.0
  self.useItemStartupProgress = mob.getItemUseStartupProgress()
  self.useItemIntervalProgress = mob.getItemUseIntervalProgress()

proc prepareSkinAdjustments(self: HumanoidModel) {.impl: "humanoidmodel_prepareSkinAdjustments".} =
  self.skinAdjustments.unk0 = self.skinAdjustments.unk0 or self.geometrySkinAdjustments.unk0

proc getHeightAdjustment(self: HumanoidModel): float32 {.impl: "humanoidmodel_getHeightAdjustment".} =
  var aabb: AABB
  construct(aabb)
  self.head.expandAABB(aabb)
  self.leftLeg.expandAABB(aabb)
  self.rightLeg.expandAABB(aabb)
  let bounds = aabb.getBounds()
  (bounds.y + -20.0'f32) * 0.0625'f32

proc setupAnim(self: HumanoidModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "humanoidmodel_setupAnim".} =
  const big = 3.4028235e38'f32
  var flags = cast[uint32](self.skinAdjustments.unk0)
  let k = if (flags and 0x100) != 0: -1.0'f32 else: 1.0'f32
  let pi = Math.PI
  self.head.rot.y = (pi * k) * (yRot * 0.0055555557'f32)
  if not self.gliding:
    self.head.rot.x = xRot * 0.0055555557'f32 * k * pi
  else:
    self.head.rot.x = k * -45.0'f32 * Math.DEGRAD
  let ss = Math.mSinScale
  let swingIdx = ftoi(ss * (time * 0.6662'f32) + 16384.0'f32)
  let g = 1.0'f32 / self.glidingSpeedScale
  var c1 = mthTable(swingIdx) * r * g
  let c2 = mthTable(ftoi((time * 0.6662'f32 + pi) * ss + 16384.0'f32)) * r * g
  var la, ra: float32
  if (flags and 1) == 0:
    if (flags and 0x10) == 0:
      if (flags and 2) == 0:
        if (flags and 0x20) == 0 or self.unk10d0 < big or fne(self.attackTime, 0.0):
          self.rightArm.rot.x = c2
          self.leftArm.rot.x = c1
          self.rightArm.rot.z = 0
          self.leftArm.rot.z = 0
          la = c1
          ra = c2
        else:
          ra = -pi
          self.rightArm.rot.x = ra
          la = r * mthTable(swingIdx)
          self.leftArm.rot.x = la
          self.rightArm.rot.z = -0.3
          self.leftArm.rot.z = 0
      else:
        let v = -0.5'f32 * pi
        la = v
        self.rightArm.rot.x = v
        self.leftArm.rot.x = v
        self.rightArm.rot.z = 0
        self.leftArm.rot.z = 0
        ra = v
    else:
      self.rightArm.rot.x = c2
      self.leftArm.rot.x = c2
      self.rightArm.rot.z = 0
      self.leftArm.rot.z = 0
      la = c2
      ra = c2
  else:
    self.rightArm.rot.x = 0
    self.leftArm.rot.x = 0
    self.rightArm.rot.z = 0
    self.leftArm.rot.z = 0
    la = 0
    ra = 0
  self.rightLeg.rot.x = c1 * 1.4'f32
  self.leftLeg.rot.x = 1.4'f32 * c2
  self.rightLeg.rot.y = 0
  self.leftLeg.rot.y = 0
  block legs:
    if not self.riding:
      if (flags and 4) != 0:
        self.leftLeg.rot = Vec3.ZERO
        self.rightLeg.rot = Vec3.ZERO
        break legs
      if (flags and 8) != 0:
        self.rightLeg.rot.x = c1
      else:
        if (flags and 0x200) == 0:
          break legs
        self.rightLeg.rot.x = c2
    else:
      c1 = -0.2'f32 * pi
      ra = ra + c1
      self.rightArm.rot.x = ra
      la = la + c1
      self.leftArm.rot.x = la
      if (flags and 0x200) == 0:
        let v = -0.4'f32 * pi
        self.rightLeg.rot.x = v
        self.leftLeg.rot.x = v
        self.rightLeg.rot.y = 0.1'f32 * pi
        self.leftLeg.rot.y = -0.1'f32 * pi
        break legs
      self.rightLeg.rot.x = c1
    self.leftLeg.rot.x = c1
  if self.unk10cc < big:
    self.leftArm.rot.x = self.unk10cc * -0.1'f32 * pi + la * 0.5'f32
  if self.unk10d0 < big:
    self.rightArm.rot.x = self.unk10d0 * -0.1'f32 * pi + ra * 0.5'f32
  self.rightArm.rot.y = 0
  self.leftArm.rot.y = 0
  var raPos = self.rightArm.getOrigin()
  var laPos = self.leftArm.getOrigin()
  var rlPos = self.rightLeg.getOrigin()
  var llPos = self.leftLeg.getOrigin()
  var hdPos = self.head.getOrigin()
  var bdPos = self.body.getOrigin()
  let at = self.attackTime
  if not (-9990.0'f32 >= at):
    let s1 = mthTable(ftoi((pi + pi) * sqrt(at) * ss))
    let by = 0.2'f32 * s1
    self.body.rot.y = by
    raPos.z = mthTable(ftoi(ss * by)) * 5.0'f32
    raPos.x = mthTable(ftoi(ss * by + 16384.0'f32)) * -5.0'f32
    laPos.z = mthTable(ftoi(ss * by)) * -5.0'f32
    laPos.x = mthTable(ftoi(ss * by + 16384.0'f32)) * 5.0'f32
    let ry = self.rightArm.rot.y + by
    self.rightArm.rot.y = ry
    self.leftArm.rot.y = self.leftArm.rot.y + by
    self.leftArm.rot.x = by + self.leftArm.rot.x
    var q = 1.0'f32 - at
    q = q * q
    let atIdx = ftoi(pi * at * ss)
    self.rightArm.rot.x = mthTable(ftoi(ss * pi * (1.0'f32 - q * q))) * -1.2'f32 + self.rightArm.rot.x +
      mthTable(atIdx) * 0.75'f32 * (self.head.rot.x + -0.7'f32)
    self.rightArm.rot.y = s1 * 0.4'f32 + ry
    if (cast[uint32](self.skinAdjustments.unk0) and 0x20) != 0 and not (big > self.unk10d0) and feq(at, 0.0):
      self.rightArm.rot.z = mthTable(atIdx) * 0.4'f32
  if not self.sneaking:
    self.body.rot.x = 0
    flags = cast[uint32](self.skinAdjustments.unk0)
  else:
    flags = cast[uint32](self.skinAdjustments.unk0)
    var d: float32
    if (flags and 0x200) == 0:
      self.body.rot.x = 0.5
      self.rightArm.rot.x = self.rightArm.rot.x + 0.4'f32
      self.leftArm.rot.x = 0.4'f32 + self.leftArm.rot.x
      d = 4.0
    else:
      self.body.rot.x = -0.5
      self.rightArm.rot.x = self.rightArm.rot.x + 0.4'f32
      self.leftArm.rot.x = 0.4'f32 + self.leftArm.rot.x
      d = -4.0
    rlPos.z = rlPos.z + d
    llPos.z = llPos.z + d
    hdPos.y = hdPos.y + 1.0'f32
    rlPos.y = rlPos.y + -3.0'f32
    llPos.y = llPos.y + -3.0'f32
  let w = mthTable(ftoi(0.09'f32 * bob * ss + 16384.0'f32)) * 0.05'f32 + 0.05'f32
  let u = 0.05'f32 * mthTable(ftoi(bob * 0.067'f32 * ss))
  self.rightArm.rot.z = self.rightArm.rot.z + w
  self.leftArm.rot.z = self.leftArm.rot.z - w
  if (flags and 0xc) == 0:
    self.leftLeg.rot.x = self.leftLeg.rot.x - u
  if self.bowAndArrow:
    self.rightArm.rot.y = -0.1'f32 + self.head.rot.y
    self.leftArm.rot.y = self.head.rot.y + 0.5'f32
    let t = self.head.rot.x - pi * 0.5'f32
    self.rightArm.rot.z = w
    self.leftArm.rot.z = -w
    self.rightArm.rot.x = t + u
    self.leftArm.rot.x = t - u
  if self.riding:
    let o = self.waist.getOrigin()
    let dy = 12.0'f32 - o.y
    bdPos.x = bdPos.x - o.x
    hdPos.x = hdPos.x - o.x
    raPos.x = raPos.x - o.x
    laPos.x = laPos.x - o.x
    rlPos.x = rlPos.x - o.x
    llPos.x = llPos.x - o.x
    bdPos.y = bdPos.y + dy
    bdPos.z = bdPos.z - o.z
    hdPos.y = hdPos.y + dy
    hdPos.z = hdPos.z - o.z
    raPos.y = raPos.y + dy
    laPos.y = laPos.y + dy
    rlPos.y = rlPos.y + dy
    llPos.y = llPos.y + dy
    raPos.z = raPos.z - o.z
    laPos.z = laPos.z - o.z
    rlPos.z = rlPos.z - o.z
    llPos.z = llPos.z - o.z
  let p = self.useItemStartupProgress
  if not (0.0'f32 >= p):
    self.rightArm.rot.x = HumanoidModel.ARM_ANGLE_X_USE_ITEM_STARTUP * p + self.rightArm.rot.x
    self.rightArm.rot.y = HumanoidModel.ARM_ANGLE_Y_USE_ITEM_STARTUP * p + self.rightArm.rot.y
    self.rightArm.rot.z = p * HumanoidModel.ARM_ANGLE_Z_USE_ITEM_STARTUP + self.rightArm.rot.z
  if not (0.0'f32 >= self.useItemIntervalProgress):
    self.rightArm.rot.x = self.useItemIntervalProgress * HumanoidModel.ARM_ANGLE_X_USE_ITEM_INTERVAL + self.rightArm.rot.x
  self.rightArm.pos = raPos
  self.leftArm.pos = laPos
  self.rightLeg.pos = rlPos
  self.leftLeg.pos = llPos
  self.head.pos = hdPos
  self.body.pos = bdPos
  Model.copyModelPart(self.head, self.hat)
