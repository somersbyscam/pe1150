import gamemath
import api
import uirendererstypes
import gfx/models/gfxmodelstypes
import gfx/render/gfxrendertypes

proc construct(self: LiveHorseRenderer) {.impl: "livehorserenderer_construct".} = discard

proc destruct(self: LiveHorseRenderer) {.impl: "livehorserenderer_destruct".} = discard

proc clone(self: LiveHorseRenderer): UICustomRenderer {.impl: "livehorserenderer_clone".} = newLiveHorseRenderer()

proc render(self: LiveHorseRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "livehorserenderer_render".} =
  renderAabb = owner.getAABB()
  let uiWidth = client.getUIWidth()
  let widthScale = GuiData.getInvGuiScale()
  let uiHeight = client.getUIHeight()
  let heightScale = GuiData.getInvGuiScale()
  var projection = MatrixStack.Projection.push()
  let height = float32(cvttss2si32(float32(uiHeight) * heightScale))
  let width = float32(cvttss2si32(float32(uiWidth) * widthScale))
  block:
    let m = projection.deref()
    m.m = [2'f32 / width, 0, 0, 0,
      0, 2'f32 / height, 0, 0,
      0, 0, cast[float32](0xbb031270'u32), 0,
      -1, -1, cast[float32](0xbf800002'u32), 1]
  let x = owner.getPosition().x
  let y = owner.getPosition().y
  let mouseX = cast[int16](Mouse.getX() and 0xffff)
  let mouseScaleX = GuiData.getInvGuiScale()
  let mouseY = cast[int16](Mouse.getY() and 0xffff)
  let mouseScaleY = GuiData.getInvGuiScale()
  let size = owner.getSize().x
  var world = MatrixStack.World.pushIdentity()
  var view = MatrixStack.View.pushIdentity()
  let inputMode = ord(client.getInput().getCurrentInputMode())
  let arvr = client.isARVRClient()
  block:
    let m = world.deref()
    let lift = height - y
    for i in 0 .. 3:
      m.m[12 + i] = ((m.m[8 + i] * -250'f32 + x * m.m[i]) + m.m[12 + i]) + lift * m.m[4 + i]
  matScale(world.deref()[], size)
  var id = -1'i64
  var proceed = true
  let bag = owner.getPropertyBag()
  if bag.bag.has("#entity_id"):
    proceed = (Util.toInt(bagString(bag, "#entity_id"), id) == 0)
  if proceed:
    let entity = client.getLocalPlayer().getLevel().fetchEntity(EntityUniqueID(id: id), false)
    if entity != nil and entity.hasCategory(EntityCategory(2)):
      let mob = Mob(entity)
      let savedRot = mob.rot
      let savedBody = mob.yBodyRot
      let savedBodyOld = mob.yBodyRotOld
      let savedHead = mob.yHeadRot
      let savedHeadOld = mob.yHeadRotOld
      mob.rot.x = 0'f32
      mob.rot.y = 0'f32
      var lookY = 1'f32
      var lookX = 3'f32
      if inputMode == 1:
        lookY = (mouseScaleY * float32(mouseY) - y) * cast[float32](0x3ccccccd'u32)
        lookX = (mouseScaleX * float32(mouseX) - x) * cast[float32](0x3ccccccd'u32)
      if arvr:
        lookY = 1'f32
        lookX = 3'f32
      var pitch = arctan(lookY)
      var yaw = arctan(lookX)
      mob.yBodyRotOld = 0'f32
      mob.yBodyRot = 0'f32
      mob.yHeadRotOld = 0'f32
      mob.yHeadRot = 0'f32
      pitch = pitch * 20'f32
      yaw = yaw * -20'f32
      glmRotate(world.deref()[], pitch, 1, 0, 0)
      mob.yBodyRot = yaw
      mob.yBodyRotOld = yaw
      mob.yHeadRot = yaw
      mob.yHeadRotOld = yaw
      mob.rot.y = yaw
      mob.rot.x = pitch
      let renderer = EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(mob.unkf4))
      if renderer != nil:
        MobRenderer(renderer).unk88 = true
        EntityRenderDispatcher.getInstance().render(mob, Vec3.ZERO, 0'f32, 1'f32)
        MobRenderer(renderer).unk88 = false
      mob.rot = savedRot
      mob.yBodyRot = savedBody
      mob.yBodyRotOld = savedBodyOld
      mob.yHeadRot = savedHead
      mob.yHeadRotOld = savedHeadOld
  destruct(view)
  destruct(world)
  destruct(projection)
