import api

proc equals(self: Material, other: Material): bool {.impl: "material_equals".} =
  cast[pointer](self) == cast[pointer](other)

proc notEquals(self: Material, other: Material): bool {.impl: "material_notEquals".} =
  cast[pointer](self) != cast[pointer](other)

proc initMaterials(T: typedesc[Material]) {.impl: "material_initMaterials".} =
  Material.mInitialized = true
  Material.setupSurfaceMaterials()

proc registerMaterial(t: int32, settings: int32 = 0, translucency: float32 = 0.0'f32): Material =
  result = newMaterial(MaterialType(t), MaterialSettings(settings), translucency)
  Material.mMaterials.add result

proc mapColor(r, g, b: float32): Color =
  Color(r: r, g: g, b: b, a: 0.0'f32)

proc setupSurfaceMaterials(T: typedesc[Material]) {.impl: "material_setupSurfaceMaterials".} =
  let dirt = mapColor(0.5921568870544434'f32, 0.4274510145187378'f32, 0.3019607961177826'f32)
  let wood = mapColor(0.5607843399047852'f32, 0.46666669845581055'f32, 0.2823529541492462'f32)
  let stone = mapColor(0.4392157196998596'f32, 0.4392157196998596'f32, 0.4392157196998596'f32)
  let metal = mapColor(0.6549019813537598'f32, 0.6549019813537598'f32, 0.6549019813537598'f32)
  let water = mapColor(0.250980406999588'f32, 0.250980406999588'f32, 1.0'f32)
  let fire = mapColor(1.0'f32, 0.0'f32, 0.0'f32)
  let plant = mapColor(0.0'f32, 0.4862745404243469'f32, 0.0'f32)
  let sponge = mapColor(0.8980392813682556'f32, 0.8980392813682556'f32, 0.20000001788139343'f32)
  let cloth = mapColor(0.7803922295570374'f32, 0.7803922295570374'f32, 0.7803922295570374'f32)
  let tnt = mapColor(0.6000000238418579'f32, 0.20000001788139343'f32, 0.20000001788139343'f32)
  let sand = mapColor(0.9686275124549866'f32, 0.9137255549430847'f32, 0.6392157077789307'f32)
  let ice = mapColor(0.6274510025978088'f32, 0.6274510025978088'f32, 1.0'f32)
  let snow = mapColor(1.0'f32, 1.0'f32, 1.0'f32)
  let clay = mapColor(0.6431372761726379'f32, 0.658823549747467'f32, 0.7215686440467834'f32)
  var m: Material
  discard registerMaterial(0, 1, 1.0'f32)
  m = registerMaterial(1)
  m.color = dirt
  m = registerMaterial(2)
  m.flammable = true
  m.color = wood
  m = registerMaterial(3)
  m.alwaysDestroyable = false
  m.color = stone
  m = registerMaterial(4)
  m.alwaysDestroyable = false
  m.color = metal
  m = registerMaterial(5, 2, 1.0'f32)
  m.replaceable = true
  m.color = water
  m = registerMaterial(6, 2, 1.0'f32)
  m.replaceable = true
  m.superHot = true
  m.color = fire
  m = registerMaterial(7, 0, 0.5'f32)
  m.neverBuildable = true
  m.flammable = true
  m.color = plant
  m = registerMaterial(8, 3, 1.0'f32)
  m.color = plant
  m = registerMaterial(9, 3, 1.0'f32)
  m.flammable = true
  m.replaceable = true
  m.color = plant
  m = registerMaterial(10)
  m.color = sponge
  m = registerMaterial(11, 0, 0.8'f32)
  m.flammable = true
  m.color = cloth
  m = registerMaterial(12, 0, 0.1'f32)
  m.color = tnt
  m = registerMaterial(13, 1, 1.0'f32)
  m.superHot = true
  m.color = fire
  m = registerMaterial(14)
  m.color = sand
  discard registerMaterial(15, 3, 1.0'f32)
  m = registerMaterial(16, 0, 1.0'f32)
  m.neverBuildable = true
  m = registerMaterial(17)
  m.flammable = true
  m.neverBuildable = true
  m.color = fire
  m = registerMaterial(18)
  m.neverBuildable = true
  m.color = ice
  m = registerMaterial(19)
  m.color = ice
  m = registerMaterial(20, 3, 0.89'f32)
  m.replaceable = true
  m.neverBuildable = true
  m.alwaysDestroyable = false
  m.color = snow
  m = registerMaterial(21)
  m.alwaysDestroyable = false
  m.color = snow
  m = registerMaterial(22, 0, 0.5'f32)
  m.neverBuildable = true
  m.color = plant
  m = registerMaterial(23)
  m.color = clay
  m = registerMaterial(24)
  m.color = plant
  discard registerMaterial(25, 4)
  discard registerMaterial(26, 0, 0.8'f32)
  m = registerMaterial(27, 0, 0.8'f32)
  m.blocksMotion = false
  m.alwaysDestroyable = false
  m.solid = false
  m.color = cloth
  m = registerMaterial(28, 0, 0.8'f32)
  m.blocksMotion = false
  m.solid = false
  m = registerMaterial(29, 0, 0.8'f32)
  m.flammable = true
  m.solid = false
  m.blocksMotion = false
  m.color = cloth
  discard registerMaterial(30, 0, 1.0'f32)
  discard registerMaterial(31, 0, 0.1'f32)
  m = registerMaterial(0x20, 0)
  m.color = stone
  discard registerMaterial(0x21)
  discard registerMaterial(0x22)
  m = registerMaterial(0x23)
  m.color = wood

proc teardownMaterials(T: typedesc[Material]) {.impl: "material_teardownMaterials".} =
  Material.mMaterials.setLen(0)

proc construct(self: Material, materialType: MaterialType, settings: MaterialSettings, translucency: float32) {.impl: "material_construct".} =
  self.color = Color.`NIL`
  self.materialType = materialType
  self.flammable = false
  self.neverBuildable = false
  self.alwaysDestroyable = true
  self.replaceable = false
  self.liquid = false
  self.translucency = translucency
  self.blocksMotion = true
  self.solid = true
  self.superHot = false
  case int32(settings)
  of 3, 4:
    self.blocksMotion = false
    self.solid = false
  of 2:
    self.blocksMotion = false
    self.solid = false
    self.replaceable = true
    self.liquid = true
  of 1:
    self.blocksMotion = false
    self.solid = false
    self.replaceable = true
  else:
    discard

proc setReplaceable(self: Material) {.impl: "material_setReplaceable".} =
  self.replaceable = true

proc destruct(self: Material) {.impl: "material_destruct".} =
  discard

proc isType(self: Material, materialType: MaterialType): bool {.impl: "material_isType".} =
  int32(materialType) == 0x25 or int32(self.materialType) == int32(materialType)

proc isSolidBlocking(self: Material): bool {.impl: "material_isSolidBlocking".} =
  if self.neverBuildable: false else: self.blocksMotion

proc getBlocksMotion(self: Material): bool {.impl: "material_getBlocksMotion".} =
  self.blocksMotion

proc isFlammable(self: Material): bool {.impl: "material_isFlammable".} =
  self.flammable

proc isNeverBuildable(self: Material): bool {.impl: "material_isNeverBuildable".} =
  self.neverBuildable

proc isAlwaysDestroyable(self: Material): bool {.impl: "material_isAlwaysDestroyable".} =
  self.alwaysDestroyable

proc isReplaceable(self: Material): bool {.impl: "material_isReplaceable".} =
  self.replaceable

proc isLiquid(self: Material): bool {.impl: "material_isLiquid".} =
  self.liquid

proc getTranslucency(self: Material): float32 {.impl: "material_getTranslucency".} =
  self.translucency

proc isSolid(self: Material): bool {.impl: "material_isSolid".} =
  self.solid

proc getColor(self: Material): Color {.impl: "material_getColor".} =
  self.color

proc isSuperHot(self: Material): bool {.impl: "material_isSuperHot".} =
  self.superHot

proc getMaterial(T: typedesc[Material], materialType: MaterialType): Material {.impl: "material_getMaterial".} =
  Material.mMaterials[int32(materialType)]

proc addMaterial(T: typedesc[Material], material: Material) {.impl: "material_addMaterial".} =
  Material.mMaterials.add material

proc setFlammable(self: Material) {.impl: "material_setFlammable".} =
  self.flammable = true

proc setNotAlwaysDestroyable(self: Material) {.impl: "material_setNotAlwaysDestroyable".} =
  self.alwaysDestroyable = false

proc setNeverBuildable(self: Material) {.impl: "material_setNeverBuildable".} =
  self.neverBuildable = true

proc setNotBlockingMotion(self: Material) {.impl: "material_setNotBlockingMotion".} =
  self.blocksMotion = false

proc setNotSolid(self: Material) {.impl: "material_setNotSolid".} =
  self.solid = false

proc setSuperHot(self: Material) {.impl: "material_setSuperHot".} =
  self.superHot = true

proc setMapColor(self: Material, color: Color) {.impl: "material_setMapColor".} =
  self.color = color
