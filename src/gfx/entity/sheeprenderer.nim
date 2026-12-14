import api

proc construct(self: SheepRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: Model, a4: float32) {.impl: "sheeprenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/sheep/sheep"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, a4)
  destruct(skin)
  self.furModel = a3

proc render(self: SheepRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "sheeprenderer_render".} =
  if entity.getNameTag() == "jeb_":
    let mixed = uint32(entity.getUniqueID().id and 0xffffffff'i64) * 0x2106567'u32 + uint32(entity.tickCount)
    let step = mixed div 25'u32
    let t = (float32(mixed mod 25'u32) + partialTicks) * 0.04'f32
    let a = Palette.getColor(PaletteColor(step and 0xf'u32))
    let b = Palette.getColor(PaletteColor((step + 1'u32) and 0xf'u32))
    let u = 1.0'f32 - t
    entity.unke4.r = a.r * u + t * b.r
    entity.unke4.g = b.g * t + u * a.g
    entity.unke4.b = b.b * t + u * a.b
    entity.unke4.a = b.a * t + u * a.a
  else:
    entity.unke4 = Palette.getColor(entity.getColor())
  var model = self.model
  if entity.getStatusFlag(EntityFlags(0x1d)):
    model = self.furModel
  self.renderModel(model, self.skin, entity, pos, yaw, partialTicks)

proc destruct(self: SheepRenderer) {.impl: "sheeprenderer_destruct".} =
  if self.furModel != nil:
    self.furModel.destruct()
  self.furModel = nil
  MobRenderer_destruct(self)
