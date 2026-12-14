import api
import game/components/componentstypes

const blockSoundNames = ["normal", "gravel", "wood", "grass", "metal", "stone", "cloth", "glass", "sand", "snow", "ladder",
                         "anvil", "slime", "silent", "itemframe", "default"]

proc blockSoundTypeFromString(T: typedesc[GlobalScope], name: string): BlockSoundType {.impl: "blockregistration_blockSoundTypeFromString".} =
  let key = Util.toLower(name)
  for i in 0 ..< blockSoundNames.len:
    if blockSoundNames[i] == key:
      return BlockSoundType(i)
  BlockSoundType(0x10)

proc registerBlockGraphics(T: typedesc[GlobalScope], json: JsonValue, name: string): BlockGraphics {.impl: "blockregistration_registerBlockGraphics".} =
  let g = newBlockGraphics(name)
  BlockGraphics.mOwnedBlocks.add(g)
  BlockGraphics.mBlocks[g.blockId] = g
  let entry = json.get(name, jsonNull())
  discard BlockGraphics.setTextures(g, entry.get("textures", jsonNull()))
  discard BlockGraphics.setCarriedTextures(g, entry.get("carried_textures", jsonNull()))
  discard BlockGraphics.setTextureIsotropic(g, entry.get("isotropic", jsonNull()))
  discard BlockGraphics.setBlockShape(g, entry.get("blockshape", jsonNull()))
  let gamma = entry.get("brightness_gamma", jsonNull())
  if not gamma.isNull() and gamma.isNumeric():
    g.brightnessGamma = gamma.asFloat(0.0'f32)
  discard BlockGraphics.setSoundType(g, entry.get("sound", jsonNull()))
  g
