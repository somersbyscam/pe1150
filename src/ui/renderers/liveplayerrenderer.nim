import gamemath
import api
import game/components/componentstypes
import gfx/models/gfxmodelstypes
import ui/core/uicoretypes

proc construct(self: LivePlayerRenderer) {.impl: "liveplayerrenderer_construct".} = discard

proc destruct(self: LivePlayerRenderer) {.impl: "liveplayerrenderer_destruct".} = discard

proc clone(self: LivePlayerRenderer): UICustomRenderer {.impl: "liveplayerrenderer_clone".} = newLivePlayerRenderer()

proc render(self: LivePlayerRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "liveplayerrenderer_render".} =
  var world = MatrixStack.World.push()
  let x = owner.getPosition().x
  let y = owner.getPosition().y
  let mouseX = cast[int16](Mouse.getX() and 0xffff)
  let mouseScaleX = GuiData.getInvGuiScale()
  let mouseY = cast[int16](Mouse.getY() and 0xffff)
  let mouseScaleY = GuiData.getInvGuiScale()
  let bag = owner.getPropertyBag()
  var lookAtCursor = false
  if not isNull(bag.bag.json) and isObject(bag.bag.json):
    let item = jsonGet(bag.bag.json, "#look_at_cursor")
    if isBool(item[]):
      lookAtCursor = asBool(item[], false)
  var lookX = 0.0'f32
  var lookY = 0.0'f32
  if lookAtCursor:
    if ord(client.getInput().getCurrentInputMode()) == 1:
      lookX = x - mouseScaleX * float32(mouseX)
      lookY = y - mouseScaleY * float32(mouseY)
  if client.isARVRClient():
    lookY = 0.0'f32
    lookX = 0.0'f32
    if client.getGameRenderer().unk274:
      let renderer = client.getGameRenderer()
      let cursorX = renderer.unk108
      let cursorY = renderer.unk10c
      let uiWidth = client.getUIWidth()
      let uiHeight = client.getUIHeight()
      let scaleX = GuiData.getInvGuiScale()
      let scaleY = GuiData.getInvGuiScale()
      lookX = x - ((cursorX * 0.5'f32 + 0.5'f32) * float32(uiWidth)) * scaleX
      lookY = y - ((cursorY * 0.5'f32 + 0.5'f32) * float32(uiHeight)) * scaleY
  block:
    let m = world.deref()
    for i in 0 .. 3:
      m.m[12 + i] = ((m.m[8 + i] * -50.0'f32 + x * m.m[i]) + m.m[12 + i]) + y * m.m[4 + i]
  let size = owner.getSize().x
  matScale(world.deref()[], -size, size, size)
  glmRotate(world.deref()[], 180.0'f32, 0, 0, 1)
  let player = client.getLocalPlayer()
  let savedRot = player.rot
  let savedBody = player.yBodyRot
  let savedBodyOld = player.yBodyRotOld
  let savedHead = player.yHeadRot
  let savedHeadOld = player.yHeadRotOld
  const lookScale = cast[float32](0x3ccccccd'u32)
  let pitch = arctan(lookY * lookScale) * -20.0'f32
  glmRotate(world.deref()[], pitch, 1, 0, 0)
  let turn = arctan(lookX * lookScale)
  let bodyYaw = 20.0'f32 * turn
  player.yBodyRot = bodyYaw
  player.yBodyRotOld = bodyYaw
  player.rot.y = turn * 40.0'f32
  if player.isRiding():
    if player.getRide().inheritRotationWhenRiding:
      player.rot.y = player.rot.y + -90.0'f32
  player.rot.x = pitch
  player.yHeadRot = player.rot.y
  player.yHeadRotOld = player.rot.y
  let entityRenderer = EntityRenderDispatcher.getInstance().getRenderer(Entity(player))
  if entityRenderer != nil:

    MobRenderer(entityRenderer).unk88 = true
    EntityRenderDispatcher.getInstance().render(player, Vec3.ZERO, 0.0'f32, 1.0'f32)
    MobRenderer(entityRenderer).unk88 = false
  player.rot = savedRot
  player.yBodyRot = savedBody
  player.yBodyRotOld = savedBodyOld
  player.yHeadRot = savedHead
  player.yHeadRotOld = savedHeadOld
  renderAabb = owner.getAABB()
  destruct(world)
