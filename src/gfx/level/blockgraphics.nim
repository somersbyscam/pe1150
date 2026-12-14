import std/strutils
import api
import game/components/componentstypes

proc setTextureAtlas(T: typedesc[BlockGraphics], atlas: TextureAtlas) {.impl: "blockgraphics_setTextureAtlas".} =
  BlockGraphics.mTerrainTextureAtlas = atlas

proc faceNames(json: JsonValue, names: openArray[string], dest: var seq[string]): bool =
  for name in names:
    if not json.get(name, jsonNull()).isString():
      return false
  for name in names:
    dest.add(json.get(name, jsonNull()).asString(""))
  true

const blockShapeNames: array[57, tuple[name: string, shape: int32]] = [
  ("invisible", -1'i32), ("block", 0'i32), ("cross_texture", 1'i32), ("torch", 2'i32), ("fire", 3'i32), ("water", 4'i32),
  ("red_dust", 5'i32), ("rows", 6'i32), ("door", 7'i32), ("ladder", 8'i32), ("rail", 9'i32), ("stairs", 10'i32),
  ("fence", 0xb'i32), ("lever", 0xc'i32), ("cactus", 0xd'i32), ("bed", 0xe'i32), ("diode", 0xf'i32),
  ("iron_fence", 0x12'i32), ("stem", 0x13'i32), ("vine", 0x14'i32), ("fence_gate", 0x15'i32), ("chest", 0x16'i32),
  ("lilypad", 0x17'i32), ("brewing_stand", 0x19'i32), ("portal_frame", 0x1a'i32), ("cocoa", 0x1c'i32), ("tree", 0x1f'i32),
  ("wall", 0x20'i32), ("double_plant", 0x28'i32), ("flower_pot", 0x2a'i32), ("anvil", 0x2b'i32),
  ("cross_texture_poly", 0x41'i32), ("double_plant_poly", 0x42'i32), ("block_half", 0x43'i32), ("top_snow", 0x44'i32),
  ("tripwire", 0x45'i32), ("tripwire_hook", 0x46'i32), ("cauldron", 0x47'i32), ("repeater", 0x48'i32),
  ("comparator", 0x49'i32), ("hopper", 0x4a'i32), ("slime_block", 0x4b'i32), ("piston", 0x4c'i32), ("beacon", 0x4d'i32),
  ("chorus_plant", 0x4e'i32), ("chorus_flower", 0x4f'i32), ("dragon_egg", 0x2c'i32), ("end_portal", 0x50'i32),
  ("end_rod", 0x51'i32), ("structure_void", 0x30'i32), ("facing_block", 0x54'i32), ("command_block", 0x55'i32),
  ("terracotta", 0x56'i32), ("", 0'i32), ("", 0'i32), ("", 0'i32), ("", 0'i32)]

proc setTextures(T: typedesc[BlockGraphics], graphics: BlockGraphics, json: JsonValue): bool {.impl: "blockgraphics_setTextures".} =
  if json.isNull():
    return true
  if json.isString():
    let all = json.asString("")
    discard graphics.setTextureItem(all, all, all, all, all, all)
    return true
  if not json.isObject():
    return false
  let count = json.getMemberNames().len
  var names: seq[string]
  if count == 6:
    if faceNames(json, ["up", "down", "north", "south", "west", "east"], names):
      discard graphics.setTextureItem(names[0], names[1], names[2], names[3], names[4], names[5])
      return true
  elif count == 3:
    if faceNames(json, ["up", "down", "side"], names):
      discard graphics.setTextureItem(names[0], names[1], names[2], names[2], names[2], names[2])
      return true
  false

proc setTextureItem(self: BlockGraphics, all: string) {.impl: "blockgraphics_setTextureItem".} =
  discard self.setTextureItem(all, all, all, all, all, all)

proc setTextureItem(self: BlockGraphics, up: string, down: string, side: string) {.impl: "blockgraphics_setTextureItemV2".} =
  discard self.setTextureItem(up, down, side, side, side, side)

proc setTextureItem(self: BlockGraphics, up: string, down: string, north: string, south: string, west: string, east: string): BlockGraphics {.impl: "blockgraphics_setTextureItemV3".} =
  let atlas = BlockGraphics.mTerrainTextureAtlas
  self.textureNames[1] = up
  self.textureItems[1] = atlas.getTextureItem(up)
  self.textureNames[0] = down
  self.textureItems[0] = atlas.getTextureItem(down)
  self.textureNames[2] = north
  self.textureItems[2] = atlas.getTextureItem(north)
  self.textureNames[3] = south
  self.textureItems[3] = atlas.getTextureItem(south)
  self.textureNames[4] = west
  self.textureItems[4] = atlas.getTextureItem(west)
  self.textureNames[5] = east
  self.textureItems[5] = atlas.getTextureItem(east)
  self

proc setCarriedTextures(T: typedesc[BlockGraphics], graphics: BlockGraphics, json: JsonValue): bool {.impl: "blockgraphics_setCarriedTextures".} =
  if json.isNull():
    return true
  if json.isString():
    let all = json.asString("")
    discard graphics.setCarriedTextureItem(all, all, all, all, all, all)
    return true
  if not json.isObject():
    return false
  let count = json.getMemberNames().len
  var names: seq[string]
  if count == 6:
    if faceNames(json, ["up", "down", "north", "south", "west", "east"], names):
      discard graphics.setCarriedTextureItem(names[0], names[1], names[2], names[3], names[4], names[5])
      return true
  elif count == 3:
    if faceNames(json, ["up", "down", "side"], names):
      discard graphics.setCarriedTextureItem(names[0], names[1], names[2], names[2], names[2], names[2])
      return true
  false

proc setCarriedTextureItem(self: BlockGraphics, all: string) {.impl: "blockgraphics_setCarriedTextureItem".} =
  discard self.setCarriedTextureItem(all, all, all, all, all, all)

proc setCarriedTextureItem(self: BlockGraphics, up: string, down: string, side: string) {.impl: "blockgraphics_setCarriedTextureItemV2".} =
  discard self.setCarriedTextureItem(up, down, side, side, side, side)

proc setCarriedTextureItem(self: BlockGraphics, up: string, down: string, north: string, south: string, west: string, east: string): BlockGraphics {.impl: "blockgraphics_setCarriedTextureItemV3".} =
  let atlas = BlockGraphics.mTerrainTextureAtlas
  self.carriedTextureNames[1] = up
  self.carriedTextureItems[1] = atlas.getTextureItem(up)
  self.carriedTextureNames[0] = down
  self.carriedTextureItems[0] = atlas.getTextureItem(down)
  self.carriedTextureNames[2] = north
  self.carriedTextureItems[2] = atlas.getTextureItem(north)
  self.carriedTextureNames[3] = south
  self.carriedTextureItems[3] = atlas.getTextureItem(south)
  self.carriedTextureNames[4] = west
  self.carriedTextureItems[4] = atlas.getTextureItem(west)
  self.carriedTextureNames[5] = east
  self.carriedTextureItems[5] = atlas.getTextureItem(east)
  self

proc setTextureIsotropic(T: typedesc[BlockGraphics], graphics: BlockGraphics, json: JsonValue): bool {.impl: "blockgraphics_setTextureIsotropic".} =
  if json.isNull():
    return true
  if json.isBool() and json.asBool(false):
    graphics.isotropicFaces = 0xff
    return true
  if not json.isObject():
    return false
  var remaining = json.getMemberNames().len

  const sides = [("down", 1'u32), ("side", 0x3c'u32), ("up", 2'u32)]
  const faces = [("down", 1'u32), ("east", 0x20'u32), ("north", 4'u32), ("south", 8'u32), ("up", 2'u32), ("west", 0x10'u32)]
  var mask = 0'u32
  template scan(table: untyped) =
    for entry in table:
      let value = json.get(entry[0], jsonNull())
      if value.isBool():
        remaining = remaining - 1
        if value.asBool(false):
          mask = mask or entry[1]
  if json.get("side", jsonNull()).isNull():
    scan(faces)
  else:
    scan(sides)
  graphics.isotropicFaces = mask
  remaining == 0

proc setAllFacesIsotropic(self: BlockGraphics) {.impl: "blockgraphics_setAllFacesIsotropic".} =
  self.isotropicFaces = 0xff

proc setTextureIsotropic(self: BlockGraphics, faces: uint32) {.impl: "blockgraphics_setTextureIsotropicV2".} =
  self.isotropicFaces = faces

proc setBlockShape(T: typedesc[BlockGraphics], graphics: BlockGraphics, json: JsonValue): bool {.impl: "blockgraphics_setBlockShape".} =
  if json.isNull():
    return true
  if not json.isString():
    return false
  let name = json.asString("")
  for entry in blockShapeNames:
    if entry.name.len != 0 and entry.name == name:
      graphics.blockShape = BlockShape(entry.shape)
      return true
  false

proc setBlockShape(self: BlockGraphics, shape: BlockShape) {.impl: "blockgraphics_setBlockShapeV2".} =
  self.blockShape = shape

proc setBrightnessGamma(T: typedesc[BlockGraphics], graphics: BlockGraphics, json: JsonValue): bool {.impl: "blockgraphics_setBrightnessGamma".} =
  if not json.isNull():
    if not json.isNumeric():
      return false
    graphics.brightnessGamma = json.asFloat(0.0'f32)
  true

proc setSoundType(T: typedesc[BlockGraphics], graphics: BlockGraphics, json: JsonValue): bool {.impl: "blockgraphics_setSoundType".} =
  if not json.isNull():
    let soundType = GlobalScope.blockSoundTypeFromString(json.asString("normal"))
    if int32(soundType) != 0x10:
      graphics.soundType = soundType
  true

proc setSoundType(self: BlockGraphics, soundType: BlockSoundType) {.impl: "blockgraphics_setSoundTypeV2".} =
  self.soundType = soundType

proc initBlocks(T: typedesc[BlockGraphics], packs: ResourcePackManager) {.impl: "blockgraphics_initBlocks".} =
  for i in 0 ..< BlockGraphics.mOwnedBlocks.len:
    if BlockGraphics.mOwnedBlocks[i] != nil:
      BlockGraphics.mOwnedBlocks[i].destruct()
  BlockGraphics.mOwnedBlocks.setLen(0)
  for i in 0 .. 255:
    BlockGraphics.mBlocks[i] = nil
  var json = jsonNull()
  let strategy = newJsonMergeStrategy("blocks.json", json, nil)
  discard packs.loadAllVersionsOf(ResourceLocation(path: "blocks.json", fileSystem: ResourceFileSystem(0)), strategy)
  var g: BlockGraphics
  g = GlobalScope.registerBlockGraphics(json, "air")
  g = GlobalScope.registerBlockGraphics(json, "stone")
  g = GlobalScope.registerBlockGraphics(json, "grass")
  g.mapColor.r = 0.49803924560546875'f32
  g.mapColor.g = 0.6980392336845398'f32
  g.mapColor.b = 0.2196078598499298'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "dirt")
  g.mapColor.r = 0.5921568870544434'f32
  g.mapColor.g = 0.4274510145187378'f32
  g.mapColor.b = 0.3019607961177826'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "cobblestone")
  g = GlobalScope.registerBlockGraphics(json, "planks")
  g = GlobalScope.registerBlockGraphics(json, "sapling")
  g = GlobalScope.registerBlockGraphics(json, "bedrock")
  g = GlobalScope.registerBlockGraphics(json, "flowing_water")
  g = GlobalScope.registerBlockGraphics(json, "water")
  g = GlobalScope.registerBlockGraphics(json, "flowing_lava")
  g = GlobalScope.registerBlockGraphics(json, "lava")
  g = GlobalScope.registerBlockGraphics(json, "sand")
  g = GlobalScope.registerBlockGraphics(json, "gravel")
  g = GlobalScope.registerBlockGraphics(json, "gold_ore")
  g = GlobalScope.registerBlockGraphics(json, "iron_ore")
  g = GlobalScope.registerBlockGraphics(json, "coal_ore")
  g = GlobalScope.registerBlockGraphics(json, "log")
  g = GlobalScope.registerBlockGraphics(json, "leaves")
  g = GlobalScope.registerBlockGraphics(json, "sponge")
  g = GlobalScope.registerBlockGraphics(json, "glass")
  g = GlobalScope.registerBlockGraphics(json, "lapis_ore")
  g = GlobalScope.registerBlockGraphics(json, "lapis_block")
  g.mapColor.r = 0.29019609093666077'f32
  g.mapColor.g = 0.501960813999176'f32
  g.mapColor.b = 1.0'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "dispenser")
  g = GlobalScope.registerBlockGraphics(json, "sandstone")
  g = GlobalScope.registerBlockGraphics(json, "noteblock")
  g = GlobalScope.registerBlockGraphics(json, "bed")
  g = GlobalScope.registerBlockGraphics(json, "golden_rail")
  g = GlobalScope.registerBlockGraphics(json, "detector_rail")
  g = GlobalScope.registerBlockGraphics(json, "sticky_piston")
  g = GlobalScope.registerBlockGraphics(json, "web")
  g = GlobalScope.registerBlockGraphics(json, "tallgrass")
  g = GlobalScope.registerBlockGraphics(json, "deadbush")
  g = GlobalScope.registerBlockGraphics(json, "piston")
  g = GlobalScope.registerBlockGraphics(json, "pistonArmCollision")
  g = GlobalScope.registerBlockGraphics(json, "wool")
  g = GlobalScope.registerBlockGraphics(json, "yellow_flower")
  g = GlobalScope.registerBlockGraphics(json, "red_flower")
  g = GlobalScope.registerBlockGraphics(json, "brown_mushroom")
  g = GlobalScope.registerBlockGraphics(json, "red_mushroom")
  g = GlobalScope.registerBlockGraphics(json, "gold_block")
  g.mapColor.r = 0.9803922176361084'f32
  g.mapColor.g = 0.9333333969116211'f32
  g.mapColor.b = 0.3019607961177826'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "iron_block")
  g.mapColor.r = 0.6549019813537598'f32
  g.mapColor.g = 0.6549019813537598'f32
  g.mapColor.b = 0.6549019813537598'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "double_stone_slab")
  g = GlobalScope.registerBlockGraphics(json, "stone_slab")
  g = GlobalScope.registerBlockGraphics(json, "brick_block")
  g.mapColor.r = 0.6000000238418579'f32
  g.mapColor.g = 0.20000001788139343'f32
  g.mapColor.b = 0.20000001788139343'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "tnt")
  g = GlobalScope.registerBlockGraphics(json, "bookshelf")
  g = GlobalScope.registerBlockGraphics(json, "mossy_cobblestone")
  g = GlobalScope.registerBlockGraphics(json, "obsidian")
  g = GlobalScope.registerBlockGraphics(json, "torch")
  g = GlobalScope.registerBlockGraphics(json, "mob_spawner")
  g = GlobalScope.registerBlockGraphics(json, "oak_stairs")
  g = GlobalScope.registerBlockGraphics(json, "chest")
  g = GlobalScope.registerBlockGraphics(json, "redstone_wire")
  g = GlobalScope.registerBlockGraphics(json, "diamond_ore")
  g = GlobalScope.registerBlockGraphics(json, "diamond_block")
  g.mapColor.r = 0.3607843220233917'f32
  g.mapColor.g = 0.8588235974311829'f32
  g.mapColor.b = 0.8352941870689392'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "crafting_table")
  g = GlobalScope.registerBlockGraphics(json, "wheat")
  g = GlobalScope.registerBlockGraphics(json, "farmland")
  g = GlobalScope.registerBlockGraphics(json, "furnace")
  g = GlobalScope.registerBlockGraphics(json, "lit_furnace")
  g = GlobalScope.registerBlockGraphics(json, "standing_sign")
  g = GlobalScope.registerBlockGraphics(json, "wooden_door")
  g = GlobalScope.registerBlockGraphics(json, "ladder")
  g = GlobalScope.registerBlockGraphics(json, "rail")
  g = GlobalScope.registerBlockGraphics(json, "stone_stairs")
  g = GlobalScope.registerBlockGraphics(json, "wall_sign")
  g = GlobalScope.registerBlockGraphics(json, "lever")
  g = GlobalScope.registerBlockGraphics(json, "stone_pressure_plate")
  g.setVisualShape(Vec3(x: 0.4000000059604645'f32, y: 0.4000000059604645'f32, z: 0.4000000059604645'f32), Vec3(x: 0.6000000238418579'f32, y: 0.6000000238418579'f32, z: 0.6000000238418579'f32))
  g = GlobalScope.registerBlockGraphics(json, "iron_door")
  g = GlobalScope.registerBlockGraphics(json, "wooden_pressure_plate")
  g.setVisualShape(Vec3(x: 0.4000000059604645'f32, y: 0.4000000059604645'f32, z: 0.4000000059604645'f32), Vec3(x: 0.6000000238418579'f32, y: 0.6000000238418579'f32, z: 0.6000000238418579'f32))
  g = GlobalScope.registerBlockGraphics(json, "redstone_ore")
  g = GlobalScope.registerBlockGraphics(json, "lit_redstone_ore")
  g = GlobalScope.registerBlockGraphics(json, "unlit_redstone_torch")
  g = GlobalScope.registerBlockGraphics(json, "redstone_torch")
  g = GlobalScope.registerBlockGraphics(json, "stone_button")
  g.setVisualShape(Vec3(x: 0.4000000059604645'f32, y: 0.4000000059604645'f32, z: 0.4000000059604645'f32), Vec3(x: 0.6000000238418579'f32, y: 0.6000000238418579'f32, z: 0.6000000238418579'f32))
  g = GlobalScope.registerBlockGraphics(json, "snow_layer")
  g = GlobalScope.registerBlockGraphics(json, "ice")
  g = GlobalScope.registerBlockGraphics(json, "snow")
  g = GlobalScope.registerBlockGraphics(json, "cactus")
  g = GlobalScope.registerBlockGraphics(json, "clay")
  g = GlobalScope.registerBlockGraphics(json, "reeds")
  g = GlobalScope.registerBlockGraphics(json, "fence")
  g.mapColor = WoodBlock.getWoodMaterialColor(WoodBlockType(0))
  g = GlobalScope.registerBlockGraphics(json, "nether_brick_fence")
  g.mapColor.r = 0.4392157196998596'f32
  g.mapColor.g = 0.007843137718737125'f32
  g.mapColor.b = 0.0'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "pumpkin")
  g = GlobalScope.registerBlockGraphics(json, "netherrack")
  g = GlobalScope.registerBlockGraphics(json, "magma")
  g = GlobalScope.registerBlockGraphics(json, "soul_sand")
  g.mapColor.r = 0.40000003576278687'f32
  g.mapColor.g = 0.2980392277240753'f32
  g.mapColor.b = 0.20000001788139343'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "glowstone")
  g = GlobalScope.registerBlockGraphics(json, "portal")
  g = GlobalScope.registerBlockGraphics(json, "lit_pumpkin")
  g = GlobalScope.registerBlockGraphics(json, "cake")
  g.setVisualShape(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 0.5'f32, z: 1.0'f32))
  g = GlobalScope.registerBlockGraphics(json, "unpowered_repeater")
  g = GlobalScope.registerBlockGraphics(json, "powered_repeater")
  g = GlobalScope.registerBlockGraphics(json, "invisibleBedrock")
  g = GlobalScope.registerBlockGraphics(json, "trapdoor")
  g = GlobalScope.registerBlockGraphics(json, "monster_egg")
  g = GlobalScope.registerBlockGraphics(json, "stonebrick")
  g = GlobalScope.registerBlockGraphics(json, "brown_mushroom_block")
  g.mapColor.r = 0.5921568870544434'f32
  g.mapColor.g = 0.4274510145187378'f32
  g.mapColor.b = 0.3019607961177826'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "red_mushroom_block")
  g.mapColor.r = 0.6000000238418579'f32
  g.mapColor.g = 0.20000001788139343'f32
  g.mapColor.b = 0.20000001788139343'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "iron_bars")
  g = GlobalScope.registerBlockGraphics(json, "glass_pane")
  g = GlobalScope.registerBlockGraphics(json, "melon_block")
  g.mapColor.r = 0.49803924560546875'f32
  g.mapColor.g = 0.8000000715255737'f32
  g.mapColor.b = 0.09803922474384308'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "pumpkin_stem")
  g = GlobalScope.registerBlockGraphics(json, "melon_stem")
  g = GlobalScope.registerBlockGraphics(json, "vine")
  g = GlobalScope.registerBlockGraphics(json, "fence_gate")
  g.mapColor = WoodBlock.getWoodMaterialColor(WoodBlockType(0))
  g = GlobalScope.registerBlockGraphics(json, "brick_stairs")
  g = GlobalScope.registerBlockGraphics(json, "mycelium")
  g.mapColor.r = 0.49803924560546875'f32
  g.mapColor.g = 0.24705883860588074'f32
  g.mapColor.b = 0.6980392336845398'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "waterlily")
  g = GlobalScope.registerBlockGraphics(json, "brewing_stand")
  g = GlobalScope.registerBlockGraphics(json, "cauldron")
  g = GlobalScope.registerBlockGraphics(json, "end_portal")
  g.blockShape = BlockShape(0x50)
  g = GlobalScope.registerBlockGraphics(json, "end_portal_frame")
  g.mapColor.r = 0.40000003576278687'f32
  g.mapColor.g = 0.49803924560546875'f32
  g.mapColor.b = 0.20000001788139343'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "end_bricks")
  g = GlobalScope.registerBlockGraphics(json, "end_stone")
  g = GlobalScope.registerBlockGraphics(json, "end_rod")
  g = GlobalScope.registerBlockGraphics(json, "redstone_lamp")
  g = GlobalScope.registerBlockGraphics(json, "lit_redstone_lamp")
  g = GlobalScope.registerBlockGraphics(json, "cocoa")
  g = GlobalScope.registerBlockGraphics(json, "emerald_ore")
  g = GlobalScope.registerBlockGraphics(json, "emerald_block")
  g.mapColor.r = 0.0'f32
  g.mapColor.g = 0.8509804606437683'f32
  g.mapColor.b = 0.22745099663734436'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "spruce_stairs")
  g = GlobalScope.registerBlockGraphics(json, "birch_stairs")
  g = GlobalScope.registerBlockGraphics(json, "jungle_stairs")
  g = GlobalScope.registerBlockGraphics(json, "shulker_box")
  g = GlobalScope.registerBlockGraphics(json, "beacon")
  g = GlobalScope.registerBlockGraphics(json, "wooden_button")
  g.setVisualShape(Vec3(x: 0.4000000059604645'f32, y: 0.4000000059604645'f32, z: 0.4000000059604645'f32), Vec3(x: 0.6000000238418579'f32, y: 0.6000000238418579'f32, z: 0.6000000238418579'f32))
  g = GlobalScope.registerBlockGraphics(json, "stone_brick_stairs")
  g = GlobalScope.registerBlockGraphics(json, "nether_brick")
  g.brightnessGamma = 2.0'f32
  g = GlobalScope.registerBlockGraphics(json, "nether_brick_stairs")
  g = GlobalScope.registerBlockGraphics(json, "red_nether_brick")
  g = GlobalScope.registerBlockGraphics(json, "nether_wart")
  g.mapColor.r = 0.6000000238418579'f32
  g.mapColor.g = 0.20000001788139343'f32
  g.mapColor.b = 0.20000001788139343'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "nether_wart_block")
  g = GlobalScope.registerBlockGraphics(json, "enchanting_table")
  g.mapColor.r = 0.6000000238418579'f32
  g.mapColor.g = 0.20000001788139343'f32
  g.mapColor.b = 0.20000001788139343'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "dropper")
  g = GlobalScope.registerBlockGraphics(json, "activator_rail")
  g = GlobalScope.registerBlockGraphics(json, "sandstone_stairs")
  g = GlobalScope.registerBlockGraphics(json, "ender_chest")
  g = GlobalScope.registerBlockGraphics(json, "tripwire_hook")
  g = GlobalScope.registerBlockGraphics(json, "tripWire")
  g = GlobalScope.registerBlockGraphics(json, "cobblestone_wall")
  g = GlobalScope.registerBlockGraphics(json, "flower_pot")
  g = GlobalScope.registerBlockGraphics(json, "carrots")
  g = GlobalScope.registerBlockGraphics(json, "potatoes")
  g = GlobalScope.registerBlockGraphics(json, "skull")
  g = GlobalScope.registerBlockGraphics(json, "anvil")
  g = GlobalScope.registerBlockGraphics(json, "trapped_chest")
  g = GlobalScope.registerBlockGraphics(json, "light_weighted_pressure_plate")
  g.setVisualShape(Vec3(x: 0.4000000059604645'f32, y: 0.4000000059604645'f32, z: 0.4000000059604645'f32), Vec3(x: 0.6000000238418579'f32, y: 0.6000000238418579'f32, z: 0.6000000238418579'f32))
  g = GlobalScope.registerBlockGraphics(json, "heavy_weighted_pressure_plate")
  g.setVisualShape(Vec3(x: 0.4000000059604645'f32, y: 0.4000000059604645'f32, z: 0.4000000059604645'f32), Vec3(x: 0.6000000238418579'f32, y: 0.6000000238418579'f32, z: 0.6000000238418579'f32))
  g = GlobalScope.registerBlockGraphics(json, "unpowered_comparator")
  g = GlobalScope.registerBlockGraphics(json, "powered_comparator")
  g = GlobalScope.registerBlockGraphics(json, "command_block")
  g = GlobalScope.registerBlockGraphics(json, "repeating_command_block")
  g = GlobalScope.registerBlockGraphics(json, "chain_command_block")
  g = GlobalScope.registerBlockGraphics(json, "daylight_detector")
  g.setVisualShape(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 0.375'f32, z: 1.0'f32))
  g = GlobalScope.registerBlockGraphics(json, "redstone_block")
  g.mapColor.r = 1.0'f32
  g.mapColor.g = 0.0'f32
  g.mapColor.b = 0.0'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "quartz_ore")
  g.mapColor.r = 0.4392157196998596'f32
  g.mapColor.g = 0.007843137718737125'f32
  g.mapColor.b = 0.0'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "hopper")
  g = GlobalScope.registerBlockGraphics(json, "bone_block")
  g = GlobalScope.registerBlockGraphics(json, "quartz_block")
  g = GlobalScope.registerBlockGraphics(json, "quartz_stairs")
  g = GlobalScope.registerBlockGraphics(json, "purpur_block")
  g = GlobalScope.registerBlockGraphics(json, "purpur_stairs")
  g = GlobalScope.registerBlockGraphics(json, "chorus_plant")
  g = GlobalScope.registerBlockGraphics(json, "chorus_flower")
  g = GlobalScope.registerBlockGraphics(json, "double_wooden_slab")
  g = GlobalScope.registerBlockGraphics(json, "wooden_slab")
  g = GlobalScope.registerBlockGraphics(json, "stained_hardened_clay")
  g = GlobalScope.registerBlockGraphics(json, "leaves2")
  g = GlobalScope.registerBlockGraphics(json, "log2")
  g = GlobalScope.registerBlockGraphics(json, "acacia_stairs")
  g = GlobalScope.registerBlockGraphics(json, "dark_oak_stairs")
  g = GlobalScope.registerBlockGraphics(json, "slime")
  g = GlobalScope.registerBlockGraphics(json, "iron_trapdoor")
  g = GlobalScope.registerBlockGraphics(json, "hay_block")
  g.mapColor.r = 0.8980392813682556'f32
  g.mapColor.g = 0.8980392813682556'f32
  g.mapColor.b = 0.20000001788139343'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "carpet")
  g.setVisualShape(Vec3(x: 0.4000000059604645'f32, y: 0.4000000059604645'f32, z: 0.4000000059604645'f32), Vec3(x: 0.6000000238418579'f32, y: 0.6000000238418579'f32, z: 0.6000000238418579'f32))
  g = GlobalScope.registerBlockGraphics(json, "hardened_clay")
  g = GlobalScope.registerBlockGraphics(json, "coal_block")
  g.mapColor.r = 0.09803922474384308'f32
  g.mapColor.g = 0.09803922474384308'f32
  g.mapColor.b = 0.09803922474384308'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "packed_ice")
  g = GlobalScope.registerBlockGraphics(json, "double_plant")
  g.blockShape = BlockShape(0x28)
  g = GlobalScope.registerBlockGraphics(json, "daylight_detector_inverted")
  g.setVisualShape(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 1.0'f32, y: 0.375'f32, z: 1.0'f32))
  g = GlobalScope.registerBlockGraphics(json, "red_sandstone")
  g = GlobalScope.registerBlockGraphics(json, "red_sandstone_stairs")
  g = GlobalScope.registerBlockGraphics(json, "double_stone_slab2")
  g = GlobalScope.registerBlockGraphics(json, "stone_slab2")
  g = GlobalScope.registerBlockGraphics(json, "spruce_fence_gate")
  g = GlobalScope.registerBlockGraphics(json, "birch_fence_gate")
  g = GlobalScope.registerBlockGraphics(json, "jungle_fence_gate")
  g = GlobalScope.registerBlockGraphics(json, "dark_oak_fence_gate")
  g = GlobalScope.registerBlockGraphics(json, "acacia_fence_gate")
  g = GlobalScope.registerBlockGraphics(json, "spruce_door")
  g = GlobalScope.registerBlockGraphics(json, "birch_door")
  g = GlobalScope.registerBlockGraphics(json, "jungle_door")
  g = GlobalScope.registerBlockGraphics(json, "acacia_door")
  g = GlobalScope.registerBlockGraphics(json, "dark_oak_door")
  g = GlobalScope.registerBlockGraphics(json, "dragon_egg")
  g = GlobalScope.registerBlockGraphics(json, "grass_path")
  g = GlobalScope.registerBlockGraphics(json, "frame")
  g = GlobalScope.registerBlockGraphics(json, "end_gateway")
  g.blockShape = BlockShape(0x52)
  g = GlobalScope.registerBlockGraphics(json, "prismarine")
  g = GlobalScope.registerBlockGraphics(json, "seaLantern")
  g = GlobalScope.registerBlockGraphics(json, "white_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "orange_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "magenta_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "light_blue_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "yellow_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "lime_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "pink_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "gray_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "silver_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "cyan_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "purple_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "blue_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "brown_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "green_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "red_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "black_glazed_terracotta")
  g = GlobalScope.registerBlockGraphics(json, "concrete")
  g = GlobalScope.registerBlockGraphics(json, "concretePowder")
  g = GlobalScope.registerBlockGraphics(json, "podzol")
  g.mapColor.r = 0.5921568870544434'f32
  g.mapColor.g = 0.4274510145187378'f32
  g.mapColor.b = 0.3019607961177826'f32
  g.mapColor.a = 0.0'f32
  g = GlobalScope.registerBlockGraphics(json, "beetroot")
  g = GlobalScope.registerBlockGraphics(json, "stonecutter")
  g = GlobalScope.registerBlockGraphics(json, "glowingobsidian")
  g = GlobalScope.registerBlockGraphics(json, "netherreactor")
  g = GlobalScope.registerBlockGraphics(json, "info_update")
  g = GlobalScope.registerBlockGraphics(json, "info_update2")
  g = GlobalScope.registerBlockGraphics(json, "movingBlock")
  g = GlobalScope.registerBlockGraphics(json, "observer")
  g = GlobalScope.registerBlockGraphics(json, "stained_glass")
  g = GlobalScope.registerBlockGraphics(json, "stained_glass_pane")
  g = GlobalScope.registerBlockGraphics(json, "frosted_ice")
  g = GlobalScope.registerBlockGraphics(json, "reserved6")
  g = GlobalScope.registerBlockGraphics(json, "fire")
  for id in 1 .. 255:
    var graphics = BlockGraphics.mBlocks[id]
    var missing = false
    if graphics == nil:
      discard GlobalScope.registerBlockGraphics(json, $id)
      graphics = BlockGraphics.mBlocks[id]
      missing = true
    else:
      for face in 0 .. 5:
        if graphics.textureItems[face].name.len == 0:
          missing = true
          break
    if missing:
      discard graphics.setTextureItem("missing_tile", "missing_tile", "missing_tile", "missing_tile", "missing_tile", "missing_tile")
  strategy.destruct()

proc setMapColor(self: BlockGraphics, color: Color) {.impl: "blockgraphics_setMapColor".} =
  self.mapColor = color

proc teardownBlocks(T: typedesc[BlockGraphics]) {.impl: "blockgraphics_teardownBlocks".} =
  for i in 0 .. 255:
    BlockGraphics.mBlocks[i] = nil
  for i in 0 ..< BlockGraphics.mOwnedBlocks.len:
    let g = BlockGraphics.mOwnedBlocks[i]
    if g != nil:
      g.destruct()
    BlockGraphics.mOwnedBlocks[i] = nil
  BlockGraphics.mOwnedBlocks.setLen(0)
  BlockGraphics.mBlockLookupMap.clear()

proc reloadBlockUVs(T: typedesc[BlockGraphics], atlas: TextureAtlas) {.impl: "blockgraphics_reloadBlockUVs".} =
  if BlockGraphics.mTerrainTextureAtlas == atlas:
    for i in 0 .. 255:
      let g = BlockGraphics.mBlocks[i]
      if g != nil:
        for d in 0 .. 5:
          let face = int(Facing.DIRECTIONS[d])
          if g.textureNames[face].len != 0:
            g.textureItems[face] = BlockGraphics.mTerrainTextureAtlas.getTextureItem(g.textureNames[face])
          if g.carriedTextureNames[face].len != 0:
            g.carriedTextureItems[face] = BlockGraphics.mTerrainTextureAtlas.getTextureItem(g.carriedTextureNames[face])

proc getTextureItem(T: typedesc[BlockGraphics], name: string): var TextureAtlasItem {.impl: "blockgraphics_getTextureItem".} =
  BlockGraphics.mTerrainTextureAtlas.getTextureItem(name)

proc getBlock(self: BlockGraphics): Block {.impl: "blockgraphics_getBlock".} =
  self.blk

proc construct(self: BlockGraphics, name: string) {.impl: "blockgraphics_construct".} =
  self.blockId = 0
  self.blk = nil
  self.isotropicFaces = 0
  self.renderLayer = 3
  self.blockShape = bsBlock
  self.unk18 = false
  self.brightnessGamma = 1.0'f32
  self.mapColor = Color()
  self.soundType = BlockSoundType(0)
  self.visualShape = initAABB()
  self.blk = Block.lookupByName(name, true)
  self.blockId = self.blk.blockId.value

proc destruct(self: BlockGraphics) {.impl: "blockgraphics_destruct".} =
  discard

proc getMapColor(self: BlockGraphics, fullBlock: FullBlock): Color {.impl: "blockgraphics_getMapColor".} =
  self.mapColor

proc getMapColor(self: BlockGraphics): Color {.impl: "blockgraphics_getMapColorV2".} =
  self.mapColor

proc animateTick(self: BlockGraphics, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "blockgraphics_animateTick".} =
  discard

proc shouldRenderFace(self: BlockGraphics, region: BlockSource, pos: BlockPos, face: int8, shape: AABB): bool {.impl: "blockgraphics_shouldRenderFace".} =
  var up = false
  case face
  of 0:
    if not (0.0'f32 >= shape.min.y): return true
  of 1:
    up = true
    if shape.max.y < 1.0'f32: return true
  of 2:
    if not (0.0'f32 >= shape.min.z): return true
  of 3:
    if shape.max.z < 1.0'f32: return true
  of 4:
    if not (0.0'f32 >= shape.min.x): return true
  of 5:
    if shape.max.x < 1.0'f32: return true
  else: discard
  let fb = region.getBlockAndData(pos)
  result = true
  if BlockGraphics.mBlocks[fb.id.value] != nil:
    let other = Block.mBlocks[fb.id.value]
    if other != nil:
      if other == Block.mInvisibleBedrock:
        result = false
      else:
        var solid: bool
        if not other.hasProperty(BlockProperty(0x20)):
          if up:
            if other == Block.mTopSnow: return false
            if other == Block.mWoolCarpet: return false
          solid = other.isSolid()
        else:
          solid = LeafBlock.isDeepLeafBlock(region, pos)
        result = not solid

proc pickVariant(item: TextureAtlasItem, variant: int32): int =
  if variant < 0 or int(variant) >= item.uvs.len: 0 else: int(variant)

proc getTexture(self: BlockGraphics, face: int8, variant: int32, index: int32): lent TextureUVCoordinateSet {.impl: "blockgraphics_getTexture".} =
  let v = pickVariant(self.textureItems[face], variant)
  let list = addr self.textureItems[face].uvs[v]
  var i = int(index)
  if index < 0 or i >= list[].len:
    i = 0
  list[][i]

proc getTextureVariations(self: BlockGraphics, face: int8, variant: int32): lent seq[TextureUVCoordinateSet] {.impl: "blockgraphics_getTextureVariations".} =
  self.textureItems[face].uvs[pickVariant(self.textureItems[face], variant)]

proc pickWeighted(textures: seq[TextureUVCoordinateSet], value: float32): lent TextureUVCoordinateSet =
  var v = value
  if textures.len > 1:
    for i in 0 ..< textures.len - 1:
      if not (v > textures[i].weight):
        return textures[i]
      v = v - textures[i].weight
  textures[textures.len - 1]

proc getTexture(self: BlockGraphics, pos: BlockPos, face: int8, variant: int32): lent TextureUVCoordinateSet {.impl: "blockgraphics_getTextureV2".} =
  let v = pickVariant(self.textureItems[face], variant)
  let list = addr self.textureItems[face].uvs[v]
  if list[].len == 1:
    return list[][0]
  pickWeighted(list[], pos.randomFloat())

proc chooseRandomTexture(T: typedesc[BlockGraphics], value: float32, textures: seq[TextureUVCoordinateSet]): TextureUVCoordinateSet {.impl: "blockgraphics_chooseRandomTexture".} =
  pickWeighted(textures, value)

proc chooseRandomTexture2(T: typedesc[BlockGraphics], value: float32, textures: seq[TextureUVCoordinateSet]): TextureUVCoordinateSet {.impl: "blockgraphics_chooseRandomTexture2".} =
  if textures.len == 1:
    return textures[0]
  pickWeighted(textures, value)

proc getAtlasItem(self: BlockGraphics, face: int8): lent TextureAtlasItem {.impl: "blockgraphics_getAtlasItem".} =
  self.textureItems[face]

proc getCarriedTexture(self: BlockGraphics, face: int8, variant: int32, index: int32): TextureUVCoordinateSet {.impl: "blockgraphics_getCarriedTexture".} =
  self.carriedTexturePtr(face, variant, index)[]

proc isTextureIsotropic(self: BlockGraphics, face: int8): bool {.impl: "blockgraphics_isTextureIsotropic".} =
  ((self.isotropicFaces shr (uint32(face) and 0x1f)) and 1) != 0

proc randomlyModifyPosition(self: BlockGraphics, pos: BlockPos, seed: var int32): Vec3 {.impl: "blockgraphics_randomlyModifyPosition".} =
  seed = 0
  self.randomlyModifyPosition(pos)

proc randomlyModifyPosition(self: BlockGraphics, pos: BlockPos): Vec3 {.impl: "blockgraphics_randomlyModifyPositionV2".} =
  initVec3(pos)

proc getColor(self: BlockGraphics, data: int32): int32 {.impl: "blockgraphics_getColor".} =
  -1

proc getColor(self: BlockGraphics, region: BlockSource, pos: BlockPos): int32 {.impl: "blockgraphics_getColorV2".} =
  -1

proc getColorForParticle(self: BlockGraphics, region: BlockSource, pos: BlockPos, data: int32): int32 {.impl: "blockgraphics_getColorForParticle".} =
  self.getColor(region, pos)

proc isSeasonTinted(self: BlockGraphics, region: BlockSource, pos: BlockPos): bool {.impl: "blockgraphics_isSeasonTinted".} =
  false

proc setVisualShape(self: BlockGraphics, min: Vec3, max: Vec3) {.impl: "blockgraphics_setVisualShape".} =
  self.visualShape.set(min, max)

proc setVisualShape(self: BlockGraphics, shape: AABB) {.impl: "blockgraphics_setVisualShapeV2".} =
  self.visualShape.set(shape)

proc onGraphicsModeChanged(self: BlockGraphics, fancy: bool, a1: bool) {.impl: "blockgraphics_onGraphicsModeChanged".} =
  self.fancy = fancy
  if self.blockId == Block.mTallgrass.blockId.value:
    if a1:
      self.blockShape = bsCrossTexturePoly
    else:
      self.blockShape = bsCrossTexture
  elif self.blockId == Block.mDoublePlant.blockId.value:
    if a1:
      self.blockShape = bsDoublePlantPoly
    else:
      self.blockShape = bsDoublePlant

proc getTextureUVCoordinateSet(T: typedesc[BlockGraphics], name: string, variant: int32, index: int32): TextureUVCoordinateSet {.impl: "blockgraphics_getTextureUVCoordinateSet".} =
  BlockGraphics.mTerrainTextureAtlas.getTextureItem(name).uvs[variant][index]

proc getBlockShape(self: BlockGraphics): BlockShape {.impl: "blockgraphics_getBlockShape".} =
  self.blockShape

proc getIconYOffset(self: BlockGraphics): int32 {.impl: "blockgraphics_getIconYOffset".} =
  0

proc isAlphaTested(self: BlockGraphics): bool {.impl: "blockgraphics_isAlphaTested".} =
  self.renderLayer == 6 or self.renderLayer == 9 or (self.renderLayer == 5 and self.fancy)

proc getRenderLayer(self: BlockGraphics, region: BlockSource, pos: BlockPos): int32 {.impl: "blockgraphics_getRenderLayer".} =
  int32(self.blk.getRenderLayer())

proc getRenderLayer(self: BlockGraphics): int32 {.impl: "blockgraphics_getRenderLayerV2".} =
  int32(self.blk.getRenderLayer())

proc getExtraRenderLayers(self: BlockGraphics): int32 {.impl: "blockgraphics_getExtraRenderLayers".} =
  0

proc isFullAndOpaque(self: BlockGraphics): bool {.impl: "blockgraphics_isFullAndOpaque".} =
  let shape = int32(self.blockShape)
  if cast[uint32](shape - 0x54) < 2 or shape == 0x1f or shape == 0:
    if int32(self.blk.getRenderLayer()) != 3 and int32(self.blk.getRenderLayer()) != 7:
      return false
    var buffer = initAABB()
    buffer = self.getVisualShape(0'u8, buffer, false)
    let bounds = buffer.getBounds()

    feq(bounds.x, 1.0'f32) and feq(bounds.y, 1.0'f32) and feq(bounds.z, 1.0'f32)
  else:
    false

proc isFullAndOpaque(T: typedesc[BlockGraphics], blk: Block): bool {.impl: "blockgraphics_isFullAndOpaqueV2".} =
  BlockGraphics.mBlocks[blk.blockId.value].isFullAndOpaque()

proc getVisualShape(self: BlockGraphics, region: BlockSource, pos: BlockPos, buffer: var AABB, a3: bool): AABB {.impl: "blockgraphics_getVisualShape".} =
  self.getVisualShape(region.getData(pos), buffer, false)

proc getVisualShape(self: BlockGraphics, data: uint8, buffer: var AABB, a2: bool): AABB {.impl: "blockgraphics_getVisualShapeV2".} =
  self.visualShape

proc getFaceTextureIsotropic(self: BlockGraphics): uint32 {.impl: "blockgraphics_getFaceTextureIsotropic".} =
  self.isotropicFaces

proc getSoundType(self: BlockGraphics): BlockSoundType {.impl: "blockgraphics_getSoundType".} =
  self.soundType

proc lookupByName(T: typedesc[BlockGraphics], name: string, lowercase: bool): BlockGraphics {.impl: "blockgraphics_lookupByName".} =
  if name.len == 0:
    return nil
  var key = if lowercase: Util.toLower(name) else: name
  let found = BlockGraphics.mBlockLookupMap.getPtr(key)
  if found != nil:
    return found[]
  if key.find("tile.") == -1:
    key = "tile." & key
    let again = BlockGraphics.mBlockLookupMap.getPtr(key)
    if again != nil:
      return again[]
  nil
