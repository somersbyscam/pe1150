import api
import uirendererstypes
import gfx/models/gfxmodelstypes
import gfx/render/gfxrendertypes

proc construct(self: EnchantingBookRenderer) {.impl: "enchantingbookrenderer_construct".} =
  self.shaderManager = newEntityShaderManager()
  self.model = newEnchantingBookModel()
  self.unk66c = false
  for i in 0 .. 5:
    self.unk670[i] = 0'f32

proc destruct(self: EnchantingBookRenderer) {.impl: "enchantingbookrenderer_destruct".} = discard

proc clone(self: EnchantingBookRenderer): UICustomRenderer {.impl: "enchantingbookrenderer_clone".} = newEnchantingBookRenderer()

func fraction(value: float32): float32 =
  var whole = cvttss2si32(value)
  if value < float32(whole):
    whole = whole -% 1
  value - float32(whole)

proc render(self: EnchantingBookRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "enchantingbookrenderer_render".} =
  template makeFullBlock(bits: uint32): float32 = cast[float32](bits)
  renderAabb = owner.getAABB()
  self.shaderManager.setupShaderParameters(1'f32, Color.NIL, false)
  let alpha = float32(client.getServerData().lastFrameDuration)
  let open = bagBool(owner.getPropertyBag(), "#open")
  var flip = self.unk670[0]
  var target = self.unk670[2]
  if open != self.unk66c:
    while true:
      let random = addr client.getLocalPlayer().random
      let first = int32(random[].genrand_int32() and 3'u32)
      let second = int32(random[].genrand_int32() and 3'u32)
      target = float32(first - second) + self.unk670[2]
      self.unk670[2] = target
      flip = self.unk670[0]
      if not (target + 1'f32 >= flip):
        break
      if not (flip >= target + -1'f32):
        break
  self.unk670[1] = flip
  self.unk670[5] = self.unk670[4]
  let fifth = makeFullBlock(0x3e4ccccd'u32)
  let minusFifth = makeFullBlock(0xbe4ccccd'u32)
  let opened = self.unk670[4] + (if open: fifth else: minusFifth)
  var openClamped = 0'f32
  if not (0'f32 > opened):
    openClamped = opened
  if 1'f32 < opened:
    openClamped = 1'f32
  self.unk670[4] = openClamped
  let pull = (target - flip) * makeFullBlock(0x3ecccccd'u32)
  var speed = minusFifth
  if not (minusFifth > pull):
    speed = pull
  if fifth < pull:
    speed = fifth
  let flipSpeed = (speed - self.unk670[3]) * makeFullBlock(0x3f666666'u32) + self.unk670[3]
  self.unk670[3] = flipSpeed
  self.unk670[0] = flipSpeed + flip
  let x = owner.getPosition().x
  let y = owner.getPosition().y
  var stack = MatrixStack.World.push()
  block:
    let m = stack.deref()
    for i in 0 .. 3:
      m.m[12 + i] = ((m.m[8 + i] * -100'f32 + x * m.m[i]) + m.m[12 + i]) + y * m.m[4 + i]
  let size = owner.getSize().x
  matScale(stack.deref()[], -size, size, size)
  glmRotate(stack.deref()[], 20'f32, 1, 0, 0)
  let openNow = (self.unk670[4] - self.unk670[5]) * alpha + self.unk670[5]
  let closed = 1'f32 - openNow
  block:
    let m = stack.deref()
    let tx = fifth * closed
    let ty = makeFullBlock(0x3dcccccd'u32) * closed
    let tz = 0.25'f32 * closed
    for i in 0 .. 3:
      m.m[12 + i] = ((tz * m.m[8 + i] + tx * m.m[i]) + m.m[12 + i]) + ty * m.m[4 + i]
  glmRotate(stack.deref()[], closed * -90'f32 + -90'f32, 0, 1, 0)
  glmRotate(stack.deref()[], 180'f32, 1, 0, 0)
  let flipNow = (self.unk670[0] - self.unk670[1]) * alpha + self.unk670[1]
  let leftSource = 0.25'f32 + flipNow
  let rightSource = flipNow + 0.75'f32
  var texture = client.getTextures().getTexture(ResourceLocation(path: "textures/entity/enchanting_table_book"), false)
  let leftPage = fraction(leftSource) * makeFullBlock(0x3fcccccd'u32) + makeFullBlock(0xbe99999a'u32)
  let rightPage = fraction(rightSource) * makeFullBlock(0x3fcccccd'u32) + makeFullBlock(0xbe99999a'u32)
  let left = if 1'f32 < leftPage: 1'f32 else: maxss(leftPage, 0'f32)
  let right = if 1'f32 < rightPage: 1'f32 else: maxss(0'f32, rightPage)
  let saved = self.model.activeTexture
  self.model.activeTexture = addr texture
  self.model.render(alpha, left, right, openNow, 0'f32, 0.0625'f32)
  self.model.activeTexture = saved
  self.unk66c = open
  destruct(texture)
  destruct(stack)
