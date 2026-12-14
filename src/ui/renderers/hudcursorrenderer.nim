import api

proc construct(self: HudCursorRenderer) {.impl: "hudcursorrenderer_construct".} =
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_crosshair")
  self.texture = newMceTexturePtr()

proc destruct(self: HudCursorRenderer) {.impl: "hudcursorrenderer_destruct".} = discard

proc clone(self: HudCursorRenderer): UICustomRenderer {.impl: "hudcursorrenderer_clone".} = newHudCursorRenderer()

proc render(self: HudCursorRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudcursorrenderer_render".} =
  if client.isARVRClient() or client.getOptions().getHideGui():
    return
  let renderer = ScreenRenderer.singleton()
  if self.texture.get() == nil:
    var loaded = newMceTexturePtr(client.getTextures(), ResourceLocation(path: "textures/gui/icons"), false)
    self.texture.assign(loaded)
    destruct(loaded)
  var selected: ItemInstance
  construct(selected, client.getLocalPlayer().getSelectedItem()[])
  let bow = Item.mBow
  let inUse = client.getLocalPlayer().getItemInUse()[].item
  if not client.getInput().useFreeformPickDirection() or (selected.item == bow and selected.item == inUse):
    let width = owner.getSize().x
    let height = owner.getSize().y
    let screenWidth = client.getGuiData().getScreenWidth()
    let screenHeight = client.getGuiData().getScreenHeight()
    let x = (float32(screenWidth) - width) * 0.5'f32
    let y = (float32(screenHeight) - height) * 0.5'f32
    renderer[].blit(self.texture, x, y, 0'i32, 0'i32, width, height, 0'i32, 0'i32, addr self.material)
    renderAabb = initRectangleArea(x, y, width + x, height + y, true)
