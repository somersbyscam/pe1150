import api

proc construct(self: ThrownPotionRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Item) {.impl: "thrownpotionrenderer_construct".} =
  construct(ItemSpriteRenderer(self), dispatcher, textures, a2, false)
  for mesh in self.meshes.mitems:
    construct(mesh)

proc onAppSuspended(self: ThrownPotionRenderer) {.impl: "thrownpotionrenderer_onAppSuspended".} =
  for mesh in self.meshes.mitems:
    mesh.reset()

proc isGlint(self: ThrownPotionRenderer, a0: Entity): bool {.impl: "thrownpotionrenderer_isGlint".} =
  let potion = Potion.getPotion(int32(cast[int16](ThrownPotion(a0).getPotionId())))
  if potion == nil:
    return false
  0 < potion[].getMobEffectId()

proc getIcon(self: ThrownPotionRenderer, a0: Entity): ptr TextureUVCoordinateSet {.impl: "thrownpotionrenderer_getIcon".} =
  self.item.getIcon(int32(cast[int16](ThrownPotion(a0).getPotionId())), 0'i32, false)

proc render(self: ThrownPotionRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "thrownpotionrenderer_render".} =
  var potion = Potion.getPotion(int32(cast[int16](ThrownPotion(entity).getPotionId())))
  if potion == nil:
    potion = Potion.getPotion(0'i32)
    if potion == nil:
      return
  let effect = potion[].getMobEffectId()
  if not self.meshes[effect].isValid():
    ItemSpriteRenderer(self).buildQuad(entity, self.meshes[effect])
  ItemSpriteRenderer(self).renderQuad(entity, self.meshes[effect], pos, yaw, partialTicks)

proc destruct(self: ThrownPotionRenderer) {.impl: "thrownpotionrenderer_destruct".} =
  for i in countdown(24, 0):
    destruct(self.meshes[i])
  ItemSpriteRenderer_destruct(self)
