import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: EnderDragonRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr) {.impl: "enderdragonrenderer_construct".} =
  let model = newEnderDragonModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/dragon/dragon"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/dragon/dragon"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/dragon/dragon_exploding"), false)
  self.textures[2] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/endercrystal/endercrystal_beam"), false)
  let group = MceRenderMaterialGroup.switchable
  self.materials[0] = newMceMaterialPtr(group, "entity_dissolve_layer0")
  self.materials[1] = newMceMaterialPtr(group, "entity_dissolve_layer1")

proc setupRotations(self: EnderDragonRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "enderdragonrenderer_setupRotations".} =
  let dragon = EnderDragon(entity)
  let yaw = dragon.getLatencyPos(7'i32, partialTicks)[0]
  let nearY = dragon.getLatencyPos(5'i32, partialTicks)[1]
  let farY = dragon.getLatencyPos(10'i32, partialTicks)[1]
  glmRotate(matrix, -yaw, 0, 1, 0)
  glmRotate(matrix, (nearY - farY) * 10'f32, 1, 0, 0)
  for i in 0 .. 3:
    matrix.m[12 + i] = matrix.m[8 + i] + matrix.m[12 + i]

proc render(self: EnderDragonRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "enderdragonrenderer_render".} =
  self.model.activeMaterial = addr self.unk58
  if 1 < Mob(entity).deathTime:
    self.model.activeMaterial = addr self.materials[0]
    self.renderModel(self.model, self.textures[1], entity, pos, yaw, partialTicks)
    self.model.activeMaterial = addr self.materials[1]
  self.renderModel(self.model, self.skin, entity, pos, yaw, partialTicks)

proc getOverlayColor(self: EnderDragonRenderer, entity: Entity, partialTicks: float32): Color {.impl: "enderdragonrenderer_getOverlayColor".} =
  if self.model.activeMaterial == addr(self.materials[0]) and 1 < Mob(entity).deathTime:
    let alpha = (float32(Mob(entity).deathTime) + partialTicks) * -0.01'f32 + 2.3'f32
    return Color(r: 1'f32, g: 1'f32, b: 1'f32, a: alpha)
  EntityShaderManager_getOverlayColor(self, entity, partialTicks)

proc renderEffects(self: EnderDragonRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "enderdragonrenderer_renderEffects".} =
  let crystal = EnderDragon(entity).getNearestCrystal()
  if crystal != nil:
    let own = entity.getInterpolatedPosition(partialTicks)
    let offX = pos.x - own.x
    let offY = pos.y - own.y
    let offZ = pos.z - own.z
    let ownAgain = entity.getInterpolatedPosition(partialTicks)
    let start = Vec3(x: ownAgain.x + offX, y: ownAgain.y + offY, z: ownAgain.z + offZ)
    let crystalPos = crystal.getInterpolatedPosition(partialTicks)
    let finish = Vec3(x: offX + crystalPos.x, y: offY + crystalPos.y, z: offZ + crystalPos.z)
    let tessellator = Tessellator.instance
    EnderCrystalRenderer.tessellateCrystalBeam(tessellator, start, finish)
    let uvAnim = Vec4(
      x: 0'f32,
      y: (float32(entity.tickCount) + partialTicks) * 0.01'f32,
      z: 1'f32,
      w: 1'f32)
    EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, uvAnim)
    var beam = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_beam")
    tessellator.draw(beam, self.textures[2])
    destruct(beam)
  let deathTime = Mob(entity).deathTime
  if deathTime < 2:
    return
  var time = float32(deathTime) + partialTicks
  let progress = 0.005'f32 * time
  let late = 0.012499999'f32 * time + -1.5'f32
  var fade = if 0.8'f32 < progress: late else: 0.5'f32
  var over = -0.95'f32 + fade
  if not (over > 0'f32):
    over = 0'f32
  fade = maxss(over * -20'f32 + fade, 0'f32)
  var random = seededRandom(0x1b0'u32)
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  block:
    let m = mref.deref()
    let half = entity.height * 0.5'f32
    for i in 0 .. 3:
      m.m[12 + i] = half * m.m[4 + i] + m.m[12 + i]
  let count = (progress * progress + progress) * 30'f32
  if 0'f32 < count:
    fade = fade * fade
    time = time * 0.45'f32
    let reachBase = 10'f32 * fade + 5'f32
    var index = 1'i32
    while true:
      glmRotate(mref.deref()[], random.nextFloat01() * 360'f32, 1, 0, 0)
      glmRotate(mref.deref()[], random.nextFloat01() * 360'f32, 0, 1, 0)
      glmRotate(mref.deref()[], random.nextFloat01() * 360'f32, 0, 0, 1)
      glmRotate(mref.deref()[], random.nextFloat01() * 360'f32, 1, 0, 0)
      glmRotate(mref.deref()[], random.nextFloat01() * 360'f32, 0, 1, 0)
      glmRotate(mref.deref()[], random.nextFloat01() * 360'f32 + time, 0, 0, 1)
      let reach = random.nextFloat01() * 20'f32 + reachBase
      let width = random.nextFloat01() + fade
      let tip = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
      let back = -0.5'f32 - width
      let left = Vec3(x: -1.7319999933242798'f32 * width + -0.8659999966621399'f32, y: reach, z: back)
      let right = Vec3(x: width * 1.7319999933242798'f32 + 0.8659999966621399'f32, y: reach, z: back)
      let front = Vec3(x: 0'f32, y: reach, z: width + width + 1'f32)
      let tessellator = Tessellator.instance
      tessellator.begin(McePrimitiveMode(2), 9'i32)
      tessellator.normal(0'f32, 1'f32, 0'f32)
      tessellator.color(1'f32, 1'f32, 1'f32, fade)
      tessellator.vertexUV(tip, 0'f32, 0'f32)
      tessellator.color(1'f32, 0'f32, 1'f32, 0'f32)
      tessellator.vertexUV(left, 0'f32, 0'f32)
      tessellator.color(1'f32, 0'f32, 1'f32, 0'f32)
      tessellator.vertexUV(right, 0'f32, 0'f32)
      tessellator.color(1'f32, 1'f32, 1'f32, fade)
      tessellator.vertexUV(tip, 0'f32, 0'f32)
      tessellator.color(1'f32, 0'f32, 1'f32, 0'f32)
      tessellator.vertexUV(right, 0'f32, 0'f32)
      tessellator.color(1'f32, 0'f32, 1'f32, 0'f32)
      tessellator.vertexUV(front, 0'f32, 0'f32)
      tessellator.color(1'f32, 1'f32, 1'f32, fade)
      tessellator.vertexUV(tip, 0'f32, 0'f32)
      tessellator.color(1'f32, 0'f32, 1'f32, 0'f32)
      tessellator.vertexUV(front, 0'f32, 0'f32)
      tessellator.color(1'f32, 0'f32, 1'f32, 0'f32)
      tessellator.vertexUV(left, 0'f32, 0'f32)
      EntityShaderManager(self).setupShaderParameters(entity, Color.WHITE, Color.NIL, partialTicks, false)
      var additive = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_beam_additive")
      tessellator.draw(additive)
      destruct(additive)
      let drawn = float32(index)
      inc index
      if drawn >= count:
        break
  destruct(mref)

proc destruct(self: EnderDragonRenderer) {.impl: "enderdragonrenderer_destruct".} =
  destruct(self.materials[1])
  destruct(self.materials[0])
  destruct(self.textures[2])
  destruct(self.textures[1])
  destruct(self.textures[0])
  MobRenderer_destruct(self)
