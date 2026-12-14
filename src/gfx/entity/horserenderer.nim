import ../models/gfxmodelstypes
import api

const horseTextureOrder: array[22, tuple[index: int, path: string]] = [
  (0, "textures/entity/horse/horse_brown"),
  (2, "textures/entity/horse/mule"),
  (1, "textures/entity/horse/donkey"),
  (4, "textures/entity/horse/horse_skeleton"),
  (3, "textures/entity/horse/horse_zombie"),
  (5, "textures/entity/horse/horse_white"),
  (6, "textures/entity/horse/horse_creamy"),
  (7, "textures/entity/horse/horse_chestnut"),
  (8, "textures/entity/horse/horse_brown"),
  (9, "textures/entity/horse/horse_black"),
  (10, "textures/entity/horse/horse_gray"),
  (11, "textures/entity/horse/horse_darkbrown"),
  (12, "textures/entity/horse/horse_markings_none"),
  (13, "textures/entity/horse/horse_markings_white"),
  (14, "textures/entity/horse/horse_markings_whitefield"),
  (15, "textures/entity/horse/horse_markings_whitedots"),
  (16, "textures/entity/horse/horse_markings_blackdots"),
  (17, "textures/entity/horse/armor/horse_armor_none"),
  (18, "textures/entity/horse/armor/horse_armor_leather"),
  (19, "textures/entity/horse/armor/horse_armor_iron"),
  (20, "textures/entity/horse/armor/horse_armor_gold"),
  (21, "textures/entity/horse/armor/horse_armor_diamond")]

proc construct(self: HorseRenderer, a0: EntityRenderDispatcher, a1: Model, a2: Model, a3: MceTextureGroup, a4: float32) {.impl: "horserenderer_construct".} =
  var skin = a3.getTexture(ResourceLocation(path: "textures/entity/horse/horse_brown"), false)
  construct(MobRenderer(self), a0, a2, skin, a4)
  destruct(skin)
  for i in 0 ..< self.textures.len:
    self.textures[i] = newMceTexturePtr()

proc construct(self: HorseRenderer, a0: EntityRenderDispatcher, a1: Model, a2: MceTextureGroup, a3: float32) {.impl: "horserenderer_constructV2".} =
  var skin = a2.getTexture(ResourceLocation(path: "textures/entity/horse/horse_brown"), false)
  construct(MobRenderer(self), a0, a1, skin, a3)
  destruct(skin)
  for i in 0 ..< self.textures.len:
    self.textures[i] = newMceTexturePtr()
  for entry in horseTextureOrder:
    var texture = a2.getTexture(ResourceLocation(path: entry.path), false)
    self.textures[entry.index].assign(texture)
    destruct(texture)

proc setupScale(self: HorseRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "horserenderer_setupScale".} =
  let kind = Horse(mob).getType()
  var scale = 1'f32
  if kind == 1:
    scale = 0.87'f32
  elif kind == 2:
    scale = 0.92'f32
  matScale(matrix, scale)
  MobRenderer_setupScale(self, mob, matrix, partialTicks)

proc render(self: HorseRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "horserenderer_render".} =
  let context = MceRenderContextImmediate.get()
  let armor = Mob(entity).getArmor(ArmorSlot(1))
  var tier = 0'i32
  if armor.valid and armor.item != nil and not armor[].isNull() and armor[].isHorseArmorItem():
    tier = int32(HorseArmorItem(armor.item).getTier())
  let variant = entity.getVariant()
  let markVariant = entity.getMarkVariant()
  let kind = Horse(entity).getType()
  var skin = self.textures[if kind != -1: int(kind) else: 0]
  var markings = self.textures[12]
  if Horse(entity).getType() == 0:
    let coat = variant and 0xff
    if coat < 7:
      skin = self.textures[5 + int(coat)]
    if cast[uint32](markVariant) < 5'u32:
      markings = self.textures[12 + int(markVariant)]
  let model = HorseModel(self.model)
  var dyed = false
  if armor.valid and armor.item != nil:
    let empty = armor[].isNull()
    if tier == 1 and not empty:
      model.activeMaterial = addr model.horseLeatherArmorMaterial
      entity.unke4 = armor.item.getColor(armor[])
      dyed = true
  if not dyed:
    model.activeMaterial = addr model.defaultMaterial
  markings.get()[].bindTexture(context[], 1'u32, 2'u32)
  self.textures[17 + int(tier)].deref2()[].bindTexture(context[], 2'u32, 2'u32)
  MobRenderer(self).renderModel(self.model, skin, entity, pos, yaw, partialTicks)

proc destruct(self: HorseRenderer) {.impl: "horserenderer_destruct".} =
  for i in countdown(self.textures.len - 1, 0):
    destruct(self.textures[i])
  MobRenderer_destruct(self)
