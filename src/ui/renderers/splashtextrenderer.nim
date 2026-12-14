import gamemath
import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: SplashTextRenderer) {.impl: "splashtextrenderer_construct".} =
  self.splashIndex = -1
  self.elapsed = 0.0
  self.unk10 = false

proc destruct(self: SplashTextRenderer) {.impl: "splashtextrenderer_destruct".} = discard

proc clone(self: SplashTextRenderer): UICustomRenderer {.impl: "splashtextrenderer_clone".} = newSplashTextRenderer()

proc render(self: SplashTextRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "splashtextrenderer_render".} =
  if not self.unk10:
    SplashTextRenderer.mSplashes = self.loadSplashes(ResourceLocation(path: "splashes.json"))
    self.unk10 = true
  if SplashTextRenderer.mSplashes.len != 0:
    var index = cast[uint32](self.splashIndex)
    if index == 0xffffffff'u32:
      var random: Random
      construct(random)
      index = 0
      let count = uint32(SplashTextRenderer.mSplashes.len)
      if count != 0:
        index = random.genrand_int32() mod count
      self.splashIndex = cast[int32](index)
    let splash = SplashTextRenderer.mSplashes[int(index)]
    self.elapsed = self.elapsed + client.getServerData().lastFrameDuration
    let wave = float32(sin(self.elapsed * cast[float64](0x401ce353fdf3b640'u64)))
    let square = wave * wave
    let pulse = square * square * 0.06'f32 + 1.3'f32
    let length = client.getFont().getLineLength(splash, 1.0'f32, false)
    let fit = 100.0'f32 / (float32(length) + 32.0'f32)
    let position = owner.getPosition()
    client.getFont().drawTransformed(splash, position.x, position.y, Color.YELLOW, -20.0'f32, fit * pulse, true,
      float32(AppPlatform.singleton().getScreenWidth()) * 0.3125'f32)
    renderAabb = owner.getAABB()

proc loadSplashes(self: SplashTextRenderer, location: ResourceLocation): seq[string] {.impl: "splashtextrenderer_loadSplashes".} =
  var root = jsonNull()
  var text = ""
  discard Resource.load(location, text)
  if jsonParse(text, root, true):
    for splash in mget(root, "splashes"):
      result.add splash.asString("")
