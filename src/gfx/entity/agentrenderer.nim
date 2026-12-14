import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: AgentRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator) {.impl: "agentrenderer_construct".} =
  let model = newAgentModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/agent"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)

proc render(self: AgentRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "agentrenderer_render".} =
  let agent = Agent(entity)
  let data = addr agent.getRenderData()
  let now = getTimeMs()
  var step = float32(now -% data.lastTimeMs) * 0.004000000189989805'f32
  data.lastTimeMs = now
  step = step * agent.getMoveSpeedScalar()
  var mref = worldStack().push()
  let bob = self.getBob(Mob(entity), partialTicks)
  let wave = mthTable(ftoi(bob * 0.1'f32 * agent.getMoveSpeedScalar() * mthSinScale()))
  block:
    let m = mref.deref()
    let lift = (wave + 1'f32) * 0.07'f32 * data.hover
    for i in 0 .. 3:
      m.m[12 + i] = lift * m.m[4 + i] + m.m[12 + i]
  if agent.isIdling() and agent.isHovering():
    let raised = step + data.hover
    data.hover = if raised > 1'f32: 1'f32 else: raised
  else:
    let lowered = data.hover - step
    data.hover = if lowered >= 0'f32: lowered else: 0'f32
  let skin = addr self.getSkinPtr(entity)
  MobRenderer(self).renderModel(self.model, skin[], entity, pos, yaw, partialTicks)
  destruct(mref)

proc additionalRendering(self: AgentRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "agentrenderer_additionalRendering".} =
  let carried = mob.getCarriedItem()
  if not carried.valid or carried.item == nil or carried[].isNull():
    return
  if mob.isInvisible():
    return
  var mref = worldStack().push()
  let arm = addr AgentModel(model).rightArm
  matTranslate(mref.deref()[], arm.pos.x * 0.0625'f32, arm.pos.y * 0.0625'f32, 0.0625'f32 * arm.pos.z)
  glmRotate(mref.deref()[], arm.rot.x * mthRadDeg() + 5'f32, 1, 0, 0)
  let held = carried.item
  var scale = 0.375'f32
  if carried.blockObj != nil and
      BlockTessellator.canRender(BlockGraphics.mBlocks[carried.blockObj.blockId.value].getBlockShape()):
    block:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[4 + i] * 0.37'f32 + m.m[12 + i] + m.m[8 + i] * -0.25'f32
    glmRotate(mref.deref()[], 190'f32, 1, 0, 0)
    glmRotate(mref.deref()[], 40'f32, 0, 1, 0)
    scale = 0.27'f32
  elif held == Item.mBow:
    block:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[8 + i] * -0.3'f32 + m.m[i] * 0.15'f32 + m.m[12 + i] + m.m[4 + i] * 0.45'f32
    glmRotate(mref.deref()[], 60'f32, 1, 0, 0)
    glmRotate(mref.deref()[], 40'f32, 0, 1, 0)
  elif held == Item.mFishingRod or held == Item.mCarrotOnAStick:
    block:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[i] * 0.05'f32 + m.m[12 + i] + m.m[4 + i] * 0.45'f32
    glmRotate(mref.deref()[], -155'f32, 1, 0, 0)
    glmRotate(mref.deref()[], 40'f32, 0, 1, 0)
  elif held == nil or not held.isHandEquipped():
    block:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[8 + i] * -0.1'f32 + m.m[i] * 0.23'f32 + m.m[12 + i] + m.m[4 + i] * 0.35'f32
    glmRotate(mref.deref()[], -70'f32, 1, 0, 0)
  else:
    block:
      let m = mref.deref()
      for i in 0 .. 3:
        m.m[12 + i] = m.m[8 + i] * -0.15'f32 + m.m[i] * -0.1'f32 + m.m[12 + i] + m.m[4 + i] * 0.5'f32
    glmRotate(mref.deref()[], -110'f32, 1, 0, 0)
    glmRotate(mref.deref()[], 220'f32, 0, 1, 0)
  matScale(mref.deref()[], scale)
  self.dispatcher.getItemInHandRenderer().renderItem(mob, carried[], false, a2, false, true)
  self.dispatcher.getItemInHandRenderer().renderItem(mob, carried[], true, a2, false, true)
  destruct(mref)

proc destruct(self: AgentRenderer) {.impl: "agentrenderer_destruct".} =
  MobRenderer_destruct(self)
