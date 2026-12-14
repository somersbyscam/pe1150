import gamemath
import api
import gfxentitytypes
import ../models/gfxmodelstypes

proc wrapDegrees(angle: float32): float32 =
  var f = angle
  if not (f < 180'f32):
    f = f + -360'f32
  if f < -180'f32:
    f = f + 360'f32
  f

proc construct(self: MobRenderer, dispatcher: EntityRenderDispatcher, model: Model, skin: MceTexturePtr, shadowRadius: float32) {.impl: "mobrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, skin.getGroup(), false)
  self.unk88 = false
  self.model = model
  self.skin = newMceTexturePtr(skin)
  self.leadMat = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_lead_base")
  self.unkb4 = 0
  self.unkb0 = 0
  self.unkbc = 0
  self.unkb8 = 0
  self.unkc4 = 0
  self.unkc0 = 0
  self.armor = nil
  self.unkc8 = 0
  self.comfortMove.unk0 = 3
  self.comfortMove.enabled = true

proc destruct(self: MobRenderer) {.impl: "mobrenderer_destruct".} =
  destruct(self.leadMat)
  destruct(self.skin)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  EntityRenderer_destruct(self)

proc setArmor(self: MobRenderer, armor: Model) {.impl: "mobrenderer_setArmor".} =
  self.armor = armor

proc getSkinPtr(self: MobRenderer, entity: Entity): var MceTexturePtr {.impl: "mobrenderer_getSkinPtr".} =
  self.skin

proc getArmor(self: MobRenderer): Model {.impl: "mobrenderer_getArmor".} =
  self.armor

proc render(self: MobRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "mobrenderer_render".} =
  self.renderModel(self.model, self.getSkinPtr(entity), entity, pos, yaw, partialTicks)

proc renderModel(self: MobRenderer, model: Model, skin: var MceTexturePtr, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "mobrenderer_renderModel".} =
  let mob = Mob(entity)
  model.activeTexture = addr skin
  var mref = worldStack().push()
  model.attackTime = self.getAttackAnim(mob, partialTicks)
  model.riding = entity.isRiding()
  model.young = entity.isBaby()
  var prev = mob.yBodyRotOld
  var delta = wrapDegrees((mob.yBodyRot - prev) mod 360'f32)
  self.unkc0 = delta * partialTicks + prev
  prev = mob.yHeadRotOld
  delta = wrapDegrees((mob.yHeadRot - prev) mod 360'f32)
  self.unkbc = delta * partialTicks + prev
  if entity.isRiding():
    if entity.ride.hasCategory(EntityCategory(2)):
      let vehicle = Mob(entity.ride)
      let vehiclePrev = vehicle.yBodyRotOld
      let vehicleDelta = wrapDegrees((vehicle.yBodyRot - vehiclePrev) mod 360'f32)
      let head = self.unkbc
      var diff = wrapDegrees((head - (vehicleDelta * partialTicks + vehiclePrev)) mod 360'f32)
      diff = minss(maxss(diff, -85'f32), 85'f32)
      let base = head - diff
      if 2500'f32 < diff * diff:
        self.unkc0 = diff * 0.2'f32 + base
      else:
        self.unkc0 = base
  if entity.getStatusFlag(EntityFlags(0x26)):
    self.unkc0 = mthTable(ftoi(float32(entity.tickCount) * 3.25'f32 * mthSinScale() + 16384'f32)) * 0.25'f32 * Math.PI + self.unkc0
  let rot = entity.getInterpolatedRotation(partialTicks)
  self.unkc4 = rot.x
  var heightAdjust = 0'f32
  if self.unk88:
    entity.unke0 = true
    heightAdjust = model.getHeightAdjustment()
  let offset = Vec3(x: pos.x, y: (-heightAdjust - entity.heightOffset) + pos.y, z: pos.z)
  self.setupPosition(entity, offset, mref.deref()[])
  let bob = self.getBob(mob, partialTicks)
  self.unkb8 = bob
  self.setupRotations(entity, bob, self.unkc0, mref.deref()[], partialTicks)
  self.unkc8 = 0.0625'f32
  let top = mref.deref()
  for i in 0 .. 7:
    top.m[i] = -top.m[i]
  self.unkc8 = entity.getEntityData().getFloat(0x27) * self.unkc8
  self.setupScale(mob, mref.deref()[], partialTicks)
  let lift = self.unkc8 * -24'f32 + -0.0078125'f32
  for i in 0 .. 3:
    top.m[12 + i] = lift * top.m[4 + i] + top.m[12 + i]
  let swingNow = mob.walkAnimSpeed
  self.unkb4 = (swingNow - mob.walkAnimSpeedOld) * partialTicks + mob.walkAnimSpeedOld
  self.unkb0 = (-1'f32 + partialTicks) * swingNow + mob.unkd30
  if entity.isBaby():
    self.unkb0 = self.unkb0 * 1.5'f32
  if not (1'f32 >= self.unkb4):
    self.unkb4 = 1'f32
  self.setupShaderParameters(entity, partialTicks)
  if entity.shouldRender():
    model.prepareMobModel(mob, self.unkb0, self.unkb4, partialTicks)
    model.render(entity, self.unkb0, self.unkb4, self.unkb8, self.unkbc - self.unkc0, self.unkc4, self.unkc8)
    self.renderLayers(entity, partialTicks, self.unkb8, self.unkbc - self.unkc0, self.unkc4, self.unkc8)
  for slot in 0 .. 3:
    if self.prepareArmor(mob, ArmorSlot(slot), partialTicks) >= 0:
      let armor = self.armor
      if armor != nil:
        armor.riding = model.riding
        armor.young = model.young
        armor.attackTime = model.attackTime
      armor.prepareMobModel(mob, self.unkb0, self.unkb4, partialTicks)
      armor.render(entity, self.unkb0, self.unkb4, self.unkb8, self.unkbc - self.unkc0, self.unkc4, self.unkc8)
  self.additionalRendering(model, mob, partialTicks, self.unkb0, self.unkb4, self.unkb8, self.unkbc - self.unkc0, self.unkc4, self.unkc8)
  entity.unke0 = false
  destruct(mref)

proc renderDebug(self: MobRenderer, entity: Entity, options: Options) {.impl: "mobrenderer_renderDebug".} =
  var mref = worldStack().push()
  discard options.getDevRenderBoundingBoxes()
  if options.getDevRenderPaths() and Mob(entity).getNavigation() != nil:
    let path = Mob(entity).getNavigation().getPath()
    if path != nil and path.getSize() > 0:
      discard path.getIndex()
      var last = path.getPos(entity, 0'i32)
      last.y = last.y + 0.1'f32
      var i = 1'i32
      while i < path.getSize():
        var next = path.getPos(entity, i)
        next.y = next.y + 0.1'f32
        last = next
        i = i + 1
    let target = entity.getTarget()
    if target != nil:
      discard entity.getPos()
      discard entity.getHeadHeight()
      discard target.getPos()
      discard target.getHeadHeight()
  if options.getDevRenderCoordinateSystems():
    discard entity.getPos()
    discard entity.getInterpolatedRotation(0'f32)
    discard entity.getInterpolatedBodyRot(0'f32)
    discard entity.getInterpolatedRidingPosition(0'f32)
    for rider in entity.riders:
      discard rider.getInterpolatedRidingPosition(0'f32)
  if options.getDevRenderGoalState():
    var text = ""
    entity.buildDebugInfo(text)
    discard entity.getPos()
  destruct(mref)

proc setupPosition(self: MobRenderer, entity: Entity, pos: Vec3, matrix: var Matrix) {.impl: "mobrenderer_setupPosition".} =
  let m = matrix.m
  matrix.m[12] = pos.y * m[4] + m[12] + pos.z * m[8] + pos.x * m[0]
  matrix.m[13] = pos.y * m[5] + m[13] + pos.z * m[9] + pos.x * m[1]
  matrix.m[14] = pos.y * m[6] + m[14] + pos.z * m[10] + pos.x * m[2]
  matrix.m[15] = pos.y * m[7] + m[15] + pos.z * m[11] + pos.x * m[3]

proc setupRotations(self: MobRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "mobrenderer_setupRotations".} =
  let mob = Mob(entity)
  glmRotate(matrix, 180'f32 - self.unkc0, 0, 1, 0)
  if 0 < mob.deathTime:
    var fall = sqrt((partialTicks + -1'f32 + float32(mob.deathTime)) * 0.080000006'f32)
    if not (fall < 1'f32):
      fall = 1'f32
    glmRotate(matrix, fall * self.getFlipDegrees(mob), 0, 0, 1)
  let name = entity.getNameTag()
  if name == "Dinnerbone" or name == "Grumm":
    glmRotate(matrix, 180'f32, 0, 0, 1)
    let lift = -0.1'f32 - entity.height
    for i in 0 .. 3:
      matrix.m[12 + i] = lift * matrix.m[4 + i] + matrix.m[12 + i]

proc getAttackAnim(self: MobRenderer, mob: Mob, partialTicks: float32): float32 {.impl: "mobrenderer_getAttackAnim".} =
  mob.getAttackAnim(partialTicks)

proc getBob(self: MobRenderer, mob: Mob, partialTicks: float32): float32 {.impl: "mobrenderer_getBob".} =
  float32(mob.tickCount) + partialTicks

proc additionalRendering(self: MobRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "mobrenderer_additionalRendering".} =
  discard

proc prepareArmor(self: MobRenderer, mob: Mob, slot: ArmorSlot, partialTicks: float32): int32 {.impl: "mobrenderer_prepareArmor".} =
  -1

proc prepareCarriedItem(self: MobRenderer, model: Model, mob: Mob, item: ItemInstance) {.impl: "mobrenderer_prepareCarriedItem".} =
  discard

proc getFlipDegrees(self: MobRenderer, mob: Mob): float32 {.impl: "mobrenderer_getFlipDegrees".} =
  90.0'f32

proc setupScale(self: MobRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "mobrenderer_setupScale".} =
  discard

proc drawRopeRange(self: MobRenderer, first: int32, last: int32, a2: Vec3, a3: Vec3, a4: Vec3, points: RopePoints, texture: var MceTexturePtr, a7: float32, a8: ptr Vec3, a9: ptr Vec3) {.impl: "mobrenderer_drawRopeRange".} =
  let tessellator = Tessellator.instance
  if last - first != 0 and first <= last:
    let endU = if (last and 1) == 0: 0'f32 else: 1'f32
    for pass in 0 .. 1:
      var r = Matrix.IDENTITY
      glmRotate(r, float32(pass) * 90'f32, a4.x, a4.y, a4.z)
      tessellator.begin(McePrimitiveMode(3), (last - first) * 4)
      tessellator.normal(0'f32, 1'f32, 0'f32)
      let ax = r.m[8] * a2.z + r.m[0] * a2.x + r.m[12] + r.m[4] * a2.y
      let ay = r.m[9] * a2.z + r.m[1] * a2.x + r.m[13] + r.m[5] * a2.y
      let az = a2.z * r.m[10] + a2.x * r.m[2] + r.m[14] + a2.y * r.m[6]
      let bx = r.m[8] * a3.z + r.m[0] * a3.x + r.m[12] + r.m[4] * a3.y
      let by = r.m[9] * a3.z + r.m[1] * a3.x + r.m[13] + r.m[5] * a3.y
      let bz = r.m[10] * a3.z + r.m[2] * a3.x + r.m[14] + r.m[6] * a3.y
      let nx = -ax
      let ny = -ay
      let nz = -az
      if a8 != nil:
        let p = a8[]
        let offset = EntityRenderDispatcher.getOffset()
        tessellator.vertexUV(Vec3(x: (nx - bx) + (p.x - offset.x), y: (ny - by) + (p.y - offset.y), z: (nz - bz) + (p.z - offset.z)), 0'f32, 0'f32)
        tessellator.vertexUV(Vec3(x: bx + ax + (p.x - offset.x), y: by + ay + (p.y - offset.y), z: bz + az + (p.z - offset.z)), 0'f32, 1'f32)
      var i = first
      while i < last:
        let p = points.getInterpolated(cast[uint32](i), a7)
        let u = if (i and 1) == 0: 0'f32 else: 1'f32
        let offset = EntityRenderDispatcher.getOffset()
        tessellator.vertexUV(Vec3(x: (nx - bx) + (p.x - offset.x), y: (ny - by) + (p.y - offset.y), z: (nz - bz) + (p.z - offset.z)), u, 0'f32)
        tessellator.vertexUV(Vec3(x: (p.x - offset.x) + (bx + ax), y: (p.y - offset.y) + (by + ay), z: (p.z - offset.z) + (bz + az)), u, 1'f32)
        i = i + 1
      if a9 != nil:
        let p = a9[]
        let offset = EntityRenderDispatcher.getOffset()
        tessellator.vertexUV(Vec3(x: (nx - bx) + (p.x - offset.x), y: (ny - by) + (p.y - offset.y), z: (nz - bz) + (p.z - offset.z)), endU, 0'f32)
        tessellator.vertexUV(Vec3(x: ax + bx + (p.x - offset.x), y: ay + by + (p.y - offset.y), z: az + bz + (p.z - offset.z)), endU, 1'f32)
      if tessellator.forceTessellateIntercept():
        tessellator.triggerIntercept(self.leadMat, texture)
      else:
        tessellator.draw(self.leadMat, texture)

proc drawClassicLeash(self: MobRenderer, a: Vec3, b: Vec3, texture: var MceTexturePtr) {.impl: "mobrenderer_drawClassicLeash".} =
  let tessellator = Tessellator.instance
  let step = cast[float32](0x3d2aaaab'u32)
  let rise = cast[float32](0x3d638e39'u32)
  tessellator.begin(McePrimitiveMode(3), 0x30'i32)
  tessellator.normal(0'f32, 1'f32, 0'f32)
  for i in 0 .. 24:
    let t = float32(i) * step
    let u = if (i and 1) == 0: 0'f32 else: 1'f32
    let sag = (t * t + t) * 0.5'f32
    let h = (24'f32 - float32(i)) * rise
    tessellator.vertexUV(b.x * t + a.x, h + 0.125'f32 + b.y * sag + a.y, b.z * t + a.z, u, 0'f32)
    tessellator.vertexUV(a.x + 0.025'f32 + b.x * t, h + 0.15'f32 + a.y + sag * b.y, t * b.z + a.z, u, 1'f32)
  if tessellator.forceTessellateIntercept():
    tessellator.triggerIntercept(self.leadMat, texture)
  else:
    tessellator.draw(self.leadMat, texture)
  tessellator.begin(McePrimitiveMode(3), 0x30'i32)
  tessellator.normal(0'f32, 1'f32, 0'f32)
  for i in 0 .. 24:
    let t = float32(i) * step
    let u = if (i and 1) == 0: 0'f32 else: 1'f32
    let sag = (t * t + t) * 0.5'f32
    let h = (24'f32 - float32(i)) * rise
    tessellator.vertexUV(b.x * t + a.x, b.y * sag + a.y + (h + 0.15'f32), b.z * t + a.z, u, 0'f32)
    tessellator.vertexUV(a.x + 0.025'f32 + b.x * t, h + 0.125'f32 + a.y + sag * b.y, a.z + 0.025'f32 + t * b.z, u, 1'f32)
  if tessellator.forceTessellateIntercept():
    tessellator.triggerIntercept(self.leadMat, texture)
  else:
    tessellator.draw(self.leadMat, texture)

proc calcLeashOffset(self: MobRenderer, offset: var Vec3, a1: float32) {.impl: "mobrenderer_calcLeashOffset".} =
  let identity = Matrix.IDENTITY
  let angle = a1 * cast[float32](0x3c8efa35'u32)
  let c = cos(angle)
  let s = sin(angle)
  let negS = -s
  var turn = identity
  for i in 0 .. 3:
    turn.m[i] = negS * identity.m[8 + i] + identity.m[i] * c
    turn.m[8 + i] = c * identity.m[8 + i] + s * identity.m[i]
  var moved = identity
  translatePos(moved, offset.x, offset.y, offset.z)
  let combined = glmMul(turn, moved)
  offset = Vec3(x: combined.m[12], y: combined.m[13], z: combined.m[14])

proc getLeashPins(self: MobRenderer, entity: Entity, partialTicks: float32, a2: var Vec3, a3: var Vec3, a4: var Vec3, a5: var Vec3, a6: var Vec3) {.impl: "mobrenderer_getLeashPins".} =
  var holderId = entity.getRenderLeashHolder()
  var holder = entity.getLevel().fetchEntity(holderId, false)
  let rope = entity.leashRopeSystem
  if rope != nil:
    if holder == nil:
      holderId = rope.getEndPinEntity()
      holder = entity.getLevel().fetchEntity(holderId, false)
    else:
      rope.storeEndPinEntity(holderId)
  let bodyOld = Mob(entity).yBodyRotOld
  let angle = (bodyOld - Mob(entity).yBodyRot) * partialTicks - bodyOld
  a6 = self.model.getLeashOffsetPosition()
  self.calcLeashOffset(a6, angle)
  block:
    let old = entity.getPosOld()
    a2 = Vec3(
      x: (entity.pos.x - old.x) * partialTicks + old.x + a6.x,
      y: (entity.pos.y - old.y) * partialTicks + old.y + a6.y,
      z: (entity.pos.z - old.z) * partialTicks + old.z + a6.z)
  block:
    let old = entity.getPosOld()
    let dx = entity.pos.x - old.x
    let dy = entity.pos.y - old.y
    let dz = entity.pos.z - old.z
    a4 = Vec3(x: old.x + dx + dx + a6.x, y: old.y + dy + dy + a6.y, z: old.z + dz + dz + a6.z)
  if holder == nil:
    a5 = a2
    a3 = a2
    return
  var holderOld = holder.getPosOld()
  var holderNow = holder.pos
  var hand = Vec3()
  if EntityClassTree.isOfType(EntityType(holder.getEntityTypeId()), EntityType(0x400058)):
    hand.y = -0.25'f32
  else:
    let player = entity.getLevel().getPlayer(holderId)
    if player != nil:
      let swing = player.getTimeAlongSwing()
      let leash = entity.leashRopeSystem
      if swing < 2:
        leash.unk0 = false
      elif not leash.unk0:
        let strength = 0.15000000596046448'f32
        leash.addWave(RopeWave(
          force: Vec3(x: Vec3.UNIT_Y.x * strength, y: Vec3.UNIT_Y.y * strength, z: strength * Vec3.UNIT_Y.z),
          speed: 0.4'f32, damping: 0'f32, node: 0, distance: 0'f32, direction: 1))
        entity.leashRopeSystem.unk0 = true
      hand = Vec3(x: player.unk10ec, y: player.unk10f0, z: player.unk10f4)
      if player.isLocalPlayer():
        let local = LocalPlayer(player)
        if local.getClientInstance().isRealityFullVRMode():
          let holderVelocity = holder.velocity
          let holderPos = holder.pos
          self.comfortMove.tick(holderVelocity, holderPos, local.isFlying())
          let motionOld = local.getClientInstance().getOptions().getVRLinearMotion()
          let jumpOld = local.getClientInstance().getOptions().getVRLinearJump()
          let renderOld = self.comfortMove.getRenderPosition(partialTicks, holderOld, motionOld, jumpOld)
          let motionNow = local.getClientInstance().getOptions().getVRLinearMotion()
          let jumpNow = local.getClientInstance().getOptions().getVRLinearJump()
          let renderNow = self.comfortMove.getRenderPosition(partialTicks, holderNow, motionNow, jumpNow)
          holderOld = renderOld
          holderNow = renderNow

  let dx = holderNow.x - holderOld.x
  let dy = holderNow.y - holderOld.y
  let dz = holderNow.z - holderOld.z
  a3 = Vec3(
    x: holderOld.x + hand.x + dx * partialTicks,
    y: holderOld.y + hand.y + dy * partialTicks,
    z: holderOld.z + hand.z + partialTicks * dz)
  a5 = Vec3(
    x: dx + holderOld.x + hand.x + dx,
    y: dy + holderOld.y + hand.y + dy,
    z: dz + holderOld.z + hand.z + dz)

proc renderLeash(self: MobRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "mobrenderer_renderLeash".} =
  if entity.level == nil or entity.leashRopeSystem == nil or self.unk88:
    return
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
  var texture = self.textureGroup.getTexture(ResourceLocation(path: "textures/entity/lead_rope"), false)
  var mobPin: Vec3
  var holderPin: Vec3
  var mobNext: Vec3
  var holderNext: Vec3
  var offset: Vec3
  self.getLeashPins(entity, partialTicks, mobPin, holderPin, mobNext, holderNext, offset)
  if not RopeSystem.sEnabled:
    let origin = Vec3(x: offset.x + pos.x, y: offset.y + pos.y, z: offset.z + pos.z)
    let direction = Vec3(x: holderPin.x - mobPin.x, y: holderPin.y - mobPin.y, z: holderPin.z - mobPin.z)
    self.drawClassicLeash(origin, direction, texture)
  else:
    let lift = cast[float32](0x3fbaaaab'u32)
    mobPin.y = mobPin.y + lift
    mobNext.y = lift + mobNext.y
    holderPin.y = holderPin.y + 0.125'f32
    holderNext.y = 0.125'f32 + holderNext.y
    entity.leashRopeSystem.updatePins(mobNext, holderNext)
    let dx = holderPin.x - mobPin.x
    let dz = holderPin.z - mobPin.z
    var pointsRef = entity.leashRopeSystem.getPoints()
    if int32(pointsRef.points[].size()) > 1:
      let dy = holderPin.y - mobPin.y
      let length = sqrt(dz * dz + dx * dx + dy * dy)
      var direction: Vec3
      if not (length > cast[float32](0x34000000'u32)):
        direction = Vec3.UNIT_X
      else:
        let inv = 1'f32 / length
        direction = Vec3(x: dx * inv, y: dy * inv, z: inv * dz)
      let unitY = Vec3.UNIT_Y
      let zero = Vec3.ZERO
      var side = Vec3(
        x: unitY.z * direction.y - unitY.y * direction.z,
        y: unitY.x * direction.z - direction.x * unitY.z,
        z: direction.x * unitY.y - unitY.x * direction.y)
      if feq(side.x, zero.x) and feq(side.y, zero.y) and feq(side.z, zero.z):
        side = Vec3.UNIT_X
      var up = Vec3(
        x: direction.z * side.y - direction.y * side.z,
        y: direction.x * side.z - side.x * direction.z,
        z: side.x * direction.y - direction.x * side.y)
      let sideLength = sqrt(side.z * side.z + side.x * side.x + side.y * side.y)
      if cast[float32](0x38d1b717'u32) <= sideLength:
        let inv = 1'f32 / sideLength
        side = Vec3(x: side.x * inv, y: side.y * inv, z: side.z * inv)
      else:
        side = zero
      side = Vec3(x: side.x * 0.025'f32, y: side.y * 0.025'f32, z: side.z * 0.025'f32)
      let upLength = sqrt(up.z * up.z + up.x * up.x + up.y * up.y)
      if cast[float32](0x38d1b717'u32) <= upLength:
        let inv = 1'f32 / upLength
        up = Vec3(x: up.x * inv, y: up.y * inv, z: up.z * inv)
      else:
        up = zero
      up = Vec3(x: up.x * 0.025'f32, y: up.y * 0.025'f32, z: up.z * 0.025'f32)
      if not entity.leashRopeSystem.isCut():
        let count = int32(pointsRef.points[].size())
        self.drawRopeRange(0'i32, count, side, up, direction, pointsRef.points[], texture, partialTicks, addr mobPin, addr holderPin)
      else:
        let cut = int32(entity.leashRopeSystem.getCutNode())
        self.drawRopeRange(0'i32, cut - 1, side, up, direction, pointsRef.points[], texture, partialTicks, addr mobPin, nil)
        let count = int32(pointsRef.points[].size())
        self.drawRopeRange(cut, count, side, up, direction, pointsRef.points[], texture, partialTicks, nil, addr holderPin)
    destruct(pointsRef)
  destruct(texture)

proc renderLayers(self: MobRenderer, entity: Entity, a1: float32, a2: float32, a3: float32, a4: float32, a5: float32) {.impl: "mobrenderer_renderLayers".} =
  discard
