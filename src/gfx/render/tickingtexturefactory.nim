import api
import game/components/componentstypes
import core/util/jsontext

proc createDynamicTextures(T: typedesc[TickingTextureFactory], atlas: TextureAtlas, textureGroup: MceTextureGroup) {.impl: "tickingtexturefactory_createDynamicTextures".} =
  var root = jsonNull()
  var data = ""
  discard Resource.load(ResourceLocation(path: "textures/flipbook_textures.json"), data)
  if not jsonParse(data, root, true):
    return
  for entry in root:
    let texturePath = entry["flipbook_texture"].asString("")
    let tileName = entry["atlas_tile"].asString("")
    let atlasIndex = entry["atlas_index"].asInt(0)
    let replicate = entry["replicate"].asInt(1)
    let ticksPerFrame = entry["ticks_per_frame"].asInt(1)
    var frames: seq[int32]
    let framesJson = entry["frames"]
    if framesJson.isArray():
      let count = framesJson.size()
      frames.setLen(int(cast[uint32](count)))
      for i in 0 ..< count:
        frames[i] = framesJson[int(i)].asInt(0)
    let item = addr atlas.getTextureItem(tileName)
    let group = item[].uvs[atlasIndex]
    if not entry["atlas_tile_variant"].isNull():
      var variant = entry["atlas_tile_variant"].asInt(0)
      if variant < 0 or int32(group.len) <= variant:
        variant = 0
      let texture = newFlipbookTexture(textureGroup, group[variant], ResourceLocation(path: texturePath), frames,
        atlas.getPadSize(), replicate, ticksPerFrame)
      textureGroup.addTickingTexture(texture)
    else:
      for uv in group:
        let texture = newFlipbookTexture(textureGroup, uv, ResourceLocation(path: texturePath), frames,
          atlas.getPadSize(), replicate, ticksPerFrame)
        textureGroup.addTickingTexture(texture)
