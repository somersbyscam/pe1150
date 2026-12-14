import api

proc construct(self: BackgroundRenderer) {.impl: "backgroundrenderer_construct".} = discard

proc destruct(self: BackgroundRenderer) {.impl: "backgroundrenderer_destruct".} = discard

proc clone(self: BackgroundRenderer): UICustomRenderer {.impl: "backgroundrenderer_clone".} = newBackgroundRenderer()

proc render(self: BackgroundRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "backgroundrenderer_render".} =
  let renderer = ScreenRenderer.singleton()
  let width = client.getUIWidth()
  let height = client.getUIHeight()
  renderer[].fill(0'i32, 0'i32, width, height, Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: cast[float32](0x3efeff00'u32)))
  let screenWidth = client.getGuiData().getScreenWidth()
  let screenHeight = client.getGuiData().getScreenHeight()
  renderAabb.set(0.0'f32, 0.0'f32, float32(screenWidth), float32(screenHeight))
