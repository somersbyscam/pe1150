import api
import game/components/componentstypes
import core/util/jsontext
import gfx/mce/gfxmcemath
import gfx/render/gfxrendertypes
from gamemath import arctan2, cos, sin, sqrt
from std/strutils import rfind, find, startsWith, endsWith, split

type
  MaterialNode = ref object
    name: string
    parentName: string
    json: JsonValue
    children: seq[MaterialNode]

proc treeNode(tree: var HashMap[string, MaterialNode], name: string): MaterialNode =
  result = tree.getOrDefault(name)
  if result == nil:
    result = MaterialNode(name: name)
    tree[name] = result

proc versionContents(manager: ResourcePackManager, location: ResourceLocation): seq[string] {.raises: [].} =
  for version in manager.loadAllVersionsOf(location):
    result.add version

func depthFuncValue(name: string): uint8 =
  case name
  of "Always": 2
  of "Equal": 0
  of "NotEqual": 1
  of "Less": 3
  of "Greater": 4
  of "GreaterEqual": 5
  of "LessEqual": 6
  else: 0

func blendFuncValue(name: string): uint8 =
  case name
  of "DestColor": 0
  of "SourceColor": 1
  of "Zero": 2
  of "One": 3
  of "OneMinusDestColor": 4
  of "OneMinusSrcColor": 5
  of "SourceAlpha": 6
  of "DestAlpha": 7
  of "OneMinusSrcAlpha": 8
  else: 0

func stencilOpValue(name: string): uint8 =
  case name
  of "Keep": 1
  of "Replace": 3
  else: 0

func textureFilterValue(name: string): uint8 =
  case name
  of "Point": 0
  of "Bilinear": 1
  of "MipMapBilinear": 2
  of "TexelAA": 3
  else: 0

func textureWrapValue(name: string): uint8 =
  case name
  of "Repeat": 1
  of "Clamp": 0
  else: 0

func stateNameValue(name: string): int32 =
  case name
  of "DisableDepthTest": 1
  of "Blending": 2
  of "DisableCulling": 3
  of "DisableColorWrite": 4
  of "DisableAlphaWrite": 5
  of "DisableDepthWrite": 6
  of "StencilWrite": 7
  of "InvertCulling": 8
  of "EnableStencilTest": 9
  of "EnableAlphaToCoverage": 10
  else: 0

proc parseDepthFunc(json: JsonValue, key: string, dest: var uint8) =
  let value = json.get(key, jsonNull())
  if not value.isNull():
    dest = depthFuncValue(value.asString())

proc parseBlendFunc(json: JsonValue, key: string, dest: var uint8): bool =
  let value = json.get(key, jsonNull())
  if value.isNull():
    return false
  dest = blendFuncValue(value.asString())
  true

proc parseStencilOp(json: JsonValue, key: string, dest: var uint8) =
  let value = json.get(key, jsonNull())
  if not value.isNull():
    dest = stencilOpValue(value.asString())

proc parseStencilFace(json: JsonValue, key: string, face: var MceStencilFaceDescription) =
  let value = json.get(key, jsonNull())
  if not value.isNull():
    parseDepthFunc(value, "stencilFunc", face.stencilFunc)
    parseStencilOp(value, "stencilFailOp", face.unk3)
    parseStencilOp(value, "stencilDepthFailOp", face.unk1)
    parseStencilOp(value, "stencilPassOp", face.unk2)

func glBlendFactor(value: uint8): uint32 =
  const table = [0x306'u32, 0x300, 0, 1, 0x307, 0x301, 0x302, 0, 0x303]
  if value < 9: table[value] else: 0

func glCompareFunc(value: uint8): uint32 =
  const table = [0x202'u32, 0x205, 0x207, 0x201, 0x204, 0x206, 0x203]
  if value < 7: table[value] else: 0

func glStencilOpEnum(value: uint8): uint32 =
  case value
  of 3: 0x1e01
  of 1: 0x1e00
  else: 0

func `<`(a, b: ResourceLocation): bool =
  a.path < b.path

proc constructEmpty(pair: var TexturePair) =
  construct(MceTexture(pair))
  pair.textureData = MceTextureContainer(description: MceTextureDescription(arraySize: 1, mipCount: 1,
    sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8)))
  pair.unk78 = true

proc pairAt(self: MceTextureGroup, location: ResourceLocation): ref TexturePair =
  result = self.textures.getOrDefault(location)
  if result == nil:
    result = (ref TexturePair)()
    constructEmpty(result[])
    self.textures[location] = result

proc queryShaderPrecision(shaderType: uint32): array[3, int32] =
  for i in 0 .. 2:
    var range: array[2, int32]
    var precision: int32
    glGetShaderPrecisionFormat(shaderType, 0x8df0'u32 + uint32(i), addr range[0], addr precision)
    result[i] = precision

proc shaderPrecision(bits: int32): string =
  if not MceRenderMaterial.vertexPrecisionQueried:
    MceRenderMaterial.vertexPrecision = queryShaderPrecision(0x8b31)
    MceRenderMaterial.vertexPrecisionQueried = true
  if not MceRenderMaterial.fragmentPrecisionQueried:
    MceRenderMaterial.fragmentPrecision = queryShaderPrecision(0x8b30)
    MceRenderMaterial.fragmentPrecisionQueried = true
  var index = 0
  if MceRenderMaterial.vertexPrecision[0] < bits and MceRenderMaterial.vertexPrecision[1] < bits and
      MceRenderMaterial.vertexPrecision[2] < bits:
    index = 2
  elif MceRenderMaterial.vertexPrecision[0] < bits:
    index = if MceRenderMaterial.vertexPrecision[1] < bits: 2 else: 1
  MceRenderMaterial.precisionNames[index]

proc mceGlProcLoader(name: cstring): pointer {.nimcall, raises: [].} =
  McePlatformOGL.GetProcAddress(name)

proc setDimensionsFrom(context: var MceRenderContext, texture: MceTexturePtr) =
  let description = getDescription(deref(texture)[])
  setTextureDimensions(MceGlobalConstantBuffers.instance.shaderConstants, context,
    Vec3(x: float32(float64(description.width)), y: float32(float64(description.height)),
      z: float32(float64(description.mipCount))))

proc moveTextureHandles(self: var MceTextureOGL, other: var MceTextureOGL) =
  if addr(self) == addr(other):
    return
  if self.glTexture != 0:
    deleteTexture(self)
  self.glTexture = other.glTexture
  self.unk30 = other.unk30
  self.unk34 = other.unk34
  self.unk38 = other.unk38
  self.unk3c = other.unk3c
  other.unk30 = 0
  other.glTexture = 0
  other.unk38 = 0
  other.unk34 = 0
  other.unk3c = 0

func atoi32(text: string): int32 =
  var i = 0
  while i < text.len and text[i] in {' ', '\t', '\n', '\v', '\f', '\r'}:
    inc i
  var negative = false
  if i < text.len and text[i] in {'+', '-'}:
    negative = text[i] == '-'
    inc i
  var value = 0'u64
  while i < text.len and text[i] in {'0' .. '9'}:
    value = min(value * 10 + uint64(ord(text[i]) - ord('0')), 0x80000000'u64)
    inc i
  if negative:
    return int32(-int64(value))
  int32(min(value, 0x7fffffff'u64))

func glPrimitiveMode(mode: McePrimitiveMode): uint32 =
  const table = [0'u32, 4, 4, 5, 1, 3]
  table[ord(mode)]

proc writeMatrix(constant: MceShaderConstantBase, index: int, value: Matrix) =
  cast[ptr array[2, Matrix]](MceShaderConstantMatrix4x4(constant).data)[][index] = value
  constant.dirty = true

template bindConstant(field: untyped, uniformName: string, kind: MceShaderPrimitiveTypes, T: typedesc) =
  block:
    let found = self.container[].getUnspecializedShaderConstant(uniformName)
    if found != nil:
      field = if found.getType() == kind: T(found) else: nil

proc construct(self: var MceGlobalConstantBuffers) {.impl: "mce_construct".} =
  self.renderChunkConstants = newMceRenderChunkConstants()
  self.worldConstants = newMceWorldConstants()
  self.worldConstantsHolographic = newMceWorldConstantsHolographic()
  self.perFrameConstants = newMcePerFrameConstants()
  self.entityConstants = newMceEntityConstants()
  self.shaderConstants = newMceShaderConstants()
  self.weatherConstants = newMceWeatherConstants()
  self.flipbookTextureConstants = newMceFlipbookTextureConstants()
  self.textConstants = newMceTextConstants()

proc destruct(self: var MceCamera) {.impl: "mce_destruct".} = discard

proc destruct(self: MceRenderStageWithFrameBufferObject) {.impl: "mce_destructV2".} =
  self.unk68.reset()
  destruct(self.frameBuffer)
  MceRenderStage_destruct(self)

proc construct(self: MceMultisampledRenderStageWithFrameBufferObject) {.impl: "mce_constructV2".} =
  construct(MceRenderStage(self))
  construct(self.frameBuffer)
  self.unk68.reset()
  self.resolveSource = nil

proc preRender(self: MceMultisampledRenderStageWithFrameBufferObject, context: var RenderGraphContext) {.impl: "mce_preRender".} =
  MceRenderStageWithFrameBufferObject_preRender(self, context)

proc postRender(self: MceMultisampledRenderStageWithFrameBufferObject, context: var RenderGraphContext) {.impl: "mce_postRender".} =
  if self.resolveSource == nil:
    if getFrameBufferDescription(self.frameBuffer).sampleDescription.count >= 2:
      resolveFrameBuffer(self.frameBuffer)
      self.wasUsed = true
  else:
    resolveFrameBuffer(self.resolveSource.frameBuffer, self.frameBuffer)
    self.wasUsed = true
  MceRenderStageWithFrameBufferObject_postRender(self, context)

proc setResolveRenderStageSource(self: MceMultisampledRenderStageWithFrameBufferObject, source: MceRenderStageWithFrameBufferObject) {.impl: "mce_setResolveRenderStageSource".} =
  self.resolveSource = source

proc destruct(self: MceMultisampledRenderStageWithFrameBufferObject) {.impl: "mce_destructV3".} =
  self.unk68.reset()
  destruct(self.frameBuffer)
  MceRenderStage_destruct(self)

proc addRenderStage(self: var MceRenderGraph, bits: EyeRenderingModeBit, stage: MceRenderStage) {.impl: "mce_addRenderStage".} =
  stage.eyeRenderingModeBits = bits
  stage.unk15 = true
  self.stages.add stage

proc addScreenToRenderGraph(self: var MceRenderGraph, screen: AbstractScreen) {.impl: "mce_addScreenToRenderGraph".} =
  let mode = screen.getEyeRenderingMode()
  for stage in self.stages:
    if (int32(stage.eyeRenderingModeBits) and mode) != 0:
      stage.screens.add screen

proc render(self: var MceRenderGraph, context: var RenderGraphContext) {.impl: "mce_render".} =
  for stage in self.stages:
    self.usedStages.incl(cast[pointer](stage))
  for p in self.usedStages:
    cast[MceRenderStage](p).preRenderUpdate(context)
  for stage in self.stages:
    if stage.unk16 or stage.screens.len != 0:
      stage.preRender(context)
      stage.render(context)
      stage.postRender(context)
  for p in self.usedStages:
    cast[MceRenderStage](p).postRenderUpdate(context)

proc cleanupRenderScreens(self: var MceRenderGraph) {.impl: "mce_cleanupRenderScreens".} =
  for stage in self.stages:
    stage.screens.setLen(0)
  self.usedStages.clear()

proc cleanupRenderStage(self: var MceRenderGraph) {.impl: "mce_cleanupRenderStage".} =
  for stage in self.stages:
    if stage != nil:
      stage.wasUsed = false

proc clearRenderGraph(self: var MceRenderGraph) {.impl: "mce_clearRenderGraph".} =
  for stage in self.stages:
    if stage != nil:
      stage.destruct()
  self.stages.setLen(0)
  self.usedStages.clear()

proc construct(self: MceRenderMaterialGroup) {.impl: "mce_constructV3".} =
  construct(AppPlatformListener(self), false)
  self.materials = default(HashMap[string, MceRenderMaterial])
  self.materialPtrs = default(HashSetStd[pointer])
  self.listLocation = ResourceLocation(path: "")
  self.mutex = 0
  self.suspended = false
  self.resourcePackManager = nil
  self.resourceLoadManager = nil

proc destruct(self: MceRenderMaterialGroup) {.impl: "mce_destructV4".} =
  for p in self.materialPtrs:
    let materialPtr {.cursor.} = cast[MceMaterialPtr](p)
    materialPtr.group = nil
    materialPtr.material = nil
  self.materialPtrs.clear()
  self.materials.clear()
  AppPlatformListener_destruct(self)

proc fireGroupDestroyed(self: MceRenderMaterialGroup) {.impl: "mce_fireGroupDestroyed".} =
  for p in self.materialPtrs:
    let materialPtr {.cursor.} = cast[MceMaterialPtr](p)
    materialPtr.group = nil
    materialPtr.material = nil

proc material(self: MceRenderMaterialGroup, a0: string, a1: string): MceRenderMaterial {.impl: "mce_material".} =
  let key = a0 & a1
  self.materials.mgetOrPut(key, nil)

proc getParent(T: typedesc[Mce], a0: string, a1: string): tuple[name: string, parent: string] {.impl: "mce_getParent".} =
  let pos = a0.rfind(':')
  if pos == -1:
    result.name = a0 & a1
    result.parent = ""
  else:
    result.name = a0[0 ..< pos] & a1
    result.parent = a0[pos + 1 .. ^1] & a1

proc isMaterialGroup(T: typedesc[Mce], json: JsonValue): bool {.impl: "mce_isMaterialGroup".} =
  not json.get("vertexShader", jsonNull()).isString()

var shaderPaths {.threadvar.}: ptr Table[string, string]

proc shaderPath(name: string): string =
  if shaderPaths == nil:
    return Resource.getPath(ResourceLocation(path: name))
  if name in shaderPaths[]:
    return shaderPaths[].getOrDefault(name)
  result = Resource.getPath(ResourceLocation(path: name))
  shaderPaths[][name] = result

proc loadList(self: MceRenderMaterialGroup, resourcePackManager: var ResourcePackManager) {.impl: "mce_loadList".} =
  # paths are valid only while loading this material list
  var paths: Table[string, string]
  let previous = shaderPaths
  shaderPaths = addr paths
  defer: shaderPaths = previous
  var root = jsonNull()
  var lists = versionContents(resourcePackManager, self.listLocation)
  while lists.len != 0:
    if jsonParse(lists[^1], root, true):
      for entry in root:
        let path = entry.get("path", jsonNull()).asString()
        let base = newMceRenderMaterial()
        for define in entry["defines"]:
          base.defines.incl define.asString()
        let tag = entry.get("tag", jsonNull()).asString()
        var merged = jsonNull()
        var versions = versionContents(resourcePackManager, ResourceLocation(path: path))
        while versions.len != 0:
          var patch = jsonNull()
          if jsonParse(versions[0], patch, true):
            assign(merged, JsonUtil.patchJson(merged, patch, ':'))
          versions.delete(0)
        if Mce.isMaterialGroup(merged):
          self.loadMaterialSet(merged, base, tag)
        else:
          let name = Util.getFileName(path)
          discard self.material(name, tag)
          self.materials[name & tag] = newMceRenderMaterial(merged, base)
    lists.setLen(lists.len - 1)
  for material in self.materials.values:
    if material.shader != nil:
      material.shader.finalizeShaderUniforms()
  MceShader.freeCompilerResources()

proc loadMaterialSet(self: MceRenderMaterialGroup, json: JsonValue, parent: MceRenderMaterial, a2: string) {.impl: "mce_loadMaterialSet".} =
  var tree: HashMap[string, MaterialNode]
  for member in json.getMemberNames():
    let (name, parent) = Mce.getParent(member, a2)
    let value = json.get(member, jsonNull())
    let parentNode = treeNode(tree, parent)
    let node = treeNode(tree, name)
    node.parentName = parent
    node.json = value
    parentNode.children.add node
  let root = tree.getOrDefault("")
  if root != nil:
    var queue = @[root]
    var head = 0
    while head < queue.len:
      let node = queue[head]
      inc head
      if node.name.len != 0:
        if node.name notin self.materials:
          var base = self.materials.getOrDefault(node.parentName)
          if base == nil:
            base = parent
          discard self.materials.mgetOrPut(node.name, nil)
          self.materials[node.name] = newMceRenderMaterial(node.json, base)
      for child in node.children:
        queue.add child

proc destruct(self: MceRenderMaterial) {.impl: "mce_destructV5".} =
  self.shader = nil
  self.defines.clear()

proc loadList(self: MceRenderMaterialGroup, location: ResourceLocation, resourcePackManager: var ResourcePackManager, resourceLoadManager: var ResourceLoadManager) {.impl: "mce_loadListV2".} =
  threadMutexLock(addr self.mutex)
  discard threadAtomicXchg8(addr self.suspended, 1)
  self.resourceLoadManager = addr resourceLoadManager
  self.resourcePackManager = resourcePackManager
  let first = self.listLocation.path.len == 0
  if first:
    self.initListener(1.0)
  else:
    self.materials.clear()
  self.listLocation = location
  self.loadList(self.resourcePackManager)
  if not first:
    for p in self.materialPtrs:
      cast[MceMaterialPtr](p).onGroupReloaded()
  threadMutexUnlock(addr self.mutex)

proc fireGroupReloaded(self: MceRenderMaterialGroup) {.impl: "mce_fireGroupReloaded".} =
  for p in self.materialPtrs:
    cast[MceMaterialPtr](p).onGroupReloaded()

proc getMaterial(self: MceRenderMaterialGroup, name: string): MceMaterialPtr {.impl: "mce_getMaterial".} =
  newMceMaterialPtr(self, name)

proc startLoadAsync(self: MceRenderMaterialGroup) {.impl: "mce_startLoadAsync".} =
  if self.resourceLoadManager != nil:
    discard threadAtomicXchg8(addr self.suspended, 0)
    let group = self
    proc compileAll() {.closure, raises: [].} =
      var materials: seq[MceRenderMaterial]
      for material in group.materials.values:
        materials.add material
      var next = 0
      while true:
        threadMutexLock(addr group.mutex)
        if group.suspended:
          discard threadAtomicXchg8(addr group.suspended, 0)
          materials.setLen(0)
          for material in group.materials.values:
            materials.add material
          next = 0
        if next >= materials.len:
          threadMutexUnlock(addr group.mutex)
          break
        materials[next].compileShader()
        inc next
        threadMutexUnlock(addr group.mutex)
    self.resourceLoadManager[].loadResource(ResourceLoadType(0x200), ResourceLoadType(0), nil, compileAll)

proc addRef(self: MceRenderMaterialGroup, materialPtr: MceMaterialPtr) {.impl: "mce_addRef".} =
  self.materialPtrs.incl(cast[pointer](materialPtr))

proc removeRef(self: MceRenderMaterialGroup, materialPtr: MceMaterialPtr) {.impl: "mce_removeRef".} =
  self.materialPtrs.excl(cast[pointer](materialPtr))

proc getMaterialPtr(self: MceRenderMaterialGroup, name: string): MceRenderMaterial {.impl: "mce_getMaterialPtr".} =
  self.materials.getOrDefault(name)

proc getMaterial2(self: MceRenderMaterialGroup, name: string): MceRenderMaterial {.impl: "mce_getMaterial2".} =
  self.materials.getOrDefault(name)

proc getMaterialOrDefault(self: MceRenderMaterialGroup, name: string, default: MceRenderMaterial): MceRenderMaterial {.impl: "mce_getMaterialOrDefault".} =
  let found = self.materials.getOrDefault(name)
  if found != nil: found else: default

proc onAppSuspended(self: MceRenderMaterialGroup) {.impl: "mce_onAppSuspended".} =
  discard threadAtomicXchg8(addr self.suspended, 1)
  threadMutexLock(addr self.mutex)
  for material in self.materials.values:
    construct(material)
  threadMutexUnlock(addr self.mutex)

proc onAppResumed(self: MceRenderMaterialGroup) {.impl: "mce_onAppResumed".} =
  threadMutexLock(addr self.mutex)
  discard threadAtomicXchg8(addr self.suspended, 1)
  self.materials.clear()
  threadMutexUnlock(addr self.mutex)
  self.loadList(self.resourcePackManager)
  for p in self.materialPtrs:
    cast[MceMaterialPtr](p).onGroupReloaded()

proc construct(self: MceRenderStage) {.impl: "mce_constructV4".} =
  self.screens = @[]
  self.eyeRenderingModeBits = EyeRenderingModeBit(0)
  self.wasUsed = false
  self.unk15 = false
  self.unk16 = true
  self.unk18 = 1

proc preRenderUpdate(self: MceRenderStage, context: var RenderGraphContext) {.impl: "mce_preRenderUpdate".} =
  for screen in self.screens:
    screen.preRenderUpdate(context)

proc postRenderUpdate(self: MceRenderStage, context: var RenderGraphContext) {.impl: "mce_postRenderUpdate".} =
  for screen in self.screens:
    screen.postRenderUpdate(context)

proc preRender(T: typedesc[MceRenderStage], self: MceRenderStage, context: var RenderGraphContext) {.impl: "mce_preRenderV2".} =
  MceRendererSettings.instance.unk34 = self.unk18

proc render(self: MceRenderStage, context: var RenderGraphContext) {.impl: "mce_renderV2".} =
  for screen in self.screens:
    let passes = uint16(screen.getNumberOfRenderPasses())
    var pass = 0'u16
    while pass != passes:
      var screenContext = initScreenContext(context, pass)
      screen.render(screenContext)
      context.uiScreenContext.renderContext.cleanup()
      self.wasUsed = true
      inc pass

proc postRender(T: typedesc[MceRenderStage], self: MceRenderStage, context: var RenderGraphContext) {.impl: "mce_postRenderV2".} = discard

proc stageWasUsed(self: MceRenderStage): bool {.impl: "mce_stageWasUsed".} =
  self.wasUsed

proc getEyeRenderingModeBits(self: MceRenderStage): EyeRenderingModeBit {.impl: "mce_getEyeRenderingModeBits".} =
  self.eyeRenderingModeBits

proc destruct(self: MceRenderStage) {.impl: "mce_destructV6".} =
  self.screens = @[]

proc preRender(self: MceRenderStageWithFrameBufferObject, context: var RenderGraphContext) {.impl: "mce_preRenderV3".} =
  MceRenderStage.preRender(self, context)
  let description = getFrameBufferDescription(self.frameBuffer)
  bindFrameBuffer(self.frameBuffer)
  if context.renderContext != nil:
    setViewport(context.renderContext[], description.width, description.height, 0.0, 1.0)
  clearColorAttachment(self.frameBuffer)
  clearDepthStencilAttachment(self.frameBuffer)

proc setupStage(self: MceRenderStageWithFrameBufferObject, context: var RenderGraphContext, clear: bool) {.impl: "mce_setupStage".} =
  let description = getFrameBufferDescription(self.frameBuffer)
  bindFrameBuffer(self.frameBuffer)
  if context.renderContext != nil:
    setViewport(context.renderContext[], description.width, description.height, 0.0, 1.0)
  if clear:
    clearColorAttachment(self.frameBuffer)
    clearDepthStencilAttachment(self.frameBuffer)

proc postRender(self: MceRenderStageWithFrameBufferObject, context: var RenderGraphContext) {.impl: "mce_postRenderV3".} = discard

proc getInstance(T: typedesc[MceShaderGroup]): MceShaderGroup {.impl: "mce_getInstance".} =
  if MceShaderGroup.instance == nil:
    MceShaderGroup.instance = newMceShaderGroup()
  MceShaderGroup.instance

proc destroyInstance(T: typedesc[MceShaderGroup]) {.impl: "mce_destroyInstance".} =
  let old = MceShaderGroup.instance
  MceShaderGroup.instance = nil
  if old != nil:
    old.destruct()

proc loadShader(self: MceShaderGroup, a0: string, a1: string, a2: string, a3: string): MceShader {.impl: "mce_loadShader".} =
  let vertexPath = shaderPath(a1)
  let fragmentPath = shaderPath(a2)
  let geometryPath = shaderPath(a3)
  for shader in self.shaders:
    if shader.isBuiltFrom(a0, vertexPath, fragmentPath, geometryPath):
      return shader
  let vertex = self.getShaderProgram(MceShaderType(0), a1, a0, vertexPath)
  let fragment = self.getShaderProgram(MceShaderType(1), a2, a0, fragmentPath)
  let geometry = self.getShaderProgram(MceShaderType(2), a3, a0, geometryPath)
  result = newMceShader(vertex, fragment, geometry)
  self.shaders.add result

proc getShaderProgram(self: MceShaderGroup, shaderType: MceShaderType, a1: string, a2: string, a3: string): MceShaderProgram {.impl: "mce_getShaderProgram".} =
  let key = a2 & a3
  if key in self.programs:
    return self.programs.getOrDefault(key)
  var source = ""
  if a1.len != 0:
    if Resource.load(ResourceLocation(path: a1), source) and source.len != 0:
      let pos = source.find('\n')
      source.insert(a2, pos + 1)
  result = newMceShaderProgram(shaderType, source, key, a1)
  self.programs[key] = result

proc onAppSuspended(self: MceShaderGroup) {.impl: "mce_onAppSuspendedV2".} =
  for shader in self.shaders:
    if shader != nil:
      shader.destruct()
  self.shaders.setLen(0)
  for program in self.programs.values:
    if program != nil:
      program.destruct()
  self.programs.clear()
  MceShader.resetLastProgram()

proc destruct(self: MceShaderGroup) {.impl: "mce_destructV7".} =
  for program in self.programs.values:
    if program != nil:
      program.destruct()
  self.programs.clear()
  for shader in self.shaders:
    if shader != nil:
      shader.destruct()
  self.shaders.setLen(0)
  AppPlatformListener_destruct(self)

proc construct(self: MceShaderGroup) {.impl: "mce_constructV5".} =
  construct(AppPlatformListener(self))
  self.shaders = @[]
  self.programs = initHashMap[string, MceShaderProgram]()

proc preRender(self: MceRenderStageWithDefaultBackBuffer, context: var RenderGraphContext) {.impl: "mce_preRenderV4".} =
  MceRenderStage.preRender(self, context)
  if context.renderContext != nil:
    setRenderTarget(context.renderContext[])

proc postRender(self: MceRenderStageWithDefaultBackBuffer, context: var RenderGraphContext) {.impl: "mce_postRenderV4".} = discard

proc destruct(self: MceRenderStageWithDefaultBackBuffer) {.impl: "mce_destructV8".} =
  MceRenderStage_destruct(self)

proc setWorldSpaceViewVectors(self: var MceCamera) {.impl: "mce_setWorldSpaceViewVectors".} =
  let view = self.viewMatrixStack.top()
  self.worldForward = Vec3(x: view.m[2], y: view.m[6], z: view.m[10])
  self.worldRight = Vec3(x: view.m[0], y: view.m[4], z: view.m[8])
  self.worldUp = Vec3(x: view.m[1], y: view.m[5], z: view.m[9])

proc getForward(self: MceCamera): Vec3 {.impl: "mce_getForward".} =
  let view = self.viewMatrixStack.top()
  Vec3(x: view.m[2], y: view.m[6], z: view.m[10])

proc getRight(self: MceCamera): Vec3 {.impl: "mce_getRight".} =
  let view = self.viewMatrixStack.top()
  Vec3(x: view.m[0], y: view.m[4], z: view.m[8])

proc getUp(self: MceCamera): Vec3 {.impl: "mce_getUp".} =
  let view = self.viewMatrixStack.top()
  Vec3(x: view.m[1], y: view.m[5], z: view.m[9])

proc setWorldSpacePosition(self: var MceCamera, position: Vec3) {.impl: "mce_setWorldSpacePosition".} =
  self.worldPosition = position

proc getWorldRightVector(self: MceCamera): Vec3 {.impl: "mce_getWorldRightVector".} =
  self.worldRight

proc getWorldUpVector(self: MceCamera): Vec3 {.impl: "mce_getWorldUpVector".} =
  self.worldUp

proc getWorldForwardVector(self: MceCamera): Vec3 {.impl: "mce_getWorldForwardVector".} =
  self.worldForward

proc getWorldPosition(self: MceCamera): Vec3 {.impl: "mce_getWorldPosition".} =
  self.worldPosition

proc getPosition(self: MceCamera): Vec3 {.impl: "mce_getPosition".} =
  let view = self.viewMatrixStack.top()
  Vec3(x: view.m[12], y: view.m[13], z: view.m[14])

proc getModelViewProjectionMatrix(self: MceCamera): Matrix {.impl: "mce_getModelViewProjectionMatrix".} =
  let projView = matMul(self.projectionMatrixStack.top()[], self.viewMatrixStack.top()[])
  matMul(projView, self.worldMatrixStack.top()[])

proc construct(self: var MceConstantBufferMetaDataManager) {.impl: "mce_constructV6".} =
  self.constantBuffers = @[]
  self.unkc.clear()

proc destruct(self: var MceConstantBufferMetaDataManager) {.impl: "mce_destructV9".} =
  self.unkc.clear()
  self.constantBuffers = @[]

proc loadJsonFile(self: var MceConstantBufferMetaDataManager, manager: var MceGlobalConstantBufferManager, path: string) {.impl: "mce_loadJsonFile".} =
  var root = jsonNull()
  discard jsonParse(path, root, true)
  let names = root.getMemberNames()

  if self.constantBuffers.len + names.len > 0:
    var reserved = newSeqOfCap[MceConstantBufferMetaData](max(self.constantBuffers.len, names.len))
    for item in self.constantBuffers.mitems:
      reserved.add move(item)
    self.constantBuffers = move(reserved)
  var index = 0
  for bufferJson in root:
    self.constantBuffers.add initMceConstantBufferMetaData()
    let buffer = addr self.constantBuffers[^1]
    buffer.name = names[index]
    inc index
    for uniformJson in bufferJson:
      let nameJson = uniformJson.get("Name", jsonNull())
      let typeJson = uniformJson.get("Type", jsonNull())
      let elementsJson = uniformJson.get("Elements", jsonNull())
      var elements = 0'u32
      if not elementsJson.isNull():
        elements = elementsJson.asUInt()
      let name = nameJson.asString()
      let typeName = typeJson.asString()
      self.unkc.incl name
      const typeNames = ["UnknownPrimitiveType", "Float1", "Float2", "Float3", "Float4", "Int1", "Int2", "Int3",
        "Int4", "Matrix2x2", "Matrix3x3", "Matrix4x4", "Sampler1d", "Sampler2d", "Sampler3d"]
      var primitiveType = cast[MceShaderPrimitiveTypes](15'u8)
      for i, candidate in typeNames:
        if typeName == candidate:
          primitiveType = MceShaderPrimitiveTypes(i)
          break
      var offset = 0'u32
      if buffer.uniforms.len != 0:
        let last = buffer.uniforms[^1]
        let size = MceShaderPrimitiveTypeHelper.sizeInBytesFromShaderPrimitiveType(primitiveType)
        offset = MceAlignmentHelper.getAlignedOffset(last.getUniformSize() + last.offset,
          size * (if elements == 0: 1'u32 else: elements))
      buffer.uniforms.add initMceUniformMetaData()
      let uniform = addr buffer.uniforms[^1]
      uniform.count = elements
      uniform.primitiveType = primitiveType
      uniform.unkc = buffer
      uniform.name = name
      uniform.offset = offset
  self.allocateConstantBufferContainers(manager)

proc allocateConstantBufferContainers(self: var MceConstantBufferMetaDataManager, manager: var MceGlobalConstantBufferManager) {.impl: "mce_allocateConstantBufferContainers".} =
  if manager.containers.len == 0:
    manager.containers = newSeqOfCap[MceConstantBufferContainer](self.constantBuffers.len)
  for buffer in self.constantBuffers:
    manager.containers.add initMceConstantBufferContainer()
    let container = addr manager.containers[^1]
    reserveMemoryForShaderConstants(MceConstantBufferContainerBase(container[]), uint32(buffer.uniforms.len),
      buffer.getRequiredSpaceForUniforms())
    container.name = buffer.name
    for uniform in buffer.uniforms:
      container[].registerReflectedShaderParameter(uniform)
    container[].finalizeConstantBufferLayout()

proc findUniformMetaData(self: MceConstantBufferMetaDataManager, name: string): ptr MceUniformMetaData {.impl: "mce_findUniformMetaData".} =
  for buffer in self.constantBuffers:
    for i in 0 ..< buffer.uniforms.len:
      if buffer.uniforms[i].name == name:
        result = unsafeAddr buffer.uniforms[i]
        break

proc findConstantBuffer(self: var MceConstantBufferMetaDataManager, name: string): ptr MceConstantBufferMetaData {.impl: "mce_findConstantBuffer".} =
  for buffer in self.constantBuffers.mitems:
    if buffer.name == name:
      return addr buffer
  nil

proc getUniformMetaDataByName(self: MceConstantBufferMetaData, name: string): ptr MceUniformMetaData {.impl: "mce_getUniformMetaDataByName".} =
  for i in 0 ..< self.uniforms.len:
    if self.uniforms[i].name == name:
      return unsafeAddr self.uniforms[i]
  nil

proc getAlignedOffset(T: typedesc[MceAlignmentHelper], offset: uint32, size: uint32): uint32 {.impl: "mce_getAlignedOffset".} =
  var pad = 0x10'u32 - (offset and 0xf)
  if size <= pad:
    pad = 0
  if (offset and 0xf) == 0:
    pad = 0
  pad + offset

proc construct(self: MceConstantBufferConstantsBase) {.impl: "mce_constructV7".} =
  self.container = nil

proc destruct(self: MceConstantBufferConstantsBase) {.impl: "mce_destructV10".} = discard

proc sync(self: MceConstantBufferConstantsBase, context: var MceRenderContext) {.impl: "mce_sync".} =
  if self.container != nil:
    sync(self.container[], context)

proc construct(self: MceEntityConstants) {.impl: "mce_constructV8".} =
  construct(MceConstantBufferConstantsBase(self))
  self.overlayColor = nil
  self.tileLightColor = nil
  self.changeColor = nil
  self.glintColor = nil
  self.uvAnim = nil
  self.uvOffset = nil
  self.uvRotation = nil
  self.glintUVScale = nil

proc init(self: MceEntityConstants) {.impl: "mce_init".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("EntityConstants")
  bindConstant(self.overlayColor, "OVERLAY_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.tileLightColor, "TILE_LIGHT_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.changeColor, "CHANGE_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.glintColor, "GLINT_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.uvAnim, "UV_ANIM", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.uvOffset, "UV_OFFSET", sptFloat2, MceShaderConstantFloat2)
  bindConstant(self.uvRotation, "UV_ROTATION", sptFloat2, MceShaderConstantFloat2)
  bindConstant(self.glintUVScale, "GLINT_UV_SCALE", sptFloat2, MceShaderConstantFloat2)

proc destruct(self: MceEntityConstants) {.impl: "mce_destructV11".} = discard

proc construct(self: MceFlipbookTextureConstants) {.impl: "mce_constructV9".} =
  construct(MceConstantBufferConstantsBase(self))
  self.vOffset = nil
  self.vBlendOffset = nil

proc init(self: MceFlipbookTextureConstants) {.impl: "mce_initV2".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("FlipbookTextureConstants")
  bindConstant(self.vOffset, "V_OFFSET", sptFloat1, MceShaderConstantFloat1)
  bindConstant(self.vBlendOffset, "V_BLEND_OFFSET", sptFloat1, MceShaderConstantFloat1)

proc destruct(self: MceFlipbookTextureConstants) {.impl: "mce_destructV12".} = discard

proc construct(self: McePerFrameConstants) {.impl: "mce_constructV10".} =
  construct(MceConstantBufferConstantsBase(self))
  self.time = nil
  self.viewPos = nil
  self.fogColor = nil
  self.fogControl = nil
  self.renderDistance = nil
  self.farChunksDistance = nil

proc init(self: McePerFrameConstants) {.impl: "mce_initV3".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("PerFrameConstants")
  bindConstant(self.viewPos, "VIEW_POS", sptFloat3, MceShaderConstantFloat3)
  bindConstant(self.time, "TIME", sptFloat1, MceShaderConstantFloat1)
  bindConstant(self.fogColor, "FOG_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.fogControl, "FOG_CONTROL", sptFloat2, MceShaderConstantFloat2)
  bindConstant(self.renderDistance, "RENDER_DISTANCE", sptFloat1, MceShaderConstantFloat1)
  bindConstant(self.farChunksDistance, "FAR_CHUNKS_DISTANCE", sptFloat1, MceShaderConstantFloat1)

proc destruct(self: McePerFrameConstants) {.impl: "mce_destructV13".} = discard

proc construct(self: MceRenderChunkConstants) {.impl: "mce_constructV11".} =
  construct(MceConstantBufferConstantsBase(self))
  self.chunkOriginAndScale = nil

proc init(self: MceRenderChunkConstants) {.impl: "mce_initV4".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("RenderChunkConstants")
  bindConstant(self.chunkOriginAndScale, "CHUNK_ORIGIN_AND_SCALE", sptFloat4, MceShaderConstantFloat4)

proc destruct(self: MceRenderChunkConstants) {.impl: "mce_destructV14".} = discard

proc construct(self: MceShaderConstants) {.impl: "mce_constructV12".} =
  construct(MceConstantBufferConstantsBase(self))
  self.currentColor = nil
  self.darken = nil
  self.textureDimensions = nil
  self.uvTransform = nil

proc init(self: MceShaderConstants) {.impl: "mce_initV5".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("ShaderConstants")
  bindConstant(self.currentColor, "CURRENT_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.darken, "DARKEN", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.textureDimensions, "TEXTURE_DIMENSIONS", sptFloat3, MceShaderConstantFloat3)
  bindConstant(self.uvTransform, "UV_TRANSFORM", sptMatrix4x4, MceShaderConstantBase)

  self.setTextureDimensions(MceRenderContextImmediate.get()[], Vec3(x: 32'f32, y: 32'f32, z: 1'f32))
  var identity = [1'f32, 0, 0, 0, 1, 0]
  self.setUVTransform(MceRenderContextImmediate.get()[], addr identity)

proc setTextureDimensions(self: MceShaderConstants, context: var MceRenderContext, dimensions: Vec3) {.impl: "mce_setTextureDimensions".} =
  let data = cast[ptr array[3, float32]](self.textureDimensions.data)
  if feq(dimensions.x, data[0]) and feq(dimensions.y, data[1]) and feq(dimensions.z, data[2]):
    return
  data[0] = dimensions.x
  data[1] = dimensions.y
  data[2] = dimensions.z
  self.textureDimensions.dirty = true
  sync(self.container[], context)

proc setUVTransform(self: MceShaderConstants, context: var MceRenderContext, transform: pointer) {.impl: "mce_setUVTransform".} =
  let src = cast[ptr array[6, float32]](transform)
  let data = cast[ptr array[16, float32]](MceShaderConstantMatrix4x4(self.uvTransform).data)
  let wanted = [src[0], src[1], 0'f32, src[2], src[3], src[4], 0'f32, src[5], 0'f32, 0'f32, 0'f32, 0'f32, 0'f32,
    0'f32, 0'f32, 1'f32]
  var differs = false
  for i in 0 ..< 16:
    if fne(data[i], wanted[i]):
      differs = true
      break
  if differs:
    data[] = wanted
    self.uvTransform.dirty = true
    sync(self.container[], context)

proc setShaderColors(self: MceShaderConstants, context: var MceRenderContext) {.impl: "mce_setShaderColors".} =
  if ShaderColor.currentShaderColor.isDirty():
    cast[ptr Color](self.currentColor.data)[] = ShaderColor.currentShaderColor.getColor()
    self.currentColor.dirty = true
    ShaderColor.currentShaderColor.makeClean()
  if ShaderColor.currentShaderDarkColor.isDirty():
    cast[ptr Color](self.darken.data)[] = ShaderColor.currentShaderDarkColor.getColor()
    self.darken.dirty = true
    ShaderColor.currentShaderDarkColor.makeClean()
  sync(self.container[], context)

proc destruct(self: MceShaderConstants) {.impl: "mce_destructV15".} = discard

proc construct(self: MceTextConstants) {.impl: "mce_constructV13".} =
  construct(MceConstantBufferConstantsBase(self))
  self.glyphSmoothRadius = nil
  self.glyphCutoff = nil
  self.outlineCutoff = nil
  self.outlineColor = nil
  self.shadowSmoothRadius = nil
  self.shadowColor = nil
  self.shadowOffset = nil

proc init(self: MceTextConstants) {.impl: "mce_initV6".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("TextConstants")
  bindConstant(self.glyphSmoothRadius, "GLYPH_SMOOTH_RADIUS", sptFloat1, MceShaderConstantFloat1)
  bindConstant(self.glyphCutoff, "GLYPH_CUTOFF", sptFloat1, MceShaderConstantFloat1)
  bindConstant(self.outlineCutoff, "OUTLINE_CUTOFF", sptFloat1, MceShaderConstantFloat1)
  bindConstant(self.outlineColor, "OUTLINE_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.shadowSmoothRadius, "SHADOW_SMOOTH_RADIUS", sptFloat1, MceShaderConstantFloat1)
  bindConstant(self.shadowColor, "SHADOW_COLOR", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.shadowOffset, "SHADOW_OFFSET", sptFloat2, MceShaderConstantFloat2)

proc destruct(self: MceTextConstants) {.impl: "mce_destructV16".} = discard

proc construct(self: MceWeatherConstants) {.impl: "mce_constructV14".} =
  construct(MceConstantBufferConstantsBase(self))
  self.positionOffset = nil
  self.velocity = nil
  self.alpha = nil
  self.viewPosition = nil
  self.sizeScale = nil
  self.forward = nil
  self.uvInfo = nil
  self.particleBox = nil

proc init(self: MceWeatherConstants) {.impl: "mce_initV7".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("WeatherConstants")
  bindConstant(self.positionOffset, "POSITION_OFFSET", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.velocity, "VELOCITY", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.alpha, "ALPHA", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.viewPosition, "VIEW_POSITION", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.sizeScale, "SIZE_SCALE", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.forward, "FORWARD", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.uvInfo, "UV_INFO", sptFloat4, MceShaderConstantFloat4)
  bindConstant(self.particleBox, "PARTICLE_BOX", sptFloat4, MceShaderConstantFloat4)

proc destruct(self: MceWeatherConstants) {.impl: "mce_destructV17".} = discard

proc construct(self: MceWorldConstants) {.impl: "mce_constructV15".} =
  construct(MceConstantBufferConstantsBase(self))
  self.worldViewProj = nil
  self.world = nil
  self.worldView = nil
  self.proj = nil

proc init(self: MceWorldConstants) {.impl: "mce_initV8".} =
  self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("WorldConstants")
  bindConstant(self.worldViewProj, "WORLDVIEWPROJ", sptMatrix4x4, MceShaderConstantBase)
  bindConstant(self.world, "WORLD", sptMatrix4x4, MceShaderConstantBase)
  bindConstant(self.worldView, "WORLDVIEW", sptMatrix4x4, MceShaderConstantBase)
  bindConstant(self.proj, "PROJ", sptMatrix4x4, MceShaderConstantBase)

proc refreshWorldConstants(self: MceWorldConstants, context: var MceRenderContext) {.impl: "mce_refreshWorldConstants".} =
  if not MatrixStack.Projection.isDirty() and not MatrixStack.View.isDirty() and not MatrixStack.World.isDirty():
    return
  let world = MatrixStack.World.top()[]
  let view = MatrixStack.View.top()[]
  let worldView = glmMul(view, world)
  writeMatrix(self.worldViewProj, 0, glmMul(MatrixStack.Projection.top()[], worldView))
  if MatrixStack.World.isDirty() or MatrixStack.View.isDirty():
    writeMatrix(self.worldView, 0, worldView)
  if MatrixStack.World.isDirty():
    writeMatrix(self.world, 0, MatrixStack.World.top()[])
  if MatrixStack.Projection.isDirty():
    writeMatrix(self.proj, 0, MatrixStack.Projection.top()[])
  MatrixStack.Projection.makeClean()
  MatrixStack.View.makeClean()
  MatrixStack.World.makeClean()
  MceConstantBufferConstantsBase(self).sync(context)

proc destruct(self: MceWorldConstants) {.impl: "mce_destructV18".} = discard

proc construct(self: MceWorldConstantsHolographic) {.impl: "mce_constructV16".} =
  construct(MceConstantBufferConstantsBase(self))
  self.worldViewProj = nil
  self.world = nil
  self.worldView = nil
  self.proj = nil
  self.unk18 = false
  self.viewProjOverride = false
  self.unk1c = matIdentity()
  self.unk5c = matIdentity()
  self.unk9c = matIdentity()
  self.unkdc = matIdentity()
  self.leftShiftMat = matIdentity()
  self.rightShiftMat = matIdentity()
  self.matrixPatch = matIdentity()
  self.renderTextureStereo = false
  self.matrixPatchDirty = false

proc init(self: MceWorldConstantsHolographic) {.impl: "mce_initV9".} = discard

proc init(self: MceWorldConstantsHolographic, stereo: bool) {.impl: "mce_initV10".} =
  self.unk18 = stereo
  if stereo:
    self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("WorldConstantsStereographic")
    bindConstant(self.worldViewProj, "WORLDVIEWPROJ_STEREO", sptMatrix4x4, MceShaderConstantBase)
    bindConstant(self.world, "WORLD_STEREO", sptMatrix4x4, MceShaderConstantBase)
    bindConstant(self.worldView, "WORLDVIEW_STEREO", sptMatrix4x4, MceShaderConstantBase)
    bindConstant(self.proj, "PROJ_STEREO", sptMatrix4x4, MceShaderConstantBase)
  else:
    self.container = MceGlobalConstantBufferManager.instance[].findConstantBufferContainer("WorldConstants")
    bindConstant(self.worldViewProj, "WORLDVIEWPROJ", sptMatrix4x4, MceShaderConstantBase)
    bindConstant(self.world, "WORLD", sptMatrix4x4, MceShaderConstantBase)
    bindConstant(self.worldView, "WORLDVIEW", sptMatrix4x4, MceShaderConstantBase)
    bindConstant(self.proj, "PROJ", sptMatrix4x4, MceShaderConstantBase)

proc refreshWorldConstants(self: MceWorldConstantsHolographic, holographic: bool, leftPass: bool) {.impl: "mce_refreshWorldConstantsV2".} =
  if not MatrixStack.Projection.isDirty() and not MatrixStack.View.isDirty() and not MatrixStack.World.isDirty() and
      not self.matrixPatchDirty:
    return
  let world = MatrixStack.World.top()
  if holographic:
    if not self.viewProjOverride:
      if not self.unk18:
        self.setConstantsForTextureDrawing_DualPass(world[], leftPass)
      else:
        self.setConstantsForTextureDrawing(world[])
    elif not self.unk18:
      self.setConstantsForHolographicDrawing_DualPass(world[], leftPass)
    else:
      self.setConstantsForHolographicDrawing(world[])
  else:
    self.setConstantsForNormalDrawing(world[])
  MatrixStack.Projection.makeClean()
  MatrixStack.View.makeClean()
  MatrixStack.World.makeClean()
  self.matrixPatchDirty = false
  sync(self.container[], MceRenderContextImmediate.get()[])

proc setConstantsForTextureDrawing(self: MceWorldConstantsHolographic, world: Matrix) {.impl: "mce_setConstantsForTextureDrawing".} =
  let projection = MatrixStack.Projection.top()
  let view = MatrixStack.View.top()
  let stereo = self.renderTextureStereo
  let leftView = glmMul(self.leftShiftMat, view[])
  let rightView = glmMul(self.rightShiftMat, view[])
  let left = glmMul(glmMul(projection[], leftView), world)
  let right = if not stereo: left else: glmMul(glmMul(projection[], rightView), world)
  writeMatrix(self.worldViewProj, 0, left)
  writeMatrix(self.worldViewProj, 1, right)
  writeMatrix(self.world, 0, world)
  writeMatrix(self.worldView, 0, glmMul(leftView, world))
  writeMatrix(self.worldView, 1, glmMul(rightView, world))
  writeMatrix(self.proj, 0, projection[])
  writeMatrix(self.proj, 1, projection[])

proc setConstantsForTextureDrawing_DualPass(self: MceWorldConstantsHolographic, world: Matrix, leftPass: bool) {.impl: "mce_setConstantsForTextureDrawingDualPass".} =
  let projection = MatrixStack.Projection.top()
  let view = MatrixStack.View.top()
  let eyeView = if leftPass: glmMul(self.leftShiftMat, view[]) else: glmMul(self.rightShiftMat, view[])
  writeMatrix(self.worldViewProj, 0, glmMul(glmMul(projection[], eyeView), world))
  writeMatrix(self.world, 0, world)
  writeMatrix(self.worldView, 0, glmMul(eyeView, world))
  writeMatrix(self.proj, 0, projection[])

proc setConstantsForHolographicDrawing(self: MceWorldConstantsHolographic, world: Matrix) {.impl: "mce_setConstantsForHolographicDrawing".} =
  let leftViewProj = glmMul(self.unk9c, self.unk1c)
  let rightViewProj = glmMul(self.unkdc, self.unk5c)
  let patched = glmMul(self.matrixPatch, world)
  writeMatrix(self.worldViewProj, 0, glmMul(leftViewProj, patched))
  writeMatrix(self.worldViewProj, 1, glmMul(rightViewProj, patched))
  writeMatrix(self.world, 0, world)
  writeMatrix(self.worldView, 0, glmMul(self.unk1c, patched))
  writeMatrix(self.worldView, 1, glmMul(self.unk5c, patched))
  writeMatrix(self.proj, 0, self.unk9c)
  writeMatrix(self.proj, 1, self.unkdc)

proc setConstantsForHolographicDrawing_DualPass(self: MceWorldConstantsHolographic, world: Matrix, leftPass: bool) {.impl: "mce_setConstantsForHolographicDrawingDualPass".} =
  let patched = glmMul(self.matrixPatch, world)
  let view = if leftPass: self.unk1c else: self.unk5c
  let projection = if leftPass: self.unk9c else: self.unkdc
  let worldView = glmMul(view, patched)
  writeMatrix(self.worldView, 0, worldView)
  writeMatrix(self.proj, 0, projection)
  writeMatrix(self.worldViewProj, 0, glmMul(projection, worldView))
  writeMatrix(self.world, 0, world)

proc setConstantsForNormalDrawing(self: MceWorldConstantsHolographic, world: Matrix) {.impl: "mce_setConstantsForNormalDrawing".} =
  let projection = MatrixStack.Projection.top()
  let view = MatrixStack.View.top()
  let worldView = glmMul(view[], world)
  let worldViewProj = glmMul(projection[], worldView)
  let stereo = self.unk18
  writeMatrix(self.worldViewProj, 0, worldViewProj)
  if stereo:
    writeMatrix(self.worldViewProj, 1, worldViewProj)
  writeMatrix(self.worldView, 0, worldView)
  if stereo:
    writeMatrix(self.worldView, 1, worldView)
  writeMatrix(self.proj, 0, projection[])
  if stereo:
    writeMatrix(self.proj, 1, projection[])
  writeMatrix(self.world, 0, world)

proc adjustViewMatsForStereo(self: MceWorldConstantsHolographic, a0: var Matrix, a1: var Matrix, a2: Matrix) {.impl: "mce_adjustViewMatsForStereo".} =
  a0 = matMul(self.leftShiftMat, a2)
  a1 = matMul(self.rightShiftMat, a2)

proc setViewProjOverrides(self: MceWorldConstantsHolographic, a0: var Matrix, a1: var Matrix, a2: var Matrix, a3: var Matrix) {.impl: "mce_setViewProjOverrides".} =
  self.unk1c = a0
  self.unk5c = a2
  self.unk9c = a1
  self.unkdc = a3
  self.viewProjOverride = true

proc setMatrixPatch(self: MceWorldConstantsHolographic, patch: Matrix) {.impl: "mce_setMatrixPatch".} =
  self.matrixPatch = patch
  self.matrixPatchDirty = true

proc getMatrixPatch(self: MceWorldConstantsHolographic, patch: var Matrix) {.impl: "mce_getMatrixPatch".} =
  patch = self.matrixPatch

proc resetViewProjOverride(self: MceWorldConstantsHolographic) {.impl: "mce_resetViewProjOverride".} =
  self.viewProjOverride = false

proc setRenderTextureStereo(self: MceWorldConstantsHolographic, value: bool) {.impl: "mce_setRenderTextureStereo".} =
  self.renderTextureStereo = value

proc setLeftAndRightShiftMats(self: MceWorldConstantsHolographic, left: var Matrix, right: var Matrix) {.impl: "mce_setLeftAndRightShiftMats".} =
  self.leftShiftMat = left
  self.rightShiftMat = right

proc getLeftShiftMat(self: MceWorldConstantsHolographic): Matrix {.impl: "mce_getLeftShiftMat".} =
  self.leftShiftMat

proc destruct(self: MceWorldConstantsHolographic) {.impl: "mce_destructV19".} = discard

proc construct(self: var MceEnableScissorTest, enabled: bool, a1: bool) {.impl: "mce_constructV17".} =
  self.enabled = enabled
  self.unk1 = a1
  MceEnableScissorTest.mScissorTestEnabled = enabled

proc construct(self: var MceEnableScissorTest, x: float32, y: float32, width: float32, height: float32, a4: bool) {.impl: "mce_constructV18".} =
  self.enabled = true
  self.unk1 = a4
  MceEnableScissorTest.mScissorTestEnabled = true
  MceEnableScissorTest.mActiveScissorBox = [x, y, width, height]

proc destruct(self: var MceEnableScissorTest) {.impl: "mce_destructV20".} =
  if self.enabled and self.unk1:
    MceEnableScissorTest.mScissorTestEnabled = false

proc construct(self: var MceGlobalConstantBufferManager) {.impl: "mce_constructV19".} =
  self.containers = @[]
  self.stereoEnabled = false
  self.holographic = false
  self.leftPass = true

proc destruct(self: var MceGlobalConstantBufferManager) {.impl: "mce_destructV21".} =
  for container in self.containers.mitems:
    destruct(container)
  self.containers = @[]

proc refreshWorldConstants(self: var MceGlobalConstantBufferManager, context: var MceRenderContext) {.impl: "mce_refreshWorldConstantsV3".} =
  let buffers = MceGlobalConstantBuffers.instance
  if not self.holographic and not self.stereoEnabled:
    buffers.worldConstants.refreshWorldConstants(context)
  else:
    buffers.worldConstantsHolographic.refreshWorldConstants(self.holographic, self.leftPass)
  buffers.shaderConstants.setShaderColors(context)

proc isHolographic(self: MceGlobalConstantBufferManager): bool {.impl: "mce_isHolographic".} =
  self.holographic

proc isStereoEnabled(self: MceGlobalConstantBufferManager): bool {.impl: "mce_isStereoEnabled".} =
  self.stereoEnabled

proc allocateAndSetupConstantBuffersFromMetadata(self: var MceGlobalConstantBufferManager, context: var MceRenderContext) {.impl: "mce_allocateAndSetupConstantBuffersFromMetadata".} =
  for container in self.containers.mitems:
    allocateRenderContextBuffer(container, context)

proc findConstantBufferContainer(self: var MceGlobalConstantBufferManager, name: string): ptr MceConstantBufferContainer {.impl: "mce_findConstantBufferContainer".} =
  for container in self.containers.mitems:
    if container.getConstantBufferName() == name:
      return addr container
  nil

proc setHolographic(self: var MceGlobalConstantBufferManager, value: bool) {.impl: "mce_setHolographic".} =
  self.holographic = value

proc setLeftPass(self: var MceGlobalConstantBufferManager, value: bool) {.impl: "mce_setLeftPass".} =
  self.leftPass = value

proc setStereoEnabled(self: var MceGlobalConstantBufferManager, value: bool) {.impl: "mce_setStereoEnabled".} =
  self.stereoEnabled = value

proc init(self: var MceGlobalConstantBuffers, stereo: bool) {.impl: "mce_initV11".} =
  MceWorldConstants_init(self.worldConstants)
  MceWorldConstantsHolographic_init(self.worldConstantsHolographic, stereo)
  MceRenderChunkConstants_init(self.renderChunkConstants)
  McePerFrameConstants_init(self.perFrameConstants)
  MceEntityConstants_init(self.entityConstants)
  MceShaderConstants_init(self.shaderConstants)
  MceWeatherConstants_init(self.weatherConstants)
  MceFlipbookTextureConstants_init(self.flipbookTextureConstants)
  MceTextConstants_init(self.textConstants)

proc construct(self: var MceConstantBufferContainerBase) {.impl: "mce_constructV20".} =
  self.unspecializedConstants = @[]
  self.constants = @[]
  self.buffer = @[]
  self.name = ""
  self.unk28 = false

proc construct(self: var MceConstantBufferContainerBase, other: var MceConstantBufferContainerBase) {.impl: "mce_constructV21".} =
  self.unspecializedConstants = @[]
  self.name = ""
  self.constants = move(other.constants)
  self.buffer = move(other.buffer)

proc destruct(self: var MceConstantBufferContainerBase) {.impl: "mce_destructV22".} =
  self.name = ""
  self.buffer = @[]
  self.constants = @[]
  self.unspecializedConstants = @[]

proc bindConstantBuffer(self: MceConstantBufferContainerBase, context: var MceRenderContext, a1: uint32, a2: uint32) {.impl: "mce_bindConstantBuffer".} = discard

proc isDirty(self: MceConstantBufferContainerBase): bool {.impl: "mce_isDirty".} =
  for constant in self.constants:
    if constant != nil and constant.isDirty():
      return true
  false

proc sync(self: var MceConstantBufferContainerBase, context: var MceRenderContext) {.impl: "mce_syncV2".} =
  for constant in self.constants:
    if constant != nil:
      constant.dirty = false

proc registerReflectedShaderParameter(self: var MceConstantBufferContainerBase, uniform: MceUniformMetaData) {.impl: "mce_registerReflectedShaderParameter".} =
  let constant = newMceShaderConstantBase()
  constant.name = uniform.name
  constant.primitiveType = uniform.primitiveType
  constant.count = uniform.count
  constant.offset = uniform.offset
  var found: MceShaderConstantBase
  for existing in self.unspecializedConstants:
    if existing.getName() == uniform.name:
      found = existing
      break
  if found == nil:
    self.unspecializedConstants.add constant
  else:
    discard constant.equals(found)

proc getConstantBufferName(self: MceConstantBufferContainerBase): string {.impl: "mce_getConstantBufferName".} =
  self.name

proc getConstantBufferSize(self: MceConstantBufferContainerBase): uint32 {.impl: "mce_getConstantBufferSize".} =
  uint32(self.buffer.len)

proc registerShaderParameter(self: var MceConstantBufferContainerBase, constant: MceShaderConstantBase) {.impl: "mce_registerShaderParameter".} =
  let data = cast[pointer](cast[uint](if self.buffer.len != 0: addr self.buffer[0] else: nil) + uint(constant.offset))
  discard constant.getConstantSize()
  var typed: MceShaderConstantBase
  case constant.primitiveType
  of sptFloat1:
    let c = MceShaderConstantFloat1()
    c.data = data
    typed = c
  of sptFloat2:
    let c = MceShaderConstantFloat2()
    c.data = data
    typed = c
  of sptFloat3:
    let c = MceShaderConstantFloat3()
    c.data = data
    typed = c
  of sptFloat4:
    let c = MceShaderConstantFloat4()
    c.data = data
    typed = c
  of sptInt1:
    let c = MceShaderConstantInt1()
    c.data = data
    typed = c
  of sptInt2:
    let c = MceShaderConstantInt2()
    c.data = data
    typed = c
  of sptInt3:
    let c = MceShaderConstantInt3()
    c.data = data
    typed = c
  of sptInt4:
    let c = MceShaderConstantInt4()
    c.data = data
    typed = c
  of sptMatrix2x2:
    let c = MceShaderConstantMatrix2x2()
    c.data = data
    typed = c
  of sptMatrix3x3:
    let c = MceShaderConstantMatrix3x3()
    c.data = data
    typed = c
  of sptMatrix4x4:
    let c = MceShaderConstantMatrix4x4()
    c.data = data
    typed = c
  else:
    return
  typed.primitiveType = constant.primitiveType
  typed.name = constant.name
  typed.count = constant.count
  typed.offset = constant.offset
  self.constants.add typed

proc finalizeConstantBufferLayout(self: var MceConstantBufferContainerBase) {.impl: "mce_finalizeConstantBufferLayout".} =
  let pending = self.unspecializedConstants
  for constant in pending:
    self.registerShaderParameter(constant)

proc allocateRenderContextBuffer(self: var MceConstantBufferContainerBase, context: var MceRenderContext) {.impl: "mce_allocateRenderContextBuffer".} = discard

proc reserveMemoryForShaderConstants(self: var MceConstantBufferContainerBase, count: uint32, size: uint32) {.impl: "mce_reserveMemoryForShaderConstants".} =
  self.constants.setLen(0)
  self.buffer.setLen(int(size))

proc destruct(self: MceShaderConstantFloat1) {.impl: "mce_destructV23".} = discard

proc syncUniform(self: MceShaderConstantFloat1, location: int32) {.impl: "mce_syncUniform".} =
  glUniform1fv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantFloat2) {.impl: "mce_destructV24".} = discard

proc syncUniform(self: MceShaderConstantFloat2, location: int32) {.impl: "mce_syncUniformV2".} =
  glUniform2fv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantFloat3) {.impl: "mce_destructV25".} = discard

proc syncUniform(self: MceShaderConstantFloat3, location: int32) {.impl: "mce_syncUniformV3".} =
  glUniform3fv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantFloat4) {.impl: "mce_destructV26".} = discard

proc syncUniform(self: MceShaderConstantFloat4, location: int32) {.impl: "mce_syncUniformV4".} =
  glUniform4fv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantInt1) {.impl: "mce_destructV27".} = discard

proc syncUniform(self: MceShaderConstantInt1, location: int32) {.impl: "mce_syncUniformV5".} =
  glUniform1iv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantInt2) {.impl: "mce_destructV28".} = discard

proc syncUniform(self: MceShaderConstantInt2, location: int32) {.impl: "mce_syncUniformV6".} =
  glUniform2iv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantInt3) {.impl: "mce_destructV29".} = discard

proc syncUniform(self: MceShaderConstantInt3, location: int32) {.impl: "mce_syncUniformV7".} =
  glUniform3iv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantInt4) {.impl: "mce_destructV30".} = discard

proc syncUniform(self: MceShaderConstantInt4, location: int32) {.impl: "mce_syncUniformV8".} =
  glUniform4iv(location, 1, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantMatrix2x2) {.impl: "mce_destructV31".} = discard

proc syncUniform(self: MceShaderConstantMatrix2x2, location: int32) {.impl: "mce_syncUniformV9".} =
  glUniformMatrix2fv(location, 1, false, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantMatrix3x3) {.impl: "mce_destructV32".} = discard

proc syncUniform(self: MceShaderConstantMatrix3x3, location: int32) {.impl: "mce_syncUniformV10".} =
  glUniformMatrix3fv(location, 1, false, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc destruct(self: MceShaderConstantMatrix4x4) {.impl: "mce_destructV33".} = discard

proc syncUniform(self: MceShaderConstantMatrix4x4, location: int32) {.impl: "mce_syncUniformV11".} =
  glUniformMatrix4fv(location, 1, false, self.data)
  MceShaderConstantOGL_syncUniform(MceShaderConstantOGL(self), location)

proc construct(self: var MceDeviceInformationBase) {.impl: "mce_constructV22".} =
  self.chipsetInfo = nil
  construct(self.adapterDescription)
  self.chipsetVendorName = ""
  self.graphicsVersion = ""
  self.graphicsExtensions = ""
  self.tearingSupport = false
  self.nativeScreenWidth = 0
  self.nativeScreenHeight = 0

proc findChipsetInfo(self: var MceDeviceInformationBase) {.impl: "mce_findChipsetInfo".} = discard

proc getChipsetInfo(self: MceDeviceInformationBase): pointer {.impl: "mce_getChipsetInfo".} =
  if self.chipsetInfo != nil:
    return self.chipsetInfo
  addr Mce.defaultChipset

proc getChipsetName(self: MceDeviceInformationBase): string {.impl: "mce_getChipsetName".} =
  self.adapterDescription.unk0

proc getChipsetVendorName(self: MceDeviceInformationBase): string {.impl: "mce_getChipsetVendorName".} =
  self.chipsetVendorName

proc getGraphicsVersion(self: MceDeviceInformationBase): string {.impl: "mce_getGraphicsVersion".} =
  self.graphicsVersion

proc getGraphicsExtensions(self: MceDeviceInformationBase): string {.impl: "mce_getGraphicsExtensions".} =
  self.graphicsExtensions

proc getNativeScreenWidth(self: MceDeviceInformationBase): int32 {.impl: "mce_getNativeScreenWidth".} =
  self.nativeScreenWidth

proc getNativeScreenHeight(self: MceDeviceInformationBase): int32 {.impl: "mce_getNativeScreenHeight".} =
  self.nativeScreenHeight

proc getTearingSupport(self: MceDeviceInformationBase): bool {.impl: "mce_getTearingSupport".} =
  self.tearingSupport

proc getAdapterDescription(self: MceDeviceInformationBase): MceAdapterDescription {.impl: "mce_getAdapterDescription".} =
  self.adapterDescription

proc construct(self: var MceFrameBufferObjectBase) {.impl: "mce_constructV23".} =
  construct(self.description)
  self.attachments = @[]
  self.colorAttachment = nil
  self.depthStencilAttachment = nil
  self.colorAttachmentCount = 0
  self.finalized = false
  self.created = false

proc construct(self: var MceFrameBufferObjectBase, other: var MceFrameBufferObjectBase) {.impl: "mce_constructV24".} =
  self.description = other.description
  self.attachments = move(other.attachments)
  self.finalized = other.finalized

proc destruct(self: var MceFrameBufferObjectBase) {.impl: "mce_destructV34".} =
  for attachment in self.attachments:
    if attachment != nil:
      destruct(attachment)
  self.attachments = @[]

proc bindFrameBuffer(self: var MceFrameBufferObjectBase) {.impl: "mce_bindFrameBuffer".} = discard

proc resolveFrameBuffer(self: MceFrameBufferObjectBase) {.impl: "mce_resolveFrameBuffer".} = discard

proc resolveFrameBuffer(self: MceFrameBufferObjectBase, target: MceFrameBufferObject) {.impl: "mce_resolveFrameBufferV2".} = discard

proc createFrameBuffer(self: var MceFrameBufferObjectBase, context: var MceRenderContext, description: MceFrameBufferDescription) {.impl: "mce_createFrameBuffer".} =
  self.description = description
  self.created = true

proc destroyFrameBuffer(self: var MceFrameBufferObjectBase) {.impl: "mce_destroyFrameBuffer".} =
  self.description = initMceFrameBufferDescription()
  for attachment in self.attachments:
    if attachment != nil:
      destruct(attachment)
  self.attachments.setLen(0)
  self.depthStencilAttachment = nil
  self.colorAttachment = nil
  self.colorAttachmentCount = 0
  self.finalized = false
  self.created = false

proc createFrameBufferAttachment(self: var MceFrameBufferObjectBase, context: var MceRenderContext, description: MceFrameBufferAttachmentDescription): MceFrameBufferAttachment {.impl: "mce_createFrameBufferAttachment".} =
  result = newMceFrameBufferAttachment()
  self.setupFrameBufferAttachment(result, description)
  createFrameBufferAttachment(result, context)
  self.attachments.add result

proc setupFrameBufferAttachment(self: var MceFrameBufferObjectBase, attachment: MceFrameBufferAttachment, description: MceFrameBufferAttachmentDescription) {.impl: "mce_setupFrameBufferAttachment".} =
  attachment.frameBuffer = cast[ptr MceFrameBufferObject](addr self)
  attachment.description = description
  case attachment.description.attachmentType
  of fbatDepth, fbatStencil, fbatDepthStencil:
    self.depthStencilAttachment = attachment
  of fbatColor:
    self.colorAttachment = attachment
    inc self.colorAttachmentCount
  else:
    discard
  self.setupAttachmentParametersFromParent(attachment, description)

proc createFrameBufferAttachment(self: var MceFrameBufferObjectBase, context: var MceRenderContext, description: MceFrameBufferAttachmentDescription, texture: var MceTexture, arrayIndex: uint8): MceFrameBufferAttachment {.impl: "mce_createFrameBufferAttachmentV2".} =
  result = newMceFrameBufferAttachment()
  self.setupFrameBufferAttachment(result, description)
  createFrameBufferAttachment(result, context, texture, arrayIndex)
  self.attachments.add result

proc finalizeFrameBuffer(self: var MceFrameBufferObjectBase) {.impl: "mce_finalizeFrameBuffer".} =
  self.finalized = true

proc clearColorAttachment(self: MceFrameBufferObjectBase, color: Color) {.impl: "mce_clearColorAttachment".} = discard

proc clearStencilAttachment(self: MceFrameBufferObjectBase) {.impl: "mce_clearStencilAttachment".} = discard

proc clearDepthStencilAttachment(self: MceFrameBufferObjectBase, depth: float32, stencil: float32) {.impl: "mce_clearDepthStencilAttachment".} = discard

proc discardFrameBuffer(self: var MceFrameBufferObjectBase, count: uint32, attachments: ptr MceFrameBufferAttachmentIdentifier) {.impl: "mce_discardFrameBuffer".} = discard

proc setResolveSource(self: var MceFrameBufferObjectBase, context: var MceRenderContext, source: MceFrameBufferObject) {.impl: "mce_setResolveSource".} = discard

proc getFrameBufferDescription(self: MceFrameBufferObjectBase): MceFrameBufferDescription {.impl: "mce_getFrameBufferDescription".} =
  self.description

proc setupAttachmentParametersFromParent(self: var MceFrameBufferObjectBase, attachment: MceFrameBufferAttachment, description: MceFrameBufferAttachmentDescription) {.impl: "mce_setupAttachmentParametersFromParent".} =
  attachment.description.sampleDescription = self.description.sampleDescription
  attachment.description.width = self.description.width
  attachment.description.height = self.description.height

proc construct(self: var MceRenderDeviceBase) {.impl: "mce_constructV25".} =
  construct(MceDeviceInformation(self))
  self.attributeLists = @[]
  self.renderContext = nil
  self.deviceLost = false
  self.createRenderContext()

proc createRenderContext(self: var MceRenderDeviceBase) {.impl: "mce_createRenderContext".} =
  let context = (ref MceRenderContext)()
  construct(context[])
  if self.renderContext != nil:
    destruct(self.renderContext[])
  self.renderContext = context
  context.device = cast[ptr MceRenderDevice](addr self)

proc destruct(self: var MceRenderDeviceBase) {.impl: "mce_destructV35".} =
  if self.renderContext != nil:
    destruct(self.renderContext[])
  self.renderContext = nil
  self.attributeLists = @[]
  destruct(MceDeviceInformationBase(self))

proc destruct(self: var MceDeviceInformationBase) {.impl: "mce_destructV36".} = discard

proc getRenderContext(self: var MceRenderDeviceBase): ptr MceRenderContext {.impl: "mce_getRenderContext".} =
  if self.renderContext == nil:
    return nil
  addr self.renderContext[]

proc getRenderContextAsConst(self: MceRenderDeviceBase): ptr MceRenderContext {.impl: "mce_getRenderContextAsConst".} =
  if self.renderContext == nil:
    return nil
  addr self.renderContext[]

proc initializeFrameBuffer(self: var MceRenderDeviceBase, swapChain: MceSwapChain, context: var MceRenderContext) {.impl: "mce_initializeFrameBuffer".} = discard

proc createDevice(self: var MceRenderDeviceBase, context: var MceRenderContext) {.impl: "mce_createDevice".} = discard

proc registerOrGetAttributeListIndex(self: var MceRenderDeviceBase, attributes: seq[MceAttribute]): int32 {.impl: "mce_registerOrGetAttributeListIndex".} =
  for index in 0 ..< self.attributeLists.len:
    let list = self.attributeLists[index]
    if list.len == attributes.len:
      var same = true
      for i in 0 ..< list.len:
        if not (list[i] == attributes[i]):
          same = false
          break
      if same:
        return int32(index)
  self.attributeLists.add attributes
  int32(self.attributeLists.len - 1)

proc getAttributeList(self: MceRenderDeviceBase, index: uint32): ptr seq[MceAttribute] {.impl: "mce_getAttributeList".} =
  if int(index) >= self.attributeLists.len:
    return nil
  unsafeAddr self.attributeLists[index]

proc lostDevice(self: var MceRenderDeviceBase) {.impl: "mce_lostDevice".} =
  construct(MceDeviceInformation(self))
  self.attributeLists.setLen(0)
  self.deviceLost = true

proc getMultisampleQualityLevels(self: MceRenderDeviceBase, format: MceTextureFormat, levels: var seq[MceSampleDescription]) {.impl: "mce_getMultisampleQualityLevels".} = discard

proc getClosestSupportedSampleDescription(self: MceRenderDeviceBase, format: MceTextureFormat, description: MceSampleDescription): MceSampleDescription {.impl: "mce_getClosestSupportedSampleDescription".} =
  var levels: seq[MceSampleDescription]
  getMultisampleQualityLevels(cast[ptr MceRenderDevice](unsafeAddr self)[], format, levels)
  if levels.len == 0:
    return MceSampleDescription(count: 1, quality: 0)
  var best = 0
  for i in 1 ..< levels.len:
    if abs(levels[i].count - description.count) < abs(levels[best].count - description.count):
      best = i
  levels[best]

proc checkFeatureSupport(self: MceRenderDeviceBase, feature: MceRenderFeature): bool {.impl: "mce_checkFeatureSupport".} =
  false

proc getDeviceInformation(self: var MceRenderDeviceBase): ptr MceDeviceInformation {.impl: "mce_getDeviceInformation".} =
  cast[ptr MceDeviceInformation](addr self)

proc getMaxVertexCount(self: var MceRenderDeviceBase): uint32 {.impl: "mce_getMaxVertexCount".} =
  0

proc deviceWasLostOnPresent(self: MceRenderDeviceBase): bool {.impl: "mce_deviceWasLostOnPresent".} =
  self.deviceLost

proc construct(self: MceShaderConstantBase) {.impl: "mce_constructV26".} =
  self.name = ""
  self.offset = 0
  self.count = 0
  self.primitiveType = sptUnknown
  self.dirty = false

proc destruct(self: MceShaderConstantBase) {.impl: "mce_destructV37".} = discard

proc equals(self: MceShaderConstantBase, other: MceShaderConstantBase): bool {.impl: "mce_equals".} =
  self.name == other.name and self.count == other.count and self.primitiveType == other.primitiveType and
    self.dirty == other.dirty and self.offset == other.offset

proc isDirty(self: MceShaderConstantBase): bool {.impl: "mce_isDirtyV2".} =
  self.dirty

proc getType(self: MceShaderConstantBase): MceShaderPrimitiveTypes {.impl: "mce_getType".} =
  self.primitiveType

proc getName(self: MceShaderConstantBase): string {.impl: "mce_getName".} =
  self.name

proc getPrimitiveSize(self: MceShaderConstantBase): uint32 {.impl: "mce_getPrimitiveSize".} =
  MceShaderPrimitiveTypeHelper.sizeInBytesFromShaderPrimitiveType(self.primitiveType)

proc getConstantSize(self: MceShaderConstantBase): uint32 {.impl: "mce_getConstantSize".} =
  let size = MceShaderPrimitiveTypeHelper.sizeInBytesFromShaderPrimitiveType(self.primitiveType)
  size * (if self.count != 0: self.count else: 1'u32)

proc getElementsExtent(self: MceShaderConstantBase): uint32 {.impl: "mce_getElementsExtent".} =
  if self.count != 0: self.count else: 1

proc sizeInBytesFromShaderPrimitiveType(T: typedesc[MceShaderPrimitiveTypeHelper], primitiveType: MceShaderPrimitiveTypes): uint32 {.impl: "mce_sizeInBytesFromShaderPrimitiveType".} =
  const sizes = [0'u32, 4, 8, 12, 16, 4, 8, 12, 16, 16, 36, 64]
  let i = ord(primitiveType)
  if i < 1 or i > 11:
    return 0
  sizes[i]

proc construct(self: var MceFrameBufferAttachmentDescription) {.impl: "mce_constructV27".} =
  self.width = 0
  self.height = 0
  self.format = MceTextureFormat(0)
  self.arraySize = 1
  self.isCubemap = false
  self.mipCount = 1
  self.sampleDescription = MceSampleDescription(count: 1, quality: 0)
  self.bindFlags = MceBindFlagsBit(8)
  self.unk24 = false
  self.unk28 = 1.0
  self.clearStencil = 0.0
  self.unk30 = 1.0
  self.unk34 = 1.0
  self.attachmentType = fbatNone
  self.useTexture = true
  self.unk3d = false

proc construct(self: var MceFrameBufferAttachmentDescription, width: uint32, height: uint32) {.impl: "mce_constructV28".} =
  construct(self)
  self.width = width
  self.height = height

proc setTextureFormatAndAttachmentType(self: var MceFrameBufferAttachmentDescription, format: MceTextureFormat) {.impl: "mce_setTextureFormatAndAttachmentType".} =
  self.format = format
  self.attachmentType = MceTextureHelper.frameBufferAttachmentTypeFromTextureFormat(format)

proc construct(self: var MceFrameBufferDescription) {.impl: "mce_constructV29".} =
  self.sampleDescription = MceSampleDescription(count: 1, quality: 0)
  self.width = 0
  self.height = 0

proc frameBufferAttachmentTypeFromTextureFormat(T: typedesc[MceTextureHelper], format: MceTextureFormat): MceFrameBufferAttachmentType {.impl: "mce_frameBufferAttachmentTypeFromTextureFormat".} =
  case int32(format)
  of 0xa, 0xb, 0x1c, 0x1d, 0x23, 0x3d, 0x3e, 0x4d, 0x55, 0x56, 0x57, 0x5b, 0x62, 0x73: fbatColor
  of 0x2d: fbatDepthStencil
  of 0x37: fbatDepth
  else: fbatNone

proc textureFormatFromIndividualBits(T: typedesc[MceTextureHelper], red: int32, green: int32, blue: int32, alpha: int32): MceTextureFormat {.impl: "mce_textureFormatFromIndividualBits".} =
  if red == 5 and green == 6 and blue == 5 and alpha == 0:
    return MceTextureFormat(0x55)
  if red == 5 and green == 5 and blue == 5 and alpha == 1:
    return MceTextureFormat(0x56)
  MceTextureFormat(0x1c)

proc channelsInTextureFormat(T: typedesc[MceTextureHelper], format: MceTextureFormat): uint32 {.impl: "mce_channelsInTextureFormat".} =
  case int32(format)
  of 0x1c, 0x57: 4
  of 0x74: 3
  else: 0

proc construct(self: var MceAttribute) {.impl: "mce_constructV30".} =
  self.vertexField = 0
  self.location = 0
  self.unk8 = 0

proc construct(self: var MceAttribute, location: uint32, a1: uint32, field: MceVertexField) {.impl: "mce_constructV31".} =
  self.vertexField = uint8(int32(field))
  self.location = location
  self.unk8 = a1

proc `==`(self: MceAttribute, other: MceAttribute): bool {.impl: "mce_operator".} =
  self.vertexField == other.vertexField and self.location == other.location and self.unk8 == other.unk8

proc getVertexField(self: MceAttribute): MceVertexField {.impl: "mce_getVertexField".} =
  MceVertexField(int32(self.vertexField))

proc getLocation(self: MceAttribute): uint32 {.impl: "mce_getLocation".} =
  self.location

proc construct(self: var MceConstantBufferContainer) {.impl: "mce_constructV32".} =
  construct(MceConstantBufferContainerOGL(self))

proc destruct(self: var MceConstantBufferContainer) {.impl: "mce_destructV38".} =
  destruct(MceConstantBufferContainerOGL(self))

proc bindConstantBuffer(self: MceConstantBufferContainer, context: var MceRenderContext, a1: uint32, a2: uint32) {.impl: "mce_bindConstantBufferV2".} =
  bindConstantBuffer(MceConstantBufferContainerBase(self), context, a1, a2)

proc construct(self: var MceConstantBufferContainer, other: var MceConstantBufferContainer) {.impl: "mce_constructV33".} =
  construct(MceConstantBufferContainerOGL(self), MceConstantBufferContainerOGL(other))

proc getUnspecializedShaderConstant(self: var MceConstantBufferContainer, name: string): MceShaderConstantBase {.impl: "mce_getUnspecializedShaderConstant".} =
  for constant in self.constants:
    if constant != nil and constant.getName() == name:
      return constant
  nil

proc isDirty(self: MceConstantBufferContainer): bool {.impl: "mce_isDirtyV3".} =
  isDirty(MceConstantBufferContainerBase(self))

proc sync(self: var MceConstantBufferContainer, context: var MceRenderContext) {.impl: "mce_syncV3".} =
  if isDirty(MceConstantBufferContainerBase(self)):
    sync(MceConstantBufferContainerOGL(self), context)

proc registerReflectedShaderParameter(self: var MceConstantBufferContainer, uniform: MceUniformMetaData) {.impl: "mce_registerReflectedShaderParameterV2".} =
  registerReflectedShaderParameter(MceConstantBufferContainerBase(self), uniform)

proc getConstantBufferName(self: MceConstantBufferContainer): string {.impl: "mce_getConstantBufferNameV2".} =
  getConstantBufferName(MceConstantBufferContainerBase(self))

proc getConstantBufferSize(self: MceConstantBufferContainer): uint32 {.impl: "mce_getConstantBufferSizeV2".} =
  getConstantBufferSize(MceConstantBufferContainerBase(self))

proc finalizeConstantBufferLayout(self: var MceConstantBufferContainer) {.impl: "mce_finalizeConstantBufferLayoutV2".} =
  finalizeConstantBufferLayout(MceConstantBufferContainerBase(self))

proc allocateRenderContextBuffer(self: var MceConstantBufferContainer, context: var MceRenderContext) {.impl: "mce_allocateRenderContextBufferV2".} =
  allocateRenderContextBuffer(MceConstantBufferContainerBase(self), context)

proc construct(self: var MceDeviceInformation) {.impl: "mce_constructV34".} =
  construct(MceDeviceInformationOGL(self))

proc findChipsetInfo(self: var MceDeviceInformation) {.impl: "mce_findChipsetInfoV2".} =
  findChipsetInfo(MceDeviceInformationOGL(self))

proc getChipsetName(self: MceDeviceInformation): string {.impl: "mce_getChipsetNameV2".} =
  getChipsetName(MceDeviceInformationBase(self))

proc getChipsetVendorName(self: MceDeviceInformation): string {.impl: "mce_getChipsetVendorNameV2".} =
  getChipsetVendorName(MceDeviceInformationBase(self))

proc getGraphicsExtensions(self: MceDeviceInformation): string {.impl: "mce_getGraphicsExtensionsV2".} =
  getGraphicsExtensions(MceDeviceInformationBase(self))

proc getNativeScreenWidth(self: MceDeviceInformation): int32 {.impl: "mce_getNativeScreenWidthV2".} =
  getNativeScreenWidth(MceDeviceInformationBase(self))

proc getNativeScreenHeight(self: MceDeviceInformation): int32 {.impl: "mce_getNativeScreenHeightV2".} =
  getNativeScreenHeight(MceDeviceInformationBase(self))

proc getTearingSupport(self: MceDeviceInformation): bool {.impl: "mce_getTearingSupportV2".} =
  getTearingSupport(MceDeviceInformationBase(self))

proc construct(self: MceFrameBufferAttachment) {.impl: "mce_constructV35".} =
  construct(MceFrameBufferAttachmentOGL(self))

proc construct(self: MceFrameBufferAttachment, other: MceFrameBufferAttachment) {.impl: "mce_constructV36".} =
  construct(MceFrameBufferAttachmentOGL(self), MceFrameBufferAttachmentOGL(other))

proc destruct(self: MceFrameBufferAttachment) {.impl: "mce_destructV39".} =
  destruct(MceFrameBufferAttachmentOGL(self))

proc bindFrameBufferAttachment(self: MceFrameBufferAttachment) {.impl: "mce_bindFrameBufferAttachment".} =
  bindFrameBufferAttachment(MceFrameBufferAttachmentBase(self))

proc createFrameBufferAttachment(self: MceFrameBufferAttachment, context: var MceRenderContext) {.impl: "mce_createFrameBufferAttachmentV3".} =
  createFrameBufferAttachment(MceFrameBufferAttachmentOGL(self), context)

proc createFrameBufferAttachment(self: MceFrameBufferAttachment, context: var MceRenderContext, texture: var MceTexture, arrayIndex: uint8) {.impl: "mce_createFrameBufferAttachmentV4".} =
  createFrameBufferAttachment(MceFrameBufferAttachmentOGL(self), context, texture, arrayIndex)

proc construct(self: var MceFrameBufferObject) {.impl: "mce_constructV37".} =
  construct(MceFrameBufferObjectOGL(self))

proc construct(self: var MceFrameBufferObject, other: var MceFrameBufferObject) {.impl: "mce_constructV38".} =
  construct(MceFrameBufferObjectOGL(self), MceFrameBufferObjectOGL(other))

proc destruct(self: var MceFrameBufferObject) {.impl: "mce_destructV40".} =
  let context = MceRenderContextImmediate.get()
  if context != nil and context.currentFrameBuffer == addr self:
    context.currentFrameBuffer = nil
  destruct(MceFrameBufferObjectOGL(self))

proc bindFrameBuffer(self: var MceFrameBufferObject) {.impl: "mce_bindFrameBufferV2".} =
  let context = MceRenderContextImmediate.get()
  if context != nil:
    context.currentFrameBuffer = addr self
  bindFrameBuffer(MceFrameBufferObjectOGL(self))

proc resolveFrameBuffer(self: MceFrameBufferObject) {.impl: "mce_resolveFrameBufferV3".} =
  resolveFrameBuffer(MceFrameBufferObjectOGL(self))

proc resolveFrameBuffer(self: MceFrameBufferObject, target: MceFrameBufferObject) {.impl: "mce_resolveFrameBufferV4".} =
  resolveFrameBuffer(MceFrameBufferObjectOGL(self), target)

proc createFrameBuffer(self: var MceFrameBufferObject, context: var MceRenderContext, description: MceFrameBufferDescription) {.impl: "mce_createFrameBufferV2".} =
  createFrameBuffer(MceFrameBufferObjectOGL(self), context, description)

proc destroyFrameBuffer(self: var MceFrameBufferObject) {.impl: "mce_destroyFrameBufferV2".} =
  destroyFrameBuffer(MceFrameBufferObjectOGL(self))

proc createFrameBufferAttachment(self: var MceFrameBufferObject, context: var MceRenderContext, description: MceFrameBufferAttachmentDescription): MceFrameBufferAttachment {.impl: "mce_createFrameBufferAttachmentV5".} =
  createFrameBufferAttachment(MceFrameBufferObjectOGL(self), context, description)

proc createFrameBufferAttachment(self: var MceFrameBufferObject, context: var MceRenderContext, description: MceFrameBufferAttachmentDescription, texture: var MceTexture, arrayIndex: uint8): MceFrameBufferAttachment {.impl: "mce_createFrameBufferAttachmentV6".} =
  createFrameBufferAttachment(MceFrameBufferObjectOGL(self), context, description, texture, arrayIndex)

proc finalizeFrameBuffer(self: var MceFrameBufferObject) {.impl: "mce_finalizeFrameBufferV2".} =
  finalizeFrameBuffer(MceFrameBufferObjectOGL(self))

proc clearColorAttachment(self: MceFrameBufferObject) {.impl: "mce_clearColorAttachmentV2".} =
  if self.colorAttachment != nil:
    let description = self.colorAttachment.getFrameBufferAttachmentDescription()
    clearColorAttachment(MceFrameBufferObjectOGL(self),
      Color(r: description.unk28, g: description.clearStencil, b: description.unk30, a: description.unk34))

proc clearColorAttachment(self: MceFrameBufferObject, color: Color) {.impl: "mce_clearColorAttachmentV3".} =
  clearColorAttachment(MceFrameBufferObjectOGL(self), color)

proc clearStencilAttachment(self: MceFrameBufferObject) {.impl: "mce_clearStencilAttachmentV2".} =
  clearStencilAttachment(MceFrameBufferObjectOGL(self))

proc clearDepthStencilAttachment(self: MceFrameBufferObject) {.impl: "mce_clearDepthStencilAttachmentV2".} =
  if self.depthStencilAttachment != nil:
    let description = self.depthStencilAttachment.getFrameBufferAttachmentDescription()
    clearDepthStencilAttachment(MceFrameBufferObjectOGL(self), description.unk28, description.clearStencil)

proc clearDepthStencilAttachment(self: MceFrameBufferObject, depth: float32, stencil: float32) {.impl: "mce_clearDepthStencilAttachmentV3".} =
  clearDepthStencilAttachment(MceFrameBufferObjectOGL(self), depth, stencil)

proc discardFrameBuffer(self: var MceFrameBufferObject, identifier: MceFrameBufferAttachmentIdentifier) {.impl: "mce_discardFrameBufferV2".} =
  var id = identifier
  discardFrameBuffer(MceFrameBufferObjectOGL(self), 1, addr id)

proc setResolveSource(self: var MceFrameBufferObject, context: var MceRenderContext, source: MceFrameBufferObject) {.impl: "mce_setResolveSourceV2".} =
  setResolveSource(MceFrameBufferObjectOGL(self), context, source)

proc construct(self: var MceRasterizerState) {.impl: "mce_constructV39".} =
  construct(self.description)
  self.glCullFace = 0
  self.scissorEnabled = false
  self.cullEnabled = true
  self.depthBias = 0
  self.slopeScaledDepthBias = 0

proc destruct(self: var MceRasterizerState) {.impl: "mce_destructV41".} =
  destruct(self.description)

proc bindRasterizerState(self: MceRasterizerState, context: var MceRenderContext) {.impl: "mce_bindRasterizerState".} =
  bindRasterizerState(MceRasterizerStateOGL(self), context, false)

proc createRasterizerStateDescription(self: var MceRasterizerState, context: var MceRenderContext, description: MceRasterizerStateDescription) {.impl: "mce_createRasterizerStateDescription".} =
  createRasterizerStateDescription(MceRasterizerStateOGL(self), context, description)

proc setScissorRect(self: var MceRasterizerState, context: var MceRenderContext, x: float32, y: float32, width: float32, height: float32) {.impl: "mce_setScissorRect".} =
  setScissorRect(MceRasterizerStateOGL(self), context, x, y, width, height)

proc construct(self: var MceRasterizerStateDescription) {.impl: "mce_constructV40".} =
  self.depthBias = 0
  self.slopeScaledDepthBias = 0
  self.cullMode = 2
  self.unk9 = 0
  self.scissorEnabled = false

proc destruct(self: var MceRasterizerStateDescription) {.impl: "mce_destructV42".} = discard

proc `==`(self: MceRasterizerStateDescription, other: MceRasterizerStateDescription): bool {.impl: "mce_operatorV2".} =
  zfEq(self.depthBias, other.depthBias) and zfEq(self.slopeScaledDepthBias, other.slopeScaledDepthBias) and
    self.cullMode == other.cullMode and self.scissorEnabled == other.scissorEnabled and self.unk9 == other.unk9

proc `!=`(self: MceRasterizerStateDescription, other: MceRasterizerStateDescription): bool {.impl: "mce_operatorV3".} =
  not (self == other)

proc construct(self: var MceRenderContext) {.impl: "mce_constructV41".} =
  construct(MceRenderContextOGL(self))
  self.withinFrame = false

proc destruct(self: var MceRenderContext) {.impl: "mce_destructV43".} =
  destruct(MceRenderContextOGL(self))

proc getDevice(self: MceRenderContext): ptr MceRenderDevice {.impl: "mce_getDevice".} =
  getDevice(MceRenderContextBase(self))

proc createWindowSizeDependentResources(self: var MceRenderContext) {.impl: "mce_createWindowSizeDependentResources".} =
  createWindowSizeDependentResources(MceRenderContextBase(self))

proc clearContextState(self: var MceRenderContext) {.impl: "mce_clearContextState".} =
  self.blendStateSet = false
  self.depthStencilStateSet = false
  self.rasterizerStateSet = false
  var blend: MceBlendState
  construct(blend.description)
  blend.colorMask = [true, true, true, true]
  createBlendState(blend, self, initMceBlendStateDescription())
  var depth: MceDepthStencilState
  construct(MceDepthStencilStateOGL(depth))
  createDepthState(depth, self, initMceDepthStencilStateDescription())
  var raster = initMceRasterizerState()
  createRasterizerStateDescription(raster, self, initMceRasterizerStateDescription())
  destruct(raster)

proc beginFrame(self: var MceRenderContext) {.impl: "mce_beginFrame".} =
  self.withinFrame = true
  self.unka0 = 0
  unbindAllTextures(MceRenderContextOGL(self))

proc unbindAllTextures(self: var MceRenderContext) {.impl: "mce_unbindAllTextures".} =
  unbindAllTextures(MceRenderContextOGL(self))

proc endFrame(self: var MceRenderContext) {.impl: "mce_endFrame".} =
  self.withinFrame = false

proc isWithinFrame(self: var MceRenderContext): bool {.impl: "mce_isWithinFrame".} =
  self.withinFrame

proc lostContext(self: var MceRenderContext) {.impl: "mce_lostContext".} =
  self.clearContextState()
  lostContext(MceRenderContextOGL(self))

proc draw(self: var MceRenderContext, mode: McePrimitiveMode, first: uint32, count: uint32) {.impl: "mce_draw".} =
  draw(MceRenderContextOGL(self), mode, first, count)

proc drawIndexed(self: var MceRenderContext, mode: McePrimitiveMode, count: uint32, first: uint32) {.impl: "mce_drawIndexed".} =
  drawIndexed(MceRenderContextOGL(self), mode, count, first)

proc drawInstanced(self: var MceRenderContext, mode: McePrimitiveMode, a1: uint32, a2: uint32, a3: uint32) {.impl: "mce_drawInstanced".} =
  drawInstanced(MceRenderContextOGL(self), mode, a1, a2, a3)

proc drawIndexedInstanced(self: var MceRenderContext, mode: McePrimitiveMode, a1: uint32, a2: uint32, a3: uint32) {.impl: "mce_drawIndexedInstanced".} =
  drawIndexedInstanced(MceRenderContextOGL(self), mode, a1, a2, a3)

proc setDepthRange(self: var MceRenderContext, near: float32, far: float32) {.impl: "mce_setDepthRange".} =
  setDepthRange(MceRenderContextOGL(self), near, far)

proc setViewport(self: var MceRenderContext, width: uint32, height: uint32, near: float32, far: float32) {.impl: "mce_setViewport".} =
  setViewport(MceRenderContextOGL(self), width, height, near, far)

proc clearColorBuffer(self: var MceRenderContext, color: Color) {.impl: "mce_clearColorBuffer".} =
  clearColorBuffer(MceRenderContextOGL(self), color)

proc clearStencilBuffer(self: var MceRenderContext) {.impl: "mce_clearStencilBuffer".} =
  clearStencilBuffer(MceRenderContextOGL(self))

proc clearDepthStencilBuffer(self: var MceRenderContext) {.impl: "mce_clearDepthStencilBuffer".} =
  clearDepthStencilBuffer(MceRenderContextOGL(self))

proc setRenderTarget(self: var MceRenderContext) {.impl: "mce_setRenderTarget".} =
  setRenderTarget(MceRenderContextOGL(self))

proc flush(self: var MceRenderContext) {.impl: "mce_flush".} =
  flush(MceRenderContextOGL(self))

proc swapBuffers(self: var MceRenderContext) {.impl: "mce_swapBuffers".} =
  swapBuffers(MceRenderContextOGL(self))

proc discardBackbuffer(self: var MceRenderContext) {.impl: "mce_discardBackbuffer".} =
  discardBackbuffer(MceRenderContextOGL(self))

proc getDepthRange(self: MceRenderContext): Vec2 {.impl: "mce_getDepthRange".} =
  getDepthRange(MceRenderContextOGL(self))

proc captureScreenAsRGB(self: var MceRenderContext, pixels: var seq[uint8], width: var int32, height: var int32): bool {.impl: "mce_captureScreenAsRGB".} =
  captureScreenAsRGB(MceRenderContextOGL(self), pixels, width, height)

proc get(T: typedesc[MceRenderContextImmediate]): ptr MceRenderContext {.impl: "mce_get".} =
  MceRenderDevice.instance[].getRenderContext()

proc getAsConst(T: typedesc[MceRenderContextImmediate]): ptr MceRenderContext {.impl: "mce_getAsConst".} =
  MceRenderDevice.instance[].getRenderContextAsConst()

proc construct(self: var MceRenderDevice) {.impl: "mce_constructV42".} =
  construct(MceRenderDeviceBase(self))
  construct(self.featureSupport)

proc destruct(self: var MceRenderDevice) {.impl: "mce_destructV44".} =
  destruct(self.featureSupport)
  destruct(MceRenderDeviceBase(self))

proc createDevice(self: var MceRenderDevice, context: var MceRenderContext) {.impl: "mce_createDeviceV2".} =
  createDevice(MceRenderDeviceOGL(self), context)

proc getRenderContext(self: var MceRenderDevice): ptr MceRenderContext {.impl: "mce_getRenderContextV2".} =
  getRenderContext(MceRenderDeviceBase(self))

proc getRenderContextAsConst(self: MceRenderDevice): ptr MceRenderContext {.impl: "mce_getRenderContextAsConstV2".} =
  getRenderContextAsConst(MceRenderDeviceBase(self))

proc lostDevice(self: var MceRenderDevice) {.impl: "mce_lostDeviceV2".} =
  lostDevice(MceRenderDeviceBase(self))

proc getMultisampleQualityLevels(self: MceRenderDevice, format: MceTextureFormat, levels: var seq[MceSampleDescription]) {.impl: "mce_getMultisampleQualityLevelsV2".} =
  getMultisampleQualityLevels(MceRenderDeviceOGL(self), format, levels)

proc getClosestSupportedSampleDescription(self: MceRenderDevice, format: MceTextureFormat, description: MceSampleDescription): MceSampleDescription {.impl: "mce_getClosestSupportedSampleDescriptionV2".} =
  getClosestSupportedSampleDescription(MceRenderDeviceBase(self), format, description)

proc checkFeatureSupport(self: MceRenderDevice, feature: MceRenderFeature): bool {.impl: "mce_checkFeatureSupportV2".} =
  checkFeatureSupport(MceRenderDeviceOGL(self), feature)

proc getMaxVertexCount(self: var MceRenderDevice): uint32 {.impl: "mce_getMaxVertexCountV2".} =
  getMaxVertexCount(MceRenderDeviceOGL(self))

proc deviceWasLostOnPresent(self: MceRenderDevice): bool {.impl: "mce_deviceWasLostOnPresentV2".} =
  deviceWasLostOnPresent(MceRenderDeviceBase(self))

proc destruct(self: var MceFeatureSupportOGL) {.impl: "mce_destructV45".} = discard

proc construct(self: MceShader, vertexProgram: MceShaderProgram, fragmentProgram: MceShaderProgram, geometryProgram: MceShaderProgram) {.impl: "mce_constructV43".} =
  construct(MceShaderOGL(self), vertexProgram, fragmentProgram, geometryProgram)

proc destruct(self: MceShader) {.impl: "mce_destructV46".} =
  destruct(MceShaderOGL(self))

proc bindShader(self: MceShader, context: var MceRenderContext, format: MceVertexFormat, data: pointer, a3: uint32) {.impl: "mce_bindShader".} =
  bindShader(MceShaderOGL(self), context, format, data, a3)

proc isBuiltFrom(self: MceShader, prefix: string, vertexName: string, fragmentName: string, geometryName: string): bool {.impl: "mce_isBuiltFrom".} =
  isBuiltFrom(MceShaderBase(self), prefix, vertexName, fragmentName, geometryName)

proc compileAndLinkShader(self: MceShader) {.impl: "mce_compileAndLinkShader".} =
  compileAndLinkShader(MceShaderOGL(self))

proc finalizeShaderUniforms(self: MceShader) {.impl: "mce_finalizeShaderUniforms".} =
  finalizeShaderUniforms(MceShaderOGL(self))

proc freeCompilerResources(T: typedesc[MceShader]) {.impl: "mce_freeCompilerResources".} =
  MceShaderOGL.freeCompilerResources()

proc resetLastProgram(T: typedesc[MceShader]) {.impl: "mce_resetLastProgram".} =
  MceShaderOGL.resetLastProgram()

proc construct(self: MceShaderProgram, shaderType: MceShaderType, source: var string, header: string, path: string) {.impl: "mce_constructV44".} =
  construct(MceShaderProgramOGL(self), shaderType, source, header, path)

proc destruct(self: MceShaderProgram) {.impl: "mce_destructV47".} =
  destruct(MceShaderProgramOGL(self))

proc isValid(self: MceShaderProgram): bool {.impl: "mce_isValid".} =
  self.valid

proc construct(self: var MceTexture) {.impl: "mce_constructV45".} =
  construct(MceTextureOGL(self))

proc construct(self: var MceTexture, glTexture: uint32) {.impl: "mce_constructV46".} =
  construct(MceTextureOGL(self), glTexture)

proc construct(self: var MceTexture, glTexture: uint32, description: MceTextureDescription) {.impl: "mce_constructV47".} =
  construct(MceTextureOGL(self), glTexture, description)

proc assign(self: var MceTexture, other: var MceTexture) {.impl: "mce_assign".} =
  assign(MceTextureOGL(self), MceTextureOGL(other))

proc destruct(self: var MceTexture) {.impl: "mce_destructV48".} =
  destruct(MceTextureOGL(self))

proc deleteTexture(self: var MceTexture) {.impl: "mce_deleteTexture".} =
  deleteTexture(MceTextureOGL(self))

proc createTexture(self: var MceTexture, context: var MceRenderContext, description: MceTextureDescription) {.impl: "mce_createTexture".} =
  createTexture(MceTextureOGL(self), context, description)

proc bindTexture(self: MceTexture, context: var MceRenderContext, unit: uint32, a2: uint32) {.impl: "mce_bindTexture".} =
  bindTexture(MceTextureOGL(self), context, unit, a2)

proc unbindTexture(self: MceTexture, context: var MceRenderContext, unit: uint32) {.impl: "mce_unbindTexture".} =
  unbindTexture(MceTextureOGL(self), context, unit)

proc subBuffer(self: var MceTexture, context: var MceRenderContext, data: pointer, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32) {.impl: "mce_subBuffer".} =
  subBuffer(MceTextureOGL(self), context, data, a2, a3, a4, a5, a6)

proc subBuffer(self: var MceTexture, context: var MceRenderContext, data: pointer) {.impl: "mce_subBufferV2".} =
  subBuffer(MceTextureOGL(self), context, data)

proc copyTexture(self: var MceTexture, context: var MceRenderContext, source: ptr MceTexture, a2: uint32, a3: uint32, a4: uint32, a5: uint32) {.impl: "mce_copyTexture".} =
  copyTexture(MceTextureOGL(self), context, source, a2, a3, a4, a5)

proc loadMipMap(self: var MceTexture, context: var MceRenderContext, data: pointer, mip: uint32) {.impl: "mce_loadMipMap".} =
  let description = getDescription(MceTextureBase(self))
  createMipStorage(MceTextureOGL(self), context, data, description.width shr (mip and 0x1f), description.height shr (mip and 0x1f), mip)

proc getDescription(self: MceTexture): MceTextureDescription {.impl: "mce_getDescription".} =
  getDescription(MceTextureBase(self))

proc subBuffer(self: var MceTexture, context: var MceRenderContext, data: pointer, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32, a7: uint32) {.impl: "mce_subBufferV3".} =
  subBuffer(MceTextureOGL(self), context, data, a2, a3, a4, a5, a6, a7)

proc copyTextureImage(self: var MceTexture, context: var MceRenderContext, source: ptr MceTexture, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32, a7: uint32, a8: uint32, a9: uint32) {.impl: "mce_copyTextureImage".} =
  copyTextureImage(MceTextureOGL(self), context, source, a2, a3, a4, a5, a6, a7, a8, a9)

proc isCreated(self: MceTexture): bool {.impl: "mce_isCreated".} =
  isCreated(MceTextureBase(self))

proc ownsResource(self: MceTexture): bool {.impl: "mce_ownsResource".} =
  ownsResource(MceTextureBase(self))

proc getInternalTexture(self: var MceTexture): uint32 {.impl: "mce_getInternalTexture".} =
  getInternalTexture(MceTextureOGL(self))

proc construct(self: var MceConstantBufferContainerOGL) {.impl: "mce_constructV48".} =
  construct(MceConstantBufferContainerBase(self))

proc construct(self: var MceConstantBufferContainerOGL, other: var MceConstantBufferContainerOGL) {.impl: "mce_constructV49".} =
  construct(MceConstantBufferContainerBase(self), MceConstantBufferContainerBase(other))

proc destruct(self: var MceConstantBufferContainerOGL) {.impl: "mce_destructV49".} =
  destruct(MceConstantBufferContainerBase(self))

proc sync(self: var MceConstantBufferContainerOGL, context: var MceRenderContext) {.impl: "mce_syncV4".} = discard

proc construct(self: var MceDepthStencilStateOGL) {.impl: "mce_constructV50".} =
  construct(self.description)
  self.glDepthFunc = 0
  self.glFrontFunc = 0
  self.glFrontOps = [0'u32, 0, 0]
  self.glBackFunc = 0
  self.glBackOps = [0'u32, 0, 0]
  self.unk3c = 0
  self.unk40 = 0
  self.unk44 = true

proc createDepthState(self: var MceDepthStencilStateOGL, context: var MceRenderContext, description: MceDepthStencilStateDescription) {.impl: "mce_createDepthState".} =
  construct(self)
  createDepthState(MceDepthStencilStateBase(self), context, description)
  self.glDepthFunc = glCompareFunc(description.depthFunc)
  self.glFrontFunc = glCompareFunc(description.frontFace.stencilFunc)
  self.glFrontOps = [glStencilOpEnum(description.frontFace.unk3), glStencilOpEnum(description.frontFace.unk1),
    glStencilOpEnum(description.frontFace.unk2)]
  self.glBackFunc = glCompareFunc(description.backFace.stencilFunc)
  self.glBackOps = [glStencilOpEnum(description.backFace.unk3), glStencilOpEnum(description.backFace.unk1),
    glStencilOpEnum(description.backFace.unk2)]
  self.unk3c = description.stencilReadMask
  self.unk40 = description.stencilWriteMask
  self.unk44 = description.depthWriteMask != 0
  if not context.depthStencilStateSet:
    bindDepthStencilState(self, context, true)
    context.depthStencilState = description
    context.depthStencilStateSet = true

proc bindDepthStencilState(self: var MceDepthStencilStateOGL, context: var MceRenderContext, force: bool) {.impl: "mce_bindDepthStencilState".} =
  setStencilRef(MceDepthStencilStateBase(self), context)
  if context.depthStencilState.depthTestEnabled != self.description.depthTestEnabled or force:
    if self.description.depthTestEnabled:
      glEnable(0xb71)
    else:
      glDisable(0xb71)
    context.depthStencilState.depthTestEnabled = self.description.depthTestEnabled
  if context.depthStencilState.stencilTestEnabled != self.description.stencilTestEnabled or force:
    if self.description.stencilTestEnabled:
      glEnable(0xb90)
    else:
      glDisable(0xb90)
    context.depthStencilState.stencilTestEnabled = self.description.stencilTestEnabled
  if context.depthStencilState.frontFace.stencilFunc != self.description.frontFace.stencilFunc or
      context.depthStencilState.backFace.stencilFunc != self.description.backFace.stencilFunc or
      context.depthStencilState.stencilReadMask != self.description.stencilReadMask or
      context.depthStencilState.stencilRef != self.description.stencilRef or force:
    glStencilFuncSeparate(0x404, self.glFrontFunc, int32(self.description.stencilRef), self.unk3c)
    glStencilFuncSeparate(0x405, self.glBackFunc, int32(self.description.stencilRef), self.unk3c)
    context.depthStencilState.frontFace.stencilFunc = self.description.frontFace.stencilFunc
    context.depthStencilState.backFace.stencilFunc = self.description.backFace.stencilFunc
    context.depthStencilState.stencilReadMask = self.description.stencilReadMask
    context.depthStencilState.stencilRef = self.description.stencilRef
  if context.depthStencilState.frontFace.unk3 != self.description.frontFace.unk3 or
      context.depthStencilState.frontFace.unk1 != self.description.frontFace.unk1 or
      context.depthStencilState.frontFace.unk2 != self.description.frontFace.unk2 or force:
    glStencilOpSeparate(0x404, self.glFrontOps[0], self.glFrontOps[1], self.glFrontOps[2])
    context.depthStencilState.frontFace.unk3 = self.description.frontFace.unk3
    context.depthStencilState.frontFace.unk1 = self.description.frontFace.unk1
    context.depthStencilState.frontFace.unk2 = self.description.frontFace.unk2
  if context.depthStencilState.backFace.unk3 != self.description.backFace.unk3 or
      context.depthStencilState.backFace.unk1 != self.description.backFace.unk1 or
      context.depthStencilState.backFace.unk2 != self.description.backFace.unk2 or force:
    glStencilOpSeparate(0x405, self.glBackOps[0], self.glBackOps[1], self.glBackOps[2])
    context.depthStencilState.backFace.unk3 = self.description.backFace.unk3
    context.depthStencilState.backFace.unk1 = self.description.backFace.unk1
    context.depthStencilState.backFace.unk2 = self.description.backFace.unk2
  if context.depthStencilState.stencilWriteMask != self.description.stencilWriteMask or force:
    glStencilMask(self.unk40)
    context.depthStencilState.stencilWriteMask = self.description.stencilWriteMask
  if context.depthStencilState.depthFunc != self.description.depthFunc or force:
    glDepthFunc(self.glDepthFunc)
    context.depthStencilState.depthFunc = self.description.depthFunc
  if context.depthStencilState.depthWriteMask != self.description.depthWriteMask or force:
    glDepthMask(self.unk44)
    context.depthStencilState.depthWriteMask = self.description.depthWriteMask
  context.depthStencilState.useStencilRefOverride = self.description.useStencilRefOverride
  bindDepthStencilState(MceDepthStencilStateBase(self), context)

proc construct(self: var MceDeviceInformationOGL) {.impl: "mce_constructV51".} =
  construct(MceDeviceInformationBase(self))

proc findChipsetInfo(self: var MceDeviceInformationOGL) {.impl: "mce_findChipsetInfoV3".} =
  self.graphicsExtensions = Gl.getOpenGLExtensions()
  self.chipsetVendorName = Gl.getOpenGLVendor()
  self.graphicsVersion = Gl.getOpenGLVersion()
  self.tearingSupport = false
  self.adapterDescription.unk0 = Gl.getOpenGLRenderer()
  for chipset in Mce.chipsets.mitems:
    if self.adapterDescription.unk0.find($chipset.name) >= 0:
      self.chipsetInfo = addr chipset
      return

proc construct(self: var MceFeatureSupportOGL) {.impl: "mce_constructV52".} =
  self.unk0 = 0
  self.unk4 = 0
  self.unka = 0
  self.vendor = Gl.getOpenGLVendor()
  self.renderer = Gl.getOpenGLRenderer()
  self.unk14 = Gl.getOpenGLVersion()
  self.unk18 = Gl.getOpenGLExtensions()
  let version = GlVersion.parse()
  self.unk0 = uint32(version.major)
  self.unk4 = uint32(version.minor)
  self.unk8 = version.unk8
  self.unka = uint8(version.unka)
  self.features[0] = self.unk8 != 0
  var multisample = false
  if self.unk8 != 0:

    let rendererText = glGetString(0x1f01)
    let versionText = glGetString(0x1f02)
    let rendererName = if rendererText.isNil: "" else: $rendererText
    let versionName = if versionText.isNil: "" else: $versionText
    let es30 = versionName.find("OpenGL ES 3.0") >= 0
    let blocked = (rendererName.find("Adreno (TM) 420") >= 0 and es30) or
      (rendererName.find("Adreno (TM) 320") >= 0 and es30) or
      (rendererName.find("Adreno (TM) 305") >= 0 and es30) or
      rendererName.find("PowerVR Rogue G6200") >= 0 or rendererName.find("PowerVR Rogue GX6250") >= 0
    if not blocked:
      multisample = glHasRenderbufferStorageMultisample()
  when defined(windows):
    multisample = glHasRenderbufferStorageMultisample() and nbGlBlitFramebufferHook != nil
  self.features[1] = multisample
  self.features[2] = false
  self.features[3] = self.unk8 != 0
  if self.unk18.find("GL_APPLE_texture_max_level") >= 0:
    self.features[3] = true
  self.features[4] = self.unk8 != 0
  self.features[5] = self.unk8 != 0

  self.features[7] = false
  self.features[8] = self.unk8 != 0

proc checkFeatureSupport(self: MceFeatureSupportOGL, feature: MceRenderFeature): bool {.impl: "mce_checkFeatureSupportV3".} =
  let i = int(int32(feature))
  if i < 0 or i > 8:
    return false
  self.features[i]

proc getMaxVertexCount(self: MceFeatureSupportOGL): uint32 {.impl: "mce_getMaxVertexCountV3".} =
  if self.unk8 != 0: 0xffffffff'u32 else: 0xffff'u32

proc construct(self: MceFrameBufferAttachmentOGL) {.impl: "mce_constructV53".} =
  construct(MceFrameBufferAttachmentBase(self))
  self.glRenderBuffer = 0
  self.clearMask = 0
  self.glAttachment = 0

proc construct(self: MceFrameBufferAttachmentOGL, other: MceFrameBufferAttachmentOGL) {.impl: "mce_constructV54".} =
  construct(MceFrameBufferAttachmentBase(self), MceFrameBufferAttachmentBase(other))
  destroyFrameBufferAttachment(self)
  self.glRenderBuffer = other.glRenderBuffer
  other.glRenderBuffer = 0
  swap(self.clearMask, other.clearMask)
  swap(self.glAttachment, other.glAttachment)

proc destroyFrameBufferAttachment(self: MceFrameBufferAttachmentOGL) {.impl: "mce_destroyFrameBufferAttachment".} =
  if self.glRenderBuffer != 0:
    destroyRenderBuffer(self)
  self.clearMask = 0
  self.glAttachment = 0

proc destruct(self: MceFrameBufferAttachmentOGL) {.impl: "mce_destructV50".} =
  destroyFrameBufferAttachment(self)
  destruct(MceFrameBufferAttachmentBase(self))

proc createFrameBufferAttachment(self: MceFrameBufferAttachmentOGL, context: var MceRenderContext) {.impl: "mce_createFrameBufferAttachmentV7".} =
  createFrameBufferAttachment(MceFrameBufferAttachmentBase(self), context)
  setAttachmentIndexAndClearMask(self)
  if not self.description.useTexture:
    createRenderBuffer(self)
    allocateRenderBuffer(self)
  else:
    allocateTexture(MceFrameBufferAttachmentBase(self), context)
    setBackingTexture(self)

proc setAttachmentIndexAndClearMask(self: MceFrameBufferAttachmentOGL) {.impl: "mce_setAttachmentIndexAndClearMask".} =
  case self.description.attachmentType
  of fbatColor:
    let index = self.frameBuffer.freeColorIndices[^1]
    self.glAttachment = index + 0x8ce0'u32
    self.clearMask = 0x4000
    self.frameBuffer.freeColorIndices.setLen(self.frameBuffer.freeColorIndices.len - 1)
  of fbatDepth:
    self.glAttachment = 0x8d00
    self.clearMask = 0x100
  of fbatStencil:
    self.glAttachment = 0x8d20
    self.clearMask = 0x400
  of fbatDepthStencil:
    self.glAttachment = 0x821a
    self.clearMask = 0x500
  else:
    discard
  self.frameBuffer.clearMask = self.frameBuffer.clearMask or self.clearMask

proc setBackingTexture(self: MceFrameBufferAttachmentOGL) {.impl: "mce_setBackingTexture".} =
  let texture = getInternalTexture(self.texture[])
  if not self.description.unk3d:
    let target = if self.description.sampleDescription.count < 2: 0xde1'u32 else: 0x9100'u32
    glFramebufferTexture2D(0x8d40, self.glAttachment, target, texture, int32(self.arrayIndex))
  else:
    Mce.glFramebufferTexture2DMultisampleMCE(0x8d40, self.glAttachment, 0xde1, texture, 0,
      self.description.sampleDescription.count)
  self.created = true

proc createRenderBuffer(self: MceFrameBufferAttachmentOGL) {.impl: "mce_createRenderBuffer".} =
  glGenRenderbuffers(1, addr self.glRenderBuffer)
  glBindRenderbuffer(0x8d41, self.glRenderBuffer)

proc allocateRenderBuffer(self: MceFrameBufferAttachmentOGL) {.impl: "mce_allocateRenderBuffer".} =
  let format = MceTextureHelperOGL.getOpenGLSizedInternalFormatFromTextureFormat(self.description.format)
  let samples = self.description.sampleDescription.count
  if not self.description.unk3d:
    if samples < 2:
      glRenderbufferStorage(0x8d41, format, cast[int32](self.description.width), cast[int32](self.description.height))
    else:
      glRenderbufferStorageMultisample(0x8d41, samples, format, cast[int32](self.description.width),
        cast[int32](self.description.height))
  else:
    Mce.glRenderbufferStorageMultisampleMCE(0x8d41, samples, format, cast[int32](self.description.width),
      cast[int32](self.description.height))
  glFramebufferRenderbuffer(0x8d40, self.glAttachment, 0x8d41, self.glRenderBuffer)
  self.created = true

proc createFrameBufferAttachment(self: MceFrameBufferAttachmentOGL, context: var MceRenderContext, texture: var MceTexture, arrayIndex: uint8) {.impl: "mce_createFrameBufferAttachmentV8".} =
  createFrameBufferAttachment(MceFrameBufferAttachmentBase(self), context, texture, arrayIndex)
  setAttachmentIndexAndClearMask(self)
  setBackingTexture(self)

proc setResolveSourceAttachment(self: MceFrameBufferAttachmentOGL) {.impl: "mce_setResolveSourceAttachment".} =
  discard getInternalTexture(self.texture[])
  discard isBound(MceFrameBufferObjectOGL(self.frameBuffer[]))
  let samples = self.description.sampleDescription.count
  let attachment = self.glAttachment
  let texture = getInternalTexture(self.texture[])
  let target = if samples < 2: 0xde1'u32 else: 0x9100'u32
  glFramebufferTexture2D(0x8ca8, attachment, target, texture, int32(self.arrayIndex))

proc destroyRenderBuffer(self: MceFrameBufferAttachmentOGL) {.impl: "mce_destroyRenderBuffer".} =
  glDeleteRenderbuffers(1, addr self.glRenderBuffer)
  self.glRenderBuffer = 0

proc bindRenderBuffer(self: MceFrameBufferAttachmentOGL) {.impl: "mce_bindRenderBuffer".} =
  glBindRenderbuffer(0x8d41, self.glRenderBuffer)

proc checkBinding(self: MceFrameBufferAttachmentOGL) {.impl: "mce_checkBinding".} = discard

proc construct(self: var MceFrameBufferObjectOGL) {.impl: "mce_constructV55".} =
  construct(MceFrameBufferObjectBase(self))
  self.glFrameBuffer = 0
  self.clearMask = 0
  self.drawBuffers = @[]
  self.freeColorIndices = @[]

proc construct(self: var MceFrameBufferObjectOGL, other: var MceFrameBufferObjectOGL) {.impl: "mce_constructV56".} =
  construct(MceFrameBufferObjectBase(self))
  self.drawBuffers = @[]
  self.freeColorIndices = @[]
  if addr(self) != addr(other):
    if self.glFrameBuffer != 0:
      destroyFrameBuffer(self)
    self.glFrameBuffer = other.glFrameBuffer
    self.clearMask = other.clearMask
    self.drawBuffers = move(other.drawBuffers)
    self.freeColorIndices = move(other.freeColorIndices)

proc destroyFrameBuffer(self: var MceFrameBufferObjectOGL) {.impl: "mce_destroyFrameBufferV3".} =
  glDeleteFramebuffers(1, addr self.glFrameBuffer)
  self.glFrameBuffer = 0
  self.clearMask = 0
  self.drawBuffers.setLen(0)
  self.freeColorIndices.setLen(0)
  destroyFrameBuffer(MceFrameBufferObjectBase(self))

proc destruct(self: var MceFrameBufferObjectOGL) {.impl: "mce_destructV51".} =
  if self.glFrameBuffer != 0:
    destroyFrameBuffer(self)
  self.freeColorIndices = @[]
  self.drawBuffers = @[]
  destruct(MceFrameBufferObjectBase(self))

proc bindFrameBuffer(self: var MceFrameBufferObjectOGL) {.impl: "mce_bindFrameBufferV3".} =
  bindFrameBuffer(MceFrameBufferObjectBase(self))
  glBindFramebuffer(0x8d40, self.glFrameBuffer)

proc resolveFrameBuffer(self: MceFrameBufferObjectOGL) {.impl: "mce_resolveFrameBufferV5".} =
  resolveFrameBuffer(MceFrameBufferObjectBase(self))
  glBindFramebuffer(0x8ca8, self.glFrameBuffer)
  glBindFramebuffer(0x8ca9, 0)
  glBlitFramebuffer(0, 0, cast[int32](self.description.width), cast[int32](self.description.height), 0, 0,
    cast[int32](self.description.width), cast[int32](self.description.height), 0x4000, 0x2600)

proc resolveFrameBuffer(self: MceFrameBufferObjectOGL, target: MceFrameBufferObject) {.impl: "mce_resolveFrameBufferV6".} =
  resolveFrameBuffer(MceFrameBufferObjectBase(self), target)
  let targetMask = target.clearMask
  let sourceMask = self.clearMask
  glBindFramebuffer(0x8ca8, self.glFrameBuffer)
  glBindFramebuffer(0x8ca9, target.glFrameBuffer)
  discard glCheckFramebufferStatus(0x8ca8)
  glBlitFramebuffer(0, 0, cast[int32](self.description.width), cast[int32](self.description.height), 0, 0,
    cast[int32](target.description.width), cast[int32](target.description.height), targetMask and sourceMask,
    0x2600)

proc createFrameBuffer(self: var MceFrameBufferObjectOGL, context: var MceRenderContext, description: MceFrameBufferDescription) {.impl: "mce_createFrameBufferV3".} =
  if self.freeColorIndices.len == 0:
    self.freeColorIndices.setLen(1)
  elif self.freeColorIndices.len > 1:
    self.freeColorIndices.setLen(1)
  for i in 0 ..< self.freeColorIndices.len:
    self.freeColorIndices[i] = cast[uint32](0'i32 - int32(i))
  createFrameBuffer(MceFrameBufferObjectBase(self), context, description)
  glGenFramebuffers(1, addr self.glFrameBuffer)
  bindFrameBuffer(MceFrameBufferObjectBase(self))
  glBindFramebuffer(0x8d40, self.glFrameBuffer)

proc createFrameBufferAttachment(self: var MceFrameBufferObjectOGL, context: var MceRenderContext, description: MceFrameBufferAttachmentDescription): MceFrameBufferAttachment {.impl: "mce_createFrameBufferAttachmentV9".} =
  createFrameBufferAttachment(MceFrameBufferObjectBase(self), context, description)

proc createFrameBufferAttachment(self: var MceFrameBufferObjectOGL, context: var MceRenderContext, description: MceFrameBufferAttachmentDescription, texture: var MceTexture, arrayIndex: uint8): MceFrameBufferAttachment {.impl: "mce_createFrameBufferAttachmentV10".} =
  createFrameBufferAttachment(MceFrameBufferObjectBase(self), context, description, texture, arrayIndex)

proc finalizeFrameBuffer(self: var MceFrameBufferObjectOGL) {.impl: "mce_finalizeFrameBufferV3".} =
  finalizeFrameBuffer(MceFrameBufferObjectBase(self))
  for attachment in self.attachments:
    if attachment.description.attachmentType == fbatColor:
      self.drawBuffers.add attachment.glAttachment
  discard glCheckFramebufferStatus(0x8d40)

proc clearColorAttachment(self: MceFrameBufferObjectOGL, color: Color) {.impl: "mce_clearColorAttachmentV4".} =
  if self.colorAttachment != nil:
    clearFrameBufferInternal(self, color, self.colorAttachment.clearMask)
  clearColorAttachment(MceFrameBufferObjectBase(self), color)

proc clearFrameBufferInternal(self: MceFrameBufferObjectOGL, color: Color, mask: uint32) {.impl: "mce_clearFrameBufferInternal".} =
  var binding: int32
  glGetIntegerv(0x8ca6, addr binding)
  let context = MceRenderContextImmediate.get()
  glScissor(0, 0, cast[int32](self.description.width), cast[int32](self.description.height))
  glViewport(0, 0, cast[int32](self.description.width), cast[int32](self.description.height))
  if (mask and 0x4000) != 0:
    glColorMask(true, true, true, true)
    glClearColor(color.r, color.g, color.b, color.a)
    context.blendState.colorWriteMask = 0xf
  if (mask and 0x100) != 0:
    glDepthMask(true)
    glClearDepthf(color.r)
    context.depthStencilState.depthWriteMask = 1
  if (mask and 0x400) != 0:
    glStencilMask(0xffffffff'u32)
    glClearStencil(cvttss2si32(color.g))
    context.depthStencilState.stencilWriteMask = 0xffffffff'u32
  glClear(mask)

proc clearStencilAttachment(self: MceFrameBufferObjectOGL) {.impl: "mce_clearStencilAttachmentV3".} =
  if self.depthStencilAttachment != nil:
    let description = self.depthStencilAttachment.getFrameBufferAttachmentDescription()
    var binding: int32
    glGetIntegerv(0x8ca6, addr binding)
    let context = MceRenderContextImmediate.get()
    glScissor(0, 0, cast[int32](self.description.width), cast[int32](self.description.height))
    glViewport(0, 0, cast[int32](self.description.width), cast[int32](self.description.height))
    glStencilMask(0xffffffff'u32)
    glClearStencil(cvttss2si32(description.clearStencil))
    context.depthStencilState.stencilWriteMask = 0xffffffff'u32
    glClear(0x400)
  clearStencilAttachment(MceFrameBufferObjectBase(self))

proc clearDepthStencilAttachment(self: MceFrameBufferObjectOGL, depth: float32, stencil: float32) {.impl: "mce_clearDepthStencilAttachmentV4".} =
  if self.depthStencilAttachment != nil:
    let description = self.depthStencilAttachment.getFrameBufferAttachmentDescription()
    clearFrameBufferInternal(self, Color(r: depth, g: stencil, b: description.unk30, a: description.unk34),
      self.depthStencilAttachment.clearMask)
  clearDepthStencilAttachment(MceFrameBufferObjectBase(self), depth, stencil)

proc discardFrameBuffer(self: var MceFrameBufferObjectOGL, count: uint32, attachments: ptr MceFrameBufferAttachmentIdentifier) {.impl: "mce_discardFrameBufferV3".} =
  var names: array[12, uint32]
  glGetIntegerv(0x8ca6, cast[ptr int32](addr names[0]))
  let identifiers = cast[ptr UncheckedArray[int32]](attachments)
  var i = 0'u32
  while i != count:
    let id = cast[uint32](identifiers[int(i)])
    const table = [0x8d00'u32, 0x8d20, 0x821a, 0x8ce0, 0x8ce1, 0x8ce2, 0x8ce3, 0x8ce4, 0x8ce5, 0x8ce6, 0x8ce7]
    let name = if id - 1'u32 < 0xb'u32: table[int(id) - 1] else: 0'u32
    doAssert i < 12
    names[int(i)] = name
    inc i
  glInvalidateFramebuffer(0x8d40, cast[int32](count), addr names[0])

proc isBound(self: MceFrameBufferObjectOGL): bool {.impl: "mce_isBound".} =
  var bound: int32
  glGetIntegerv(0x8ca6, addr bound)
  cast[uint32](bound) == self.glFrameBuffer

proc setResolveSource(self: var MceFrameBufferObjectOGL, context: var MceRenderContext, source: MceFrameBufferObject) {.impl: "mce_setResolveSourceV3".} =
  var binding: int32
  glGetIntegerv(0x8ca6, addr binding)
  setResolveSource(MceFrameBufferObjectBase(self), context, source)
  for attachment in source.attachments:
    var description = attachment.getFrameBufferAttachmentDescription()
    if description.useTexture:
      description.useTexture = true
      let created = createFrameBufferAttachment(MceFrameBufferObjectBase(self), context, description)
      setResolveSourceAttachment(MceFrameBufferAttachmentOGL(created))
      self.clearMask = self.clearMask or
        MceMaskHelperOGL.getOpenGLMaskFromFrameBufferAttachmentType(description.attachmentType)

proc glFramebufferTexture2DMultisampleMCE(T: typedesc[Mce], target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32, samples: int32) {.impl: "mce_glFramebufferTexture2DMultisampleMCE".} =
  if glHasFramebufferTexture2DMultisampleExt():
    glFramebufferTexture2DMultisampleExt(target, attachment, textarget, texture, level, samples)
  elif glHasFramebufferTexture2DMultisampleImg():
    glFramebufferTexture2DMultisampleImg(target, attachment, textarget, texture, level, samples)

proc glRenderbufferStorageMultisampleMCE(T: typedesc[Mce], target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.impl: "mce_glRenderbufferStorageMultisampleMCE".} =
  if gladExtMultisampledRenderToTexture() and glHasRenderbufferStorageMultisampleExt():
    glRenderbufferStorageMultisampleExt(target, samples, internalformat, width, height)
  elif gladImgMultisampledRenderToTexture() and glHasRenderbufferStorageMultisampleImg():
    glRenderbufferStorageMultisampleImg(target, samples, internalformat, width, height)

proc glInvalidateFramebufferMCE(T: typedesc[Mce], target: uint32, count: int32, attachments: ptr uint32) {.impl: "mce_glInvalidateFramebufferMCE".} =
  if not gladEs30():
    if gladExtDiscardFramebuffer() and glHasDiscardFramebufferExt():
      glDiscardFramebufferExt(target, count, attachments)
  else:
    glInvalidateFramebuffer(target, count, attachments)

proc getOpenGLMaskFromFrameBufferAttachmentType(T: typedesc[MceMaskHelperOGL], attachmentType: MceFrameBufferAttachmentType): uint32 {.impl: "mce_getOpenGLMaskFromFrameBufferAttachmentType".} =
  case attachmentType
  of fbatColor: 0x4000
  of fbatDepth: 0x100
  of fbatStencil: 0x400
  of fbatDepthStencil: 0x500
  else: 0

proc getOpenGLInternalTextureFormat(T: typedesc[MceTextureHelperOGL], format: MceTextureFormat): uint32 {.impl: "mce_getOpenGLInternalTextureFormat".} =
  case int32(format)
  of 0x1c: 0x1908
  of 0x2d: 0x88f0
  else: 0

proc getOpenGLTextureFormatFromTextureFormat(T: typedesc[MceTextureHelperOGL], format: MceTextureFormat): uint32 {.impl: "mce_getOpenGLTextureFormatFromTextureFormat".} =
  case int32(format)
  of 0xb, 0x1c, 0x1d, 0x56, 0x57, 0x5b, 0x73: 0x1908
  of 0x2d, 0x37: 0x84f9
  of 0x55: 0x1907
  else: 0

proc getOpenGLSizedInternalFormatFromTextureFormat(T: typedesc[MceTextureHelperOGL], format: MceTextureFormat): uint32 {.impl: "mce_getOpenGLSizedInternalFormatFromTextureFormat".} =
  case int32(format)
  of 0x1c, 0x1d, 0x57: 0x8058
  of 0xb: 0x881a
  of 0x2d: 0x88f0
  of 0x55: 0x8d62
  of 0x56: 0x8057
  of 0x5b: 0x8c43
  of 0x37: 0x81a5
  of 0x73: 0x8056
  else: 0

proc getOpenGLTextureTypeFromTextureFormat(T: typedesc[MceTextureHelperOGL], format: MceTextureFormat): uint32 {.impl: "mce_getOpenGLTextureTypeFromTextureFormat".} =
  case int32(format)
  of 0x1c, 0x57: 0x1401
  of 0x2d: 0x84fa
  of 0x55: 0x8363
  else: 0

proc getOpenGLTextureTargetFromTextureDescription(T: typedesc[MceTextureHelperOGL], description: MceTextureDescription): uint32 {.impl: "mce_getOpenGLTextureTargetFromTextureDescription".} =
  if description.sampleDescription.count >= 2:
    return 0x9100
  if description.isCubemap:
    return 0x8513
  if getArraySize(MceImageDescription(description)) > 1: 0x8c1a else: 0xde1

proc getOpenGLCubemapTargetFromArrayIndex(T: typedesc[MceTextureHelperOGL], index: uint32): uint32 {.impl: "mce_getOpenGLCubemapTargetFromArrayIndex".} =
  0x8515'u32 + index

proc createRasterizerStateDescription(self: var MceRasterizerStateOGL, context: var MceRenderContext, description: MceRasterizerStateDescription) {.impl: "mce_createRasterizerStateDescriptionV2".} =
  createRasterizerStateDescription(MceRasterizerStateBase(self), context, description)
  self.scissorEnabled = description.scissorEnabled
  self.cullEnabled = description.cullMode != 0
  if description.cullMode != 0:
    self.glCullFace = if description.cullMode == 2: 0x405'u32 elif description.cullMode == 1: 0x404'u32 else: 0'u32
  self.depthBias = description.depthBias
  self.slopeScaledDepthBias = description.slopeScaledDepthBias
  if not context.rasterizerStateSet:
    bindRasterizerState(self, context, true)
    context.rasterizerState = description
    context.rasterizerStateSet = true

proc bindRasterizerState(self: MceRasterizerStateOGL, context: var MceRenderContext, force: bool) {.impl: "mce_bindRasterizerStateV2".} =
  if context.rasterizerState.cullMode != self.description.cullMode or force:
    if not self.cullEnabled:
      glDisable(0xb44)
    else:
      glEnable(0xb44)
      glCullFace(self.glCullFace)
    context.rasterizerState.cullMode = self.description.cullMode
  if context.rasterizerState.scissorEnabled != self.description.scissorEnabled or force:
    if not self.scissorEnabled:
      glDisable(0xc11)
    else:
      glEnable(0xc11)
    context.rasterizerState.scissorEnabled = self.description.scissorEnabled
  if fne(context.rasterizerState.depthBias, self.description.depthBias) or
      fne(context.rasterizerState.slopeScaledDepthBias, self.description.slopeScaledDepthBias) or force:
    if feq(self.depthBias, 0.0'f32) and feq(self.slopeScaledDepthBias, 0.0'f32):
      glDisable(0x8037)
    else:
      glEnable(0x8037)
    glPolygonOffset(self.slopeScaledDepthBias, self.depthBias)
    context.rasterizerState.depthBias = self.description.depthBias
    context.rasterizerState.slopeScaledDepthBias = self.description.slopeScaledDepthBias
  bindRasterizerState(MceRasterizerStateBase(self), context)

proc setScissorRect(self: var MceRasterizerStateOGL, context: var MceRenderContext, x: float32, y: float32, width: float32, height: float32) {.impl: "mce_setScissorRectV2".} =
  if self.scissorEnabled:
    let size = getRenderTargetSize(MceRenderContextBase(context))
    glScissor(cvttss2si32(x * size.x), cvttss2si32(y * size.y), cvttss2si32(width * size.x),
      cvttss2si32(height * size.y))

proc construct(self: var MceRenderContextOGL) {.impl: "mce_constructV57".} =
  construct(MceRenderContextBase(self))
  self.lastProgram = 0
  self.activeTexture = 0
  self.boundBuffers = [0'u32, 0]
  for entry in self.samplerCache.mitems:
    entry.unk0 = 0
    entry.unk4 = true
    entry.dirty = true
  self.lockBuffer = @[]
  self.defaultFrameBuffer = 0
  self.unk170 = 0
  self.indexStride = 0

proc destruct(self: var MceRenderContextOGL) {.impl: "mce_destructV52".} =
  self.lockBuffer = @[]
  destruct(MceRenderContextBase(self))

proc clearContextState(self: var MceRenderContextOGL) {.impl: "mce_clearContextStateV2".} =
  self.activeTexture = 0
  self.boundBuffers = [0'u32, 0]
  clearContextState(MceRenderContextBase(self))

proc lostContext(self: var MceRenderContextOGL) {.impl: "mce_lostContextV2".} =
  self.activeTexture = 0
  self.boundBuffers = [0'u32, 0]
  clearContextState(MceRenderContextBase(self))
  lostContext(MceRenderContextBase(self))

proc draw(self: var MceRenderContextOGL, mode: McePrimitiveMode, first: uint32, count: uint32) {.impl: "mce_drawV2".} =
  glDrawArrays(glPrimitiveMode(mode), cast[int32](first), cast[int32](count))

proc drawIndexed(self: var MceRenderContextOGL, mode: McePrimitiveMode, count: uint32, first: uint32) {.impl: "mce_drawIndexedV2".} =
  const indexTypes = [0'u32, 0x1401, 0x1403, 0, 0x1405]
  glDrawElements(glPrimitiveMode(mode), cast[int32](count), indexTypes[int(self.indexStride)],
    cast[pointer](uint(self.indexStride * first)))

proc drawInstanced(self: var MceRenderContextOGL, mode: McePrimitiveMode, a1: uint32, a2: uint32, a3: uint32) {.impl: "mce_drawInstancedV2".} = discard

proc drawIndexedInstanced(self: var MceRenderContextOGL, mode: McePrimitiveMode, a1: uint32, a2: uint32, a3: uint32) {.impl: "mce_drawIndexedInstancedV2".} = discard

proc setDepthRange(self: var MceRenderContextOGL, near: float32, far: float32) {.impl: "mce_setDepthRangeV2".} =
  glDepthRangef(near, far)
  self.depthRangeNear = near
  self.depthRangeFar = far

proc setViewport(self: var MceRenderContextOGL, width: uint32, height: uint32, near: float32, far: float32) {.impl: "mce_setViewportV2".} =
  glViewport(0, 0, cast[int32](width), cast[int32](height))
  glDepthRangef(near, far)
  self.depthRangeNear = near
  self.depthRangeFar = far

proc clearColorBuffer(self: var MceRenderContextOGL, color: Color) {.impl: "mce_clearColorBufferV2".} =
  if self.currentFrameBuffer == nil:
    if self.rasterizerState.scissorEnabled:
      glDisable(0xc11)
      self.rasterizerState.scissorEnabled = false
    glColorMask(true, true, true, true)
    self.blendState.colorWriteMask = 0xf
    glClearColor(color.r, color.g, color.b, color.a)
    glClear(0x4000)
  else:
    clearColorAttachment(self.currentFrameBuffer[], color)

proc clearStencilBuffer(self: var MceRenderContextOGL) {.impl: "mce_clearStencilBufferV2".} =
  if self.currentFrameBuffer == nil:
    glStencilMask(0xffffffff'u32)
    self.depthStencilState.stencilWriteMask = 0xffffffff'u32
    glClear(0x400)
  else:
    clearStencilAttachment(self.currentFrameBuffer[])

proc clearDepthStencilBuffer(self: var MceRenderContextOGL) {.impl: "mce_clearDepthStencilBufferV2".} =
  if self.currentFrameBuffer == nil:
    glClearDepthf(1.0'f32)
    glDepthMask(true)
    glStencilMask(0xffffffff'u32)
    self.depthStencilState.depthWriteMask = 1
    self.depthStencilState.stencilWriteMask = 0xffffffff'u32
    glClear(0x500)
  else:
    clearDepthStencilAttachment(self.currentFrameBuffer[])

proc setRenderTarget(self: var MceRenderContextOGL) {.impl: "mce_setRenderTargetV2".} =
  glBindFramebuffer(0x8d40, self.defaultFrameBuffer)
  setRenderTarget(MceRenderContextBase(self))

proc flush(self: var MceRenderContextOGL) {.impl: "mce_flushV2".} =
  glFlush()

proc swapBuffers(self: var MceRenderContextOGL) {.impl: "mce_swapBuffersV2".} = discard

proc unbindAllTextures(self: var MceRenderContextOGL) {.impl: "mce_unbindAllTexturesV2".} =
  for unit in 0 ..< 8:
    if self.activeTexture != 0x84c0'u32 + uint32(unit):
      glActiveTexture(0x84c0'u32 + uint32(unit))
      self.activeTexture = 0x84c0'u32 + uint32(unit)
    glBindTexture(0xde1, 0)
    self.boundTextures[unit] = nil
  unbindAllTextures(MceRenderContextBase(self))

proc discardBackbuffer(self: var MceRenderContextOGL) {.impl: "mce_discardBackbufferV2".} = discard

proc getDepthRange(self: MceRenderContextOGL): Vec2 {.impl: "mce_getDepthRangeV2".} =
  Vec2(x: self.depthRangeNear, y: self.depthRangeFar)

proc captureScreenAsRGB(self: var MceRenderContextOGL, pixels: var seq[uint8], width: var int32, height: var int32): bool {.impl: "mce_captureScreenAsRGBV2".} =
  var viewport: array[4, int32]
  glGetIntegerv(0xba2, addr viewport[0])
  let w = viewport[2]
  let h = viewport[3]
  if w <= 0 or h <= 0:
    return false
  let total = w *% h
  pixels.setLen(int(total *% 4))
  glPixelStorei(0xd05, 1)
  glReadPixels(0, 0, w, h, 0x1908, 0x1401, if pixels.len == 0: nil else: addr pixels[0])
  var rgb = newSeq[uint8](int(total *% 3))
  for i in 0 ..< int(total):
    rgb[i * 3] = pixels[i * 4]
    rgb[i * 3 + 1] = pixels[i * 4 + 1]
    rgb[i * 3 + 2] = pixels[i * 4 + 2]
  let rowSize = int(w) * 3
  pixels.setLen(rowSize * int(h))
  pixels = rgb
  var row = newString(rowSize)
  if h > 1:
    var y = 0
    while true:
      let top = y * rowSize
      let bottom = (int(h) - 1 - y) * rowSize
      copyMem(addr row[0], addr pixels[top], rowSize)
      copyMem(addr pixels[top], addr pixels[bottom], rowSize)
      copyMem(addr pixels[bottom], addr row[0], rowSize)
      inc y
      if not (y < int(h) div 2):
        break
  width = w
  height = h
  true

proc createDevice(self: var MceRenderDeviceOGL, context: var MceRenderContext) {.impl: "mce_createDeviceV3".} =
  createDevice(MceRenderDeviceBase(self), context)

proc getMultisampleQualityLevels(self: MceRenderDeviceOGL, format: MceTextureFormat, levels: var seq[MceSampleDescription]) {.impl: "mce_getMultisampleQualityLevelsV3".} =
  if checkFeatureSupport(self.featureSupport, MceRenderFeature(1)):
    var maxSamples: int32 = 0
    glGetIntegerv(0x8d57, addr maxSamples)
    var count = cast[uint32](maxSamples)
    let magnitude = if maxSamples > 0: count else: 0'u32 - count
    if ((magnitude - 1'u32) and magnitude) != 0:
      var last = 0'u32
      if count != 0:
        while true:
          last = count
          count = ((0'u32 - last) and last) xor last
          if ((0'u32 - last) and last) == last:
            break
      count = last
    var samples = cast[int32](count)
    if samples > 0:
      while true:
        levels.add MceSampleDescription(count: samples, quality: 0)
        let more = 1 < samples
        samples = samples div 2
        if not more:
          break
    var first = 0
    var last = levels.len - 1
    while first < last:
      swap(levels[first], levels[last])
      inc first
      dec last

proc checkFeatureSupport(self: MceRenderDeviceOGL, feature: MceRenderFeature): bool {.impl: "mce_checkFeatureSupportV4".} =
  checkFeatureSupport(self.featureSupport, feature)

proc getMaxVertexCount(self: var MceRenderDeviceOGL): uint32 {.impl: "mce_getMaxVertexCountV4".} =
  getMaxVertexCount(self.featureSupport)

proc syncUniform(self: MceShaderConstantOGL, location: int32) {.impl: "mce_syncUniformV12".} =
  self.dirty = false

proc construct(self: MceShaderOGL, vertexProgram: MceShaderProgram, fragmentProgram: MceShaderProgram, geometryProgram: MceShaderProgram) {.impl: "mce_constructV58".} =
  construct(MceShaderBase(self), vertexProgram, fragmentProgram, geometryProgram)
  self.glProgram = 0
  self.uniforms = @[]
  self.unk24 = @[]
  self.unk30 = 0
  let halfFloat = uint32(MceRenderDevice.instance[].checkFeatureSupport(MceRenderFeature(8)))
  self.vertexFieldFormats = [(halfFloat * 5 + 0x1406, halfFloat + 3, false), (0x1401'u32, 4'u32, true),
    (0x1400'u32, 4'u32, false), (0x1403'u32, 2'u32, true), (0x1403'u32, 2'u32, true), (0x1403'u32, 2'u32, true)]
  createAndAttachPrograms(self)
  linkShader(self)
  reflectShaderUniforms(self)
  refelectShaderAttributes(self)

proc createAndAttachPrograms(self: MceShaderOGL) {.impl: "mce_createAndAttachPrograms".} =
  self.glProgram = glCreateProgram()
  glAttachShader(self.glProgram, self.vertexProgram.glShader)
  glAttachShader(self.glProgram, self.fragmentProgram.glShader)
  if self.geometryProgram.isValid():
    glAttachShader(self.glProgram, self.geometryProgram.glShader)

proc linkShader(self: MceShaderOGL) {.impl: "mce_linkShader".} =
  var status: int32
  glLinkProgram(self.glProgram)
  glGetProgramiv(self.glProgram, 0x8b82, addr status)
  if status == 0:
    var length: int32
    var written: int32
    glGetProgramiv(self.glProgram, 0x8b84, addr length)
    if length > 1:
      var log = newString(length)
      glGetProgramInfoLog(self.glProgram, length, addr written, addr log[0])
    glDeleteProgram(self.glProgram)
    self.glProgram = 0
  self.unk10 = 1

proc reflectShader(self: MceShaderOGL) {.impl: "mce_reflectShader".} =
  reflectShaderUniforms(self)
  refelectShaderAttributes(self)

proc destruct(self: MceShaderOGL) {.impl: "mce_destructV53".} =
  deleteShader(self)
  self.unk24 = @[]
  self.uniforms = @[]
  destruct(MceShaderBase(self))

proc deleteShader(self: MceShaderOGL) {.impl: "mce_deleteShader".} =
  glDeleteProgram(self.glProgram)
  self.glProgram = 0

proc finalizeShaderUniforms(self: MceShaderOGL) {.impl: "mce_finalizeShaderUniformsV2".} =
  for uniform in self.uniforms.mitems:
    if ord(uniform.primitiveType) < 0xc and uniform.container != nil:
      uniform.constant = uniform.container[].getUnspecializedShaderConstant(uniform.name)

proc bindShader(self: MceShaderOGL, context: var MceRenderContext, format: MceVertexFormat, data: pointer, a3: uint32) {.impl: "mce_bindShaderV2".} =
  let same = context.lastProgram == self.glProgram
  if not same:
    glUseProgram(self.glProgram)
    context.lastProgram = self.glProgram
  self.bindVertexPointers(format, data)
  var i = 0
  while i < self.unk24.len:
    if self.unk24[i].used:
      doAssert i < 8
      if not same or context.samplerCache[i].unk4:
        glUniform1i(self.unk24[i].location, cast[int32](context.samplerCache[i].unk0))
        context.samplerCache[i].unk4 = false
    inc i
  for uniform in self.uniforms:
    `bind`(uniform, not same)

proc bindVertexPointers(self: MceShaderOGL, format: MceVertexFormat, data: pointer) {.impl: "mce_bindVertexPointers".} =
  let attributes = getAttributeList(MceRenderDeviceBase(MceRenderDevice.instance[]), self.unk0)
  for attribute in attributes[]:
    let field = uint32(int32(attribute.getVertexField())) and 0xff
    discard format.hasField(MceVertexField(int32(field)))
    let layout = self.vertexFieldFormats[int(field)]
    let location = attribute.getLocation()
    let stride = format.getVertexSize()
    let offset = format.getFieldOffset(MceVertexField(int32(field)), data)
    glVertexAttribPointer(location, cast[int32](layout.count), layout.glType, layout.normalized, int32(stride), offset)

proc compileAndLinkShader(self: MceShaderOGL) {.impl: "mce_compileAndLinkShaderV2".} = discard

proc freeCompilerResources(T: typedesc[MceShaderOGL]) {.impl: "mce_freeCompilerResourcesV2".} =
  glReleaseShaderCompiler()
  discard glGetError()

proc resetLastProgram(T: typedesc[MceShaderOGL]) {.impl: "mce_resetLastProgramV2".} =
  let context = MceRenderContextImmediate.get()
  if context != nil:
    context.lastProgram = 0

proc reflectShaderUniforms(self: MceShaderOGL) {.impl: "mce_reflectShaderUniforms".} =
  let manager = MceGlobalConstantBufferManager.instance
  var activeCount: int32
  glGetProgramiv(self.glProgram, 0x8b86, addr activeCount)
  if activeCount == 0:
    return
  var index: int32 = 0
  while index != activeCount:
    var nameBuffer: array[1024, char]
    var length, size: int32
    var kind: uint32
    glGetActiveUniform(self.glProgram, cast[uint32](index), 0x400, addr length, addr size, addr kind, addr nameBuffer[0])
    let name = $cast[cstring](addr nameBuffer[0])
    let location = glGetUniformLocation(self.glProgram, addr nameBuffer[0])
    inc index
    if location < 0:
      continue
    var primitiveType = sptUnknown
    case kind
    of 0x8b50: primitiveType = sptFloat2
    of 0x8b51: primitiveType = sptFloat3
    of 0x8b52: primitiveType = sptFloat4
    of 0x8b53: primitiveType = sptInt2
    of 0x8b54: primitiveType = sptInt3
    of 0x8b55: primitiveType = sptInt4
    of 0x8b5a: primitiveType = sptMatrix2x2
    of 0x8b5b: primitiveType = sptMatrix3x3
    of 0x8b5c: primitiveType = sptMatrix4x4
    of 0x8b5e:
      if name.len > 8 and name.find("TEXTURE_") >= 0:
        let slot = int(cast[uint32](atoi32(name.substr(8))))
        if self.unk24.len <= slot:
          self.unk24.setLen(slot + 1)
        self.unk24[slot].count = size
        self.unk24[slot].location = location
        self.unk24[slot].name = name
        self.unk24[slot].primitiveType = sptSampler2d
        self.unk24[slot].used = true
      continue
    of 0x1404: primitiveType = sptInt1
    of 0x1406: primitiveType = sptFloat1
    else: discard
    var uniform: MceShaderUniformOGL
    construct(uniform, name, location, size, primitiveType)
    self.uniforms.add uniform
    let meta = findUniformMetaData(MceConstantBufferMetaDataManager.instance[], name)
    let container = findConstantBufferContainer(manager[], getConstantBufferName(meta.unkc[]))
    registerReflectedShaderParameter(container[], meta[])
    self.uniforms[^1].container = container

proc refelectShaderAttributes(self: MceShaderOGL) {.impl: "mce_refelectShaderAttributes".} =
  var attributes: seq[MceAttribute]
  var activeCount: int32
  glGetProgramiv(self.glProgram, 0x8b89, addr activeCount)
  if activeCount != 0:
    var index: int32 = 0
    while index != activeCount:
      var nameBuffer: array[1024, char]
      var length, size: int32
      var kind: uint32
      glGetActiveAttrib(self.glProgram, cast[uint32](index), 0x400, addr length, addr size, addr kind, addr nameBuffer[0])
      let location = glGetAttribLocation(self.glProgram, addr nameBuffer[0])
      inc index
      if location < 0:
        continue
      let name = $cast[cstring](addr nameBuffer[0])
      let field = getAttributeForName(MceShaderBase(self), name, 0)
      var attribute: MceAttribute
      construct(attribute, cast[uint32](location), cast[uint32](size), MceVertexField(int32(field)))
      attributes.add attribute
      glEnableVertexAttribArray(cast[uint32](location))
  self.unk0 = cast[uint32](registerOrGetAttributeListIndex(MceRenderDeviceBase(MceRenderDevice.instance[]), attributes))

proc splitString(T: typedesc[Mce], str: string, delimiter: char): seq[string] {.impl: "mce_splitString".} =
  var start = 0
  while start < str.len:
    let pos = str.find(delimiter, start)
    if pos < 0:
      result.add str.substr(start)
      break
    result.add str.substr(start, pos - 1)
    start = pos + 1

proc construct(self: MceShaderProgramOGL, shaderType: MceShaderType, source: var string, header: string, path: string) {.impl: "mce_constructV59".} =
  construct(MceShaderProgramBase(self), header, path, shaderType)
  self.glShader = 0
  self.uniformNames.clear()
  if source.len == 0 or cast[uint8](int32(shaderType)) >= 2:
    self.valid = false
    return
  var processed = ""
  var at = source.find("#include")
  var start = 0
  if at != -1:
    var previous = 0
    while true:
      let open = source.find('"', at + 7)
      start = open + 1
      let close = source.find('"', start)
      let name = source.substr(start, if close < 0: source.high else: close - 1)
      start = if close < 0: -1 else: source.find('\n', close)
      doAssert previous <= source.len
      processed.add source.substr(previous, previous + at - 1)
      var included = ""
      discard Resource.load(ResourceLocation(path: name), included)
      processed.add included
      processed.add '\n'
      at = if start < 0: -1 else: source.find("#include", start)
      previous = start
      if at == -1:
        break
  doAssert start >= 0 and start <= source.len
  processed.add source.substr(start)
  const shaderKinds = [0x8b31'u32, 0x8b30]
  self.glShader = glCreateShader(shaderKinds[int32(shaderType) and 0xff])
  var sources: array[2, cstring]
  var lengths: array[2, int32]
  var last = 0
  if processed.startsWith("// __multiversion__"):
    let aaShader = desktopTexelAA and (MceRendererSettings.instance.unk31 or
      MceRendererSettings.instance.sampleDescription.count > 1)
    sources[0] = if aaShader or Gl.isOpenGLES3(): cstring("#version 300 es\n") else: cstring("#version 100\n")
    last = 1
  sources[last] = cstring(processed)
  for i in 0 .. last:
    lengths[i] = int32(sources[i].len)
  glShaderSource(self.glShader, int32(last + 1), addr sources[0], addr lengths[0])
  glCompileShader(self.glShader)
  var status: int32
  glGetShaderiv(self.glShader, 0x8b81, addr status)
  if status == 0:
    var length: int32
    glGetShaderiv(self.glShader, 0x8b84, addr length)
    if length > 1:

      var log = newString(length)
      glGetShaderInfoLog(self.glShader, length, addr length, addr log[0])
  self.valid = true

proc destruct(self: MceShaderProgramOGL) {.impl: "mce_destructV54".} =
  deleteShader(self)
  self.uniformNames.clear()

proc deleteShader(self: MceShaderProgramOGL) {.impl: "mce_deleteShaderV2".} =
  glDeleteShader(self.glShader)
  self.glShader = 0

proc getUniformNames(self: MceShaderProgramOGL): SortedSet[string] {.impl: "mce_getUniformNames".} =
  self.uniformNames

proc construct(self: var MceShaderUniformOGL, name: string, location: int32, a2: int32, primitiveType: MceShaderPrimitiveTypes) {.impl: "mce_constructV60".} =
  self.constant = nil
  self.container = nil
  self.location = location
  self.unk4 = a2
  self.name = name
  self.primitiveType = primitiveType

proc `bind`(self: MceShaderUniformOGL, force: bool) {.impl: "mce_bind".} =
  if force or self.constant.isDirty():
    MceShaderConstantOGL(self.constant).syncUniform(self.location)

proc construct(self: var MceTextureOGL) {.impl: "mce_constructV61".} =
  construct(MceTextureBase(self))
  self.unk30 = 0
  self.glTexture = 0
  self.unk38 = 0
  self.unk34 = 0
  self.unk3c = 0

proc construct(self: var MceTextureOGL, other: var MceTextureOGL) {.impl: "mce_constructV62".} =
  construct(MceTextureBase(self), MceTextureBase(other))
  moveTextureHandles(self, other)
  assign(MceTextureBase(self), MceTextureBase(other))

proc assign(self: var MceTextureOGL, other: var MceTextureOGL) {.impl: "mce_assignV2".} =
  moveTextureHandles(self, other)
  assign(MceTextureBase(self), MceTextureBase(other))

proc construct(self: var MceTextureOGL, glTexture: uint32) {.impl: "mce_constructV63".} =
  construct(MceTextureBase(self))
  self.glTexture = glTexture
  self.ownsResource = false
  self.unk34 = 0
  self.unk30 = 0
  self.unk3c = 0
  self.unk38 = 0
  var queried: array[3, int32]
  discard glIsTexture(glTexture)
  glGetTexParameteriv(0xde1, 0x2801, addr queried[0])
  glGetTexParameteriv(0xde1, 0x2800, addr queried[1])
  glGetTexParameteriv(0xde1, 0x2802, addr queried[2])

proc construct(self: var MceTextureOGL, glTexture: uint32, description: MceTextureDescription) {.impl: "mce_constructV64".} =
  construct(MceTextureBase(self))
  self.glTexture = glTexture
  self.ownsResource = false
  self.unk34 = 0
  self.unk30 = 0
  self.unk3c = 0
  self.unk38 = 0
  var queried: array[3, int32]
  discard glIsTexture(glTexture)
  glGetTexParameteriv(0xde1, 0x2801, addr queried[0])
  glGetTexParameteriv(0xde1, 0x2800, addr queried[1])
  glGetTexParameteriv(0xde1, 0x2802, addr queried[2])
  self.description = description

proc destruct(self: var MceTextureOGL) {.impl: "mce_destructV55".} =
  if self.glTexture != 0 and self.ownsResource:
    deleteTexture(self)
  destruct(MceTextureBase(self))

proc deleteTexture(self: var MceTextureOGL) {.impl: "mce_deleteTextureV2".} =
  glDeleteTextures(1, addr self.glTexture)
  self.unk30 = 0
  self.glTexture = 0
  self.unk38 = 0
  self.unk34 = 0
  self.unk3c = 0
  removeIfBound(MceRenderContextImmediate.get()[], MceTextureBase(self))
  deleteTexture(MceTextureBase(self))

proc setFilteringMode(self: MceTextureOGL, context: var MceRenderContext, filtering: MceTextureFiltering) {.impl: "mce_setFilteringMode".} =
  var mode = uint8(int32(filtering) and 0xff)
  if mode == 3 and not MceRendererSettings.instance.unk31:
    mode = if self.description.mipCount < 2: 0'u8 else: 2'u8
  let mipmaps = getDevice(context)[].checkFeatureSupport(MceRenderFeature(3))
  case mode
  of 0:
    glTexParameteri(self.unk30, 0x2801, 0x2600)
    glTexParameteri(self.unk30, 0x2800, 0x2600)
  of 1:
    glTexParameteri(self.unk30, 0x2801, 0x2601)
    glTexParameteri(self.unk30, 0x2800, 0x2601)
  of 2:
    var minFilter = 0x2600'u32
    if mipmaps:
      minFilter = if self.description.mipCount < 2: 0x2600'u32 else: 0x2702'u32
    glTexParameteri(self.unk30, 0x2801, int32(minFilter))
    glTexParameteri(self.unk30, 0x2800, 0x2600)
  of 3:
    var minFilter = 0x2601'u32
    if mipmaps:
      minFilter = if self.description.mipCount < 2: 0x2601'u32 else: 0x2703'u32
    glTexParameteri(self.unk30, 0x2801, int32(minFilter))
    glTexParameteri(self.unk30, 0x2800, 0x2601)
  else:
    discard

proc setWrappingMode(self: MceTextureOGL, wrapping: MceTextureWrapping) {.impl: "mce_setWrappingMode".} =
  case uint8(int32(wrapping) and 0xff)
  of 0:
    glTexParameteri(self.unk30, 0x2802, 0x812f)
    glTexParameteri(self.unk30, 0x2803, 0x812f)
  of 1:
    glTexParameteri(self.unk30, 0x2802, 0x2901)
    glTexParameteri(self.unk30, 0x2803, 0x2901)
  else:
    discard

proc createTexture(self: var MceTextureOGL, context: var MceRenderContext, description: MceTextureDescription) {.impl: "mce_createTextureV2".} =
  createTexture(MceTextureBase(self), context, description)
  glGenTextures(1, addr self.glTexture)
  self.unk34 =
    if not Gl.isOpenGLES3(): MceTextureHelperOGL.getOpenGLInternalTextureFormat(description.format)
    else: MceTextureHelperOGL.getOpenGLSizedInternalFormatFromTextureFormat(description.format)
  self.unk38 = MceTextureHelperOGL.getOpenGLTextureFormatFromTextureFormat(description.format)
  self.unk3c = MceTextureHelperOGL.getOpenGLTextureTypeFromTextureFormat(description.format)
  self.unk30 = MceTextureHelperOGL.getOpenGLTextureTargetFromTextureDescription(description)
  bindTexture(self, context, 0, 0)
  createMipStorage(self, context, nil, description.width, description.height, 0)
  if description.sampleDescription.count == 1:
    setFilteringMode(self, context, MceTextureFiltering(0))
  glTexParameteri(self.unk30, 0x2802, 0x812f)
  glTexParameteri(self.unk30, 0x2803, 0x812f)

proc bindTexture(self: MceTextureOGL, context: var MceRenderContext, unit: uint32, a2: uint32) {.impl: "mce_bindTextureV2".} =
  let this = cast[ptr MceTextureBase](unsafeAddr self)
  if context.boundTextures[unit] != this:
    let slot = unit + 0x84c0'u32
    if context.activeTexture != slot:
      glActiveTexture(slot)
      context.activeTexture = slot
    if context.boundTextures[unit] != this:
      glBindTexture(self.unk30, self.glTexture)
      context.boundTextures[unit] = this
      doAssert unit < 8
      context.samplerCache[unit].unk0 = unit
      context.samplerCache[unit].unk4 = true
      if self.description.sampleDescription.count == 1:
        setFilteringMode(self, context, MceTextureFiltering(int32(context.samplerCache[unit].filtering)))
      case context.samplerCache[unit].wrapping
      of 0:
        glTexParameteri(self.unk30, 0x2802, 0x812f)
        glTexParameteri(self.unk30, 0x2803, 0x812f)
      of 1:
        glTexParameteri(self.unk30, 0x2802, 0x2901)
        glTexParameteri(self.unk30, 0x2803, 0x2901)
      else:
        discard
      context.samplerCache[unit].dirty = true
  bindTexture(MceTextureBase(self), context, unit, unit)

proc createMipStorage(self: var MceTextureOGL, context: var MceRenderContext, data: pointer, width: uint32, height: uint32, mip: uint32) {.impl: "mce_createMipStorage".} =
  if self.unk30 == 0x9100:
    glTexStorage2DMultisample(0x9100, cast[int32](self.description.sampleDescription.count), self.unk34,
      cast[int32](width), cast[int32](height), false)
  elif self.unk30 == 0xde1:
    if getDevice(context)[].checkFeatureSupport(MceRenderFeature(4)):
      if not self.created:
        glTexStorage2D(self.unk30, cast[int32](self.description.mipCount), self.unk34, cast[int32](width),
          cast[int32](height))
      else:
        bindTexture(self, context, 0, 0)
        if self.unk30 == 0xde1:
          glTexSubImage2D(0xde1, cast[int32](mip), 0, 0, cast[int32](width), cast[int32](height), self.unk38,
            self.unk3c, data)
        elif self.unk30 == 0x8c1a:
          glTexSubImage3D(0x8c1a, cast[int32](mip), 0, 0, 0, cast[int32](width), cast[int32](height), 1,
            self.unk38, self.unk3c, data)
    elif getDevice(context)[].checkFeatureSupport(MceRenderFeature(3)):
      glTexParameteri(self.unk30, 0x813d, cast[int32](self.description.mipCount - 1))
      var level = 0'u32
      while level != self.description.mipCount:
        glTexImage2D(self.unk30, cast[int32](level), cast[int32](self.unk34), cast[int32](width shr (level and 31)),
          cast[int32](height shr (level and 31)), 0, self.unk38, self.unk3c, if level == 0: data else: nil)
        inc level
    else:
      glTexImage2D(self.unk30, 0, cast[int32](self.unk34), cast[int32](width), cast[int32](height), 0, self.unk38,
        self.unk3c, data)
  self.created = true

proc unbindTexture(self: MceTextureOGL, context: var MceRenderContext, unit: uint32) {.impl: "mce_unbindTextureV2".} =
  let this = cast[ptr MceTextureBase](unsafeAddr self)
  for i in 0 ..< 8:
    if context.boundTextures[i] == this:
      if context.activeTexture != 0x84c0'u32 + uint32(i):
        glActiveTexture(0x84c0'u32 + uint32(i))
        context.activeTexture = 0x84c0'u32 + uint32(i)
      glBindTexture(self.unk30, 0)
      context.boundTextures[i] = nil
  unbindTexture(MceTextureBase(self), context, unit)

proc subBuffer(self: var MceTextureOGL, context: var MceRenderContext, data: pointer, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32) {.impl: "mce_subBufferV4".} =
  bindTexture(self, context, 0, 0)
  if self.unk30 == 0xde1:
    glTexSubImage2D(0xde1, cast[int32](a6), cast[int32](a2), cast[int32](a3), cast[int32](a4), cast[int32](a5),
      self.unk38, self.unk3c, data)
  elif self.unk30 == 0x8c1a:
    glTexSubImage3D(0x8c1a, cast[int32](a6), cast[int32](a2), cast[int32](a3), 0, cast[int32](a4),
      cast[int32](a5), 1, self.unk38, self.unk3c, data)

proc subBuffer(self: var MceTextureOGL, context: var MceRenderContext, data: pointer) {.impl: "mce_subBufferV5".} =
  let width = self.description.width
  let height = self.description.height
  bindTexture(self, context, 0, 0)
  if self.unk30 == 0xde1:
    glTexSubImage2D(0xde1, 0, 0, 0, cast[int32](width), cast[int32](height), self.unk38, self.unk3c, data)
  elif self.unk30 == 0x8c1a:
    glTexSubImage3D(0x8c1a, 0, 0, 0, 0, cast[int32](width), cast[int32](height), 1, self.unk38, self.unk3c, data)

proc copyTexture(self: var MceTextureOGL, context: var MceRenderContext, source: ptr MceTexture, a2: uint32, a3: uint32, a4: uint32, a5: uint32) {.impl: "mce_copyTextureV2".} = discard

proc lock(self: var MceTextureOGL, context: var MceRenderContext): pointer {.impl: "mce_lock".} =
  context.lockBuffer.setLen(int(getStorageSize(MceImageDescription(self.description))))
  if context.lockBuffer.len == 0: nil else: addr context.lockBuffer[0]

proc unlock(self: var MceTextureOGL, context: var MceRenderContext) {.impl: "mce_unlock".} =
  bindTexture(self, context, 0, 0)
  let data: pointer = if context.lockBuffer.len == 0: nil else: addr context.lockBuffer[0]
  subBuffer(self, context, data)
  context.lockBuffer.setLen(0)

proc getInternalTexture(self: var MceTextureOGL): uint32 {.impl: "mce_getInternalTextureV2".} =
  self.glTexture

proc subBuffer(self: var MceTextureOGL, context: var MceRenderContext, data: pointer, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32, a7: uint32) {.impl: "mce_subBufferV6".} =
  bindTexture(self, context, 0, 0)
  if self.unk30 == 0xde1:
    glTexSubImage2D(0xde1, cast[int32](a6), cast[int32](a2), cast[int32](a3), cast[int32](a4), cast[int32](a5),
      self.unk38, self.unk3c, data)
  elif self.unk30 == 0x8c1a:
    glTexSubImage3D(0x8c1a, cast[int32](a6), cast[int32](a2), cast[int32](a3), cast[int32](a7), cast[int32](a4),
      cast[int32](a5), 1, self.unk38, self.unk3c, data)
  elif self.unk30 == 0x8513:
    let face = MceTextureHelperOGL.getOpenGLCubemapTargetFromArrayIndex(a7)
    glTexSubImage2D(face, cast[int32](a6), cast[int32](a2), cast[int32](a3), cast[int32](a4), cast[int32](a5),
      self.unk38, self.unk3c, data)

proc copyTextureImage(self: var MceTextureOGL, context: var MceRenderContext, source: ptr MceTexture, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32, a7: uint32, a8: uint32, a9: uint32) {.impl: "mce_copyTextureImageV2".} = discard

proc `==`(self: MceSampleDescription, other: MceSampleDescription): bool {.impl: "mce_operatorV4".} =
  self.count == other.count and self.quality == other.quality

proc construct(self: MceMaterialPtr) {.impl: "mce_constructV65".} =
  self.group = nil
  self.name = ""

proc construct(self: MceMaterialPtr, group: MceRenderMaterialGroup, name: string) {.impl: "mce_constructV66".} =
  self.group = group
  self.material = nil
  self.name = name
  group.addRef(self)
  self.material = self.group.getMaterial2(self.name)

proc onGroupReloaded(self: MceMaterialPtr) {.impl: "mce_onGroupReloaded".} =
  self.material = self.group.getMaterial2(self.name)

proc construct(self: MceMaterialPtr, other: MceMaterialPtr) {.impl: "mce_constructV67".} =
  self.group = other.group
  self.material = other.material
  self.name = move(other.name)
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.material = nil
  if self.group != nil:
    self.group.addRef(self)

proc move(self: MceMaterialPtr, other: MceMaterialPtr) {.impl: "mce_move".} =
  self.group = other.group
  self.material = other.material
  self.name = move(other.name)
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.material = nil
  if self.group != nil:
    self.group.addRef(self)

proc assign(self: MceMaterialPtr, other: MceMaterialPtr) {.impl: "mce_assignV3".} =
  self.group = other.group
  self.material = other.material
  self.name = move(other.name)
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.material = nil
  if self.group != nil:
    self.group.addRef(self)

proc destruct(self: MceMaterialPtr) {.impl: "mce_destructV56".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.material = nil

proc deref(self: MceMaterialPtr) {.impl: "mce_deref".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.material = nil

proc getNameW(self: MceMaterialPtr): pointer {.impl: "mce_getNameW".} =
  var index = MceMaterialPtr.wideNames.lowerBound(self.name)
  if index >= MceMaterialPtr.wideNames.len or MceMaterialPtr.wideNames.keyAt(index) != self.name:
    let wide = new seq[int32]
    wide[] = Util.toWideString(self.name)
    MceMaterialPtr.wideNames[self.name] = wide
    index = MceMaterialPtr.wideNames.lowerBound(self.name)
  cast[pointer](MceMaterialPtr.wideNames.valAt(index))

proc construct(self: var MceCamera) {.impl: "mce_constructV68".} =
  construct(self.viewMatrixStack)
  construct(self.worldMatrixStack)
  construct(self.projectionMatrixStack)
  self.worldRight = Vec3()
  self.worldUp = Vec3()
  self.worldForward = Vec3()
  self.worldPosition = Vec3()

proc construct(self: var MceMesh) {.impl: "mce_constructV69".} =
  construct(self.vertexBuffer)
  construct(self.indexBuffer)
  construct(self.vertexFormat)
  self.indexBufferUsageMode = MceIndexBufferUsageMode(0)
  self.indexCount = 0
  self.rawData = nil
  self.indexSize = 0
  self.vertexCount = 0
  self.primitiveMode = primNone

proc construct(self: var MceMesh, format: MceVertexFormat, vertexCount: uint32, indexCount: uint32, indexSize: uint8, mode: McePrimitiveMode, data: ptr uint8, temporary: bool) {.impl: "mce_constructV70".} =
  construct(self.vertexBuffer)
  construct(self.indexBuffer)
  self.vertexFormat = format
  self.indexCount = indexCount
  self.vertexCount = vertexCount
  self.indexSize = uint32(indexSize)
  self.primitiveMode = mode
  self.indexBufferUsageMode = MceIndexBufferUsageMode(0)
  if not temporary:
    self.rawData = nil
    let context = MceRenderContextImmediate.get()
    if context == nil or not self.loadRawData(context[], data):
      self.reset()
  else:
    self.rawData = data

proc loadRawData(self: var MceMesh, context: var MceRenderContext, data: ptr uint8): bool {.impl: "mce_loadRawData".} =
  if data == nil or self.vertexCount < 3 or self.primitiveMode == primNone:
    return false
  if not self.vertexFormat.isValid():
    return false
  let vertexSize = uint32(self.vertexFormat.getVertexSize())
  createVertexBuffer(self.vertexBuffer, context, vertexSize, data, self.vertexCount)
  if self.indexCount != 0:
    let indices = cast[pointer](cast[uint](data) + uint(vertexSize * self.vertexCount))
    createIndexBuffer(self.indexBuffer, context, self.indexSize, indices, self.indexCount)
  true

proc reset(self: var MceMesh) {.impl: "mce_reset".} =
  releaseBuffer(self.vertexBuffer)
  releaseBuffer(self.indexBuffer)
  self.vertexCount = 0
  self.indexCount = 0
  self.indexSize = 0
  self.primitiveMode = primNone
  self.vertexFormat = MceVertexFormat.EMPTY
  self.rawData = nil
  self.indexBufferUsageMode = MceIndexBufferUsageMode(0)

proc construct(self: var MceMesh, other: var MceMesh) {.impl: "mce_constructV71".} =
  construct(self.vertexBuffer)
  construct(self.indexBuffer)
  construct(self.vertexFormat)
  self.move(other)

proc move(self: var MceMesh, other: var MceMesh) {.impl: "mce_moveV2".} =
  assign(self.vertexBuffer, other.vertexBuffer)
  assign(self.indexBuffer, other.indexBuffer)
  self.vertexCount = other.vertexCount
  self.indexCount = other.indexCount
  self.primitiveMode = other.primitiveMode
  self.indexSize = other.indexSize
  self.vertexFormat = other.vertexFormat
  self.rawData = other.rawData
  other.indexCount = 0
  other.vertexCount = 0
  other.vertexFormat = MceVertexFormat.EMPTY
  self.indexBufferUsageMode = other.indexBufferUsageMode

proc hasIndices(self: MceMesh): bool {.impl: "mce_hasIndices".} =
  self.indexCount != 0

proc destruct(self: var MceMesh) {.impl: "mce_destructV57".} =
  self.reset()
  destruct(self.indexBuffer)
  destruct(self.vertexBuffer)

proc setIndexBufferUsageMode(self: var MceMesh, mode: MceIndexBufferUsageMode) {.impl: "mce_setIndexBufferUsageMode".} =
  self.indexBufferUsageMode = mode

proc getMeshSize(self: MceMesh): uint32 {.impl: "mce_getMeshSize".} =
  getInternalBufferSize(self.vertexBuffer) + getInternalBufferSize(self.indexBuffer)

proc assign(self: var MceMesh, other: var MceMesh) {.impl: "mce_assignV4".} =
  self.move(other)

proc isValid(self: MceMesh): bool {.impl: "mce_isValidV2".} =
  if (not isValid(self.vertexBuffer) or self.vertexCount == 0) and self.rawData == nil:
    return false
  self.vertexFormat.isValid()

proc loadIndexBuffer(self: var MceMesh, indexSize: uint32, data: pointer, count: uint32) {.impl: "mce_loadIndexBuffer".} =
  let context = MceRenderContextImmediate.get()
  if count != 0 and context != nil:
    if not isValid(self.indexBuffer):
      createDynamicIndexBuffer(self.indexBuffer, context[], indexSize, count)
      updateBuffer(self.indexBuffer, context[], indexSize, data, count)
    else:
      recreateBuffer(self.indexBuffer, context[], indexSize, data, count)
  self.indexCount = count
  self.indexSize = indexSize

proc releaseIndexBuffer(self: var MceMesh) {.impl: "mce_releaseIndexBuffer".} =
  releaseBuffer(self.indexBuffer)
  self.indexCount = 0

proc render(self: MceMesh, material: MceMaterialPtr, first: uint32, count: uint32) {.impl: "mce_renderV3".} =
  let manager = MceGlobalConstantBufferManager.instance
  let context = MceRenderContextImmediate.get()
  var data = self.rawData
  if (not isValid(self.vertexBuffer) or self.vertexCount == 0) and self.rawData == nil:
    return
  if not self.vertexFormat.isValid():
    return
  if self.rawData == nil:
    bindBuffer(self.vertexBuffer, context[])
  else:
    if not isValid(context.immediateBuffer):
      createDynamicBuffer(context.immediateBuffer, context[], 1, nil, 0x100000, bufVertex)
    let stride = uint32(self.vertexFormat.getVertexSize())
    updateBuffer(context.immediateBuffer, context[], stride, data, if count == 0: self.vertexCount else: count)
  refreshWorldConstants(manager[], context[])
  material.material.useWith(context[], self.vertexFormat, data)
  validateVertexFormat(MceShaderBase(material.material.shader), self.vertexFormat)
  let instances = cast[uint32](MceRendererSettings.instance.unk34)
  var total = count
  var bound = false
  if self.indexCount == 0 or int32(self.indexBufferUsageMode) != 0:
    if self.primitiveMode != primQuadList:
      if total == 0:
        total = self.vertexCount
      if instances < 2:
        draw(context[], self.primitiveMode, first, total)
      else:
        drawInstanced(context[], self.primitiveMode, instances, first, total)
      return
  if self.indexCount != 0 and int32(self.indexBufferUsageMode) == 0 and self.rawData == nil:
    bindBuffer(self.indexBuffer, context[])
    bound = true
  if not bound and self.primitiveMode == primQuadList:
    let quads = MceQuadIndexBuffer.getInstance(context[], self.vertexCount)
    bindBuffer(quads[], context[])
    if total == 0:
      total = (self.vertexCount shr 2) * 6
  if total == 0:
    total = self.indexCount
  if instances < 2:
    drawIndexed(context[], self.primitiveMode, total, first)
  else:
    drawIndexedInstanced(context[], self.primitiveMode, total, instances, first)

proc isTemporary(self: MceMesh): bool {.impl: "mce_isTemporary".} =
  self.rawData != nil

proc render(self: MceMesh, material: MceMaterialPtr, texture0: MceTexturePtr, first: uint32, count: uint32) {.impl: "mce_renderV4".} =
  let context = MceRenderContextImmediate.get()
  setDimensionsFrom(context[], texture0)
  bindTexture(deref(texture0)[], context[], 0, 2)
  self.render(material, first, count)

proc render(self: MceMesh, material: MceMaterialPtr, texture0: MceTexturePtr, texture1: MceTexturePtr, first: uint32, count: uint32) {.impl: "mce_renderV5".} =
  let context = MceRenderContextImmediate.get()
  setDimensionsFrom(context[], texture0)
  bindTexture(deref(texture0)[], context[], 0, 2)
  bindTexture(deref(texture1)[], context[], 1, 2)
  self.render(material, first, count)

proc render(self: MceMesh, material: MceMaterialPtr, texture0: MceTexturePtr, texture1: MceTexturePtr, texture2: MceTexturePtr, first: uint32, count: uint32) {.impl: "mce_renderV6".} =
  let context = MceRenderContextImmediate.get()
  setDimensionsFrom(context[], texture0)
  bindTexture(deref(texture0)[], context[], 0, 2)
  bindTexture(deref(texture1)[], context[], 1, 2)
  bindTexture(deref(texture2)[], context[], 2, 2)
  self.render(material, first, count)

proc clearGlobalBuffers(T: typedesc[MceMesh]) {.impl: "mce_clearGlobalBuffers".} =
  let context = MceRenderContextImmediate.get()
  if context != nil:
    releaseBuffer(context.immediateBuffer)

proc InitBindings(T: typedesc[McePlatformOGL]): bool {.impl: "mce_InitBindings".} =
  gladLoadGles2Loader(mceGlProcLoader) == 0

proc onAppSuspended(self: MceQuadIndexBuffer) {.impl: "mce_onAppSuspendedV3".} =
  self.capacity = 1
  if isValid(self.buffer):
    releaseBuffer(self.buffer)

proc onAppTerminated(self: MceQuadIndexBuffer) {.impl: "mce_onAppTerminated".} =
  self.onAppSuspended()

proc getGlobalQuadBuffer(self: MceQuadIndexBuffer, context: var MceRenderContext, quadCount: uint32): ptr MceBuffer {.impl: "mce_getGlobalQuadBuffer".} =
  if self.capacity < quadCount:
    var capacity = self.capacity
    var previous = capacity
    while true:
      previous = capacity
      capacity = previous * 2
      if capacity >= quadCount:
        break
    self.capacity = capacity
    self.indexSize = if capacity > 0xffff'u32: 4'u8 else: 2'u8
    let quads = previous shr 1
    if capacity < 0x10000'u32:
      var data = newSeq[uint16](int(quads) * 6)
      if capacity != 0:
        var v = 4'u16
        var at = 0
        while true:
          data[at] = v - 3
          data[at + 1] = v - 2
          data[at + 2] = v - 4
          data[at + 3] = v - 4
          data[at + 4] = v - 2
          data[at + 5] = v - 1
          let last = uint32(v)
          v += 4
          at += 6
          if not (last < capacity):
            break
      let count = uint32(data.len)
      createDynamicIndexBuffer(self.buffer, context, uint32(self.indexSize), count)
      updateBuffer(self.buffer, context, uint32(self.indexSize), if data.len != 0: addr data[0] else: nil, count)
    else:
      var data = newSeq[uint32](int(quads) * 6)
      var v = 0'u32
      var at = 0
      while true:
        data[at] = v + 1
        data[at + 1] = v + 2
        data[at + 2] = v
        data[at + 3] = v
        data[at + 4] = v + 2
        data[at + 5] = v + 3
        v += 4
        at += 6
        if not (v < capacity):
          break
      let count = uint32(data.len)
      createDynamicIndexBuffer(self.buffer, context, uint32(self.indexSize), count)
      updateBuffer(self.buffer, context, uint32(self.indexSize), if data.len != 0: addr data[0] else: nil, count)
  addr self.buffer

proc getInstance(T: typedesc[MceQuadIndexBuffer], context: var MceRenderContext, quadCount: uint32): ptr MceBuffer {.impl: "mce_getInstanceV2".} =
  if MceQuadIndexBuffer.instance == nil:
    let created = MceQuadIndexBuffer()
    construct(AppPlatformListener(created))
    construct(created.buffer)
    created.capacity = 1
    MceQuadIndexBuffer.instance = created
  MceQuadIndexBuffer.instance.getGlobalQuadBuffer(context, quadCount)

proc destroyInstance(T: typedesc[MceQuadIndexBuffer]) {.impl: "mce_destroyInstanceV2".} =
  let old = MceQuadIndexBuffer.instance
  MceQuadIndexBuffer.instance = nil
  if old != nil:
    old.destruct()

proc destruct(self: MceQuadIndexBuffer) {.impl: "mce_destructV58".} =
  destruct(self.buffer)
  AppPlatformListener_destruct(self)

proc construct(self: var MceRendererSettings) {.impl: "mce_constructV72".} =
  self.unk0 = 2
  self.format = MceTextureFormat(0x57)
  self.unk8 = true
  self.sampleDescription = MceSampleDescription(count: 1, quality: 0)
  self.unk14 = 0
  self.unk18 = 0
  self.unk1c = 0
  self.unk20 = 0
  self.unk24 = 1.0
  self.unk28 = 1.0
  self.unk2c = -1.0
  self.unk30 = true
  self.unk31 = false
  self.unk34 = 1

proc initContext(T: typedesc[MceRenderMaterial]) {.impl: "mce_initContext".} = discard

proc construct(self: MceRenderMaterial) {.impl: "mce_constructV73".} =
  self.defines.clear()
  self.stateMask = 0
  self.unk1c = ""
  self.unk20 = ""
  self.unk24 = ""
  self.depthBias = 0
  self.slopeScaledDepthBias = 0
  self.shader = nil
  construct(self.blendState.description)
  self.blendState.blendEnabled = false
  self.blendState.colorMask = [true, true, true, true]
  self.blendState.glBlendSource = 0
  self.blendState.glBlendDestination = 0
  self.blendState.glAlphaSource = 0
  self.blendState.glAlphaDestination = 0
  construct(self.blendStateDescription)
  construct(MceDepthStencilStateOGL(self.depthStencilState))
  construct(self.depthStencilStateDescription)
  for sampler in self.samplerStates.mitems:
    construct(MceSamplerStateOGL(sampler))
  for description in self.samplerStateDescriptions.mitems:
    construct(description)
  construct(self.rasterizerState)
  construct(self.rasterizerStateDescription)

proc appendHLSL(T: typedesc[Mce], path: var string) {.impl: "mce_appendHLSL".} =
  if path.len == 0:
    return
  if path.find("/dx11") == -1:
    let slash = path.rfind('/')
    doAssert slash >= 0
    path.insert("/dx11", slash)
  if not Util.endsWith(path, ".hlsl"):
    path.add ".hlsl"

proc construct(self: MceRenderMaterial, json: JsonValue, parent: MceRenderMaterial) {.impl: "mce_constructV74".} =
  self.defines = parent.defines
  self.stateMask = parent.stateMask
  self.unk1c = parent.unk1c
  self.unk20 = parent.unk20
  self.unk24 = parent.unk24
  self.depthBias = parent.depthBias
  self.slopeScaledDepthBias = parent.slopeScaledDepthBias
  self.shader = parent.shader
  self.blendState = parent.blendState
  self.blendStateDescription = parent.blendStateDescription
  self.depthStencilState = parent.depthStencilState
  self.depthStencilStateDescription = parent.depthStencilStateDescription
  self.samplerStates = parent.samplerStates
  self.samplerStateDescriptions = parent.samplerStateDescriptions
  self.rasterizerState = parent.rasterizerState
  self.rasterizerStateDescription = parent.rasterizerStateDescription
  for state in json.get("states", jsonNull()):
    let code = self.parseStateName(state.asString())
    if int32(code) != 0:
      self.stateMask = self.stateMask or (1'u32 shl (uint32(int32(code)) and 0x1f))
  parseDepthFunc(json, "depthFunc", self.depthStencilStateDescription.depthFunc)
  let hasBlendSrc = parseBlendFunc(json, "blendSrc", self.blendStateDescription.blendSource)
  let hasBlendDst = parseBlendFunc(json, "blendDst", self.blendStateDescription.blendDestination)
  let hasAlphaSrc = parseBlendFunc(json, "alphaSrc", self.blendStateDescription.alphaSource)
  let hasAlphaDst = parseBlendFunc(json, "alphaDst", self.blendStateDescription.alphaDestination)
  if not hasAlphaSrc and hasBlendSrc:
    self.blendStateDescription.alphaSource = self.blendStateDescription.blendSource
  if not hasAlphaDst and hasBlendDst:
    self.blendStateDescription.alphaDestination = self.blendStateDescription.blendDestination
  parseStencilFace(json, "frontFace", self.depthStencilStateDescription.frontFace)
  parseStencilFace(json, "backFace", self.depthStencilStateDescription.backFace)
  for sampler in json.get("samplerStates", jsonNull()):
    let indexJson = sampler.get("samplerIndex", jsonNull())
    if not indexJson.isNull():
      let index = indexJson.asUInt()
      if index < 8:
        let filter = sampler.get("textureFilter", jsonNull())
        if not filter.isNull():
          self.samplerStateDescriptions[index].filtering = textureFilterValue(filter.asString())
        let wrap = sampler.get("textureWrap", jsonNull())
        if not wrap.isNull():
          self.samplerStateDescriptions[index].wrapping = textureWrapValue(wrap.asString())
  let override = json.get("stencilRefOverride", jsonNull())
  if not override.isNull():
    self.depthStencilStateDescription.useStencilRefOverride = override.asBool()
  let stencilRef = json.get("stencilRef", jsonNull())
  if not stencilRef.isNull():
    let value = uint8(stencilRef.asUInt() and 0xff)
    self.depthStencilStateDescription.stencilRef = value
    self.depthStencilStateDescription.stencilRefOverride = value
    self.depthStencilStateDescription.useStencilRefOverride = true
  let readMask = json.get("stencilReadMask", jsonNull())
  if not readMask.isNull():
    self.depthStencilStateDescription.stencilReadMask = readMask.asUInt()
  let writeMask = json.get("stencilWriteMask", jsonNull())
  if not writeMask.isNull():
    self.depthStencilStateDescription.stencilWriteMask = writeMask.asUInt()
  let depthBias = json.get("depthBias", jsonNull())
  if not depthBias.isNull():
    self.depthBias = -depthBias.asFloat()
  let slopeBias = json.get("slopeScaledDepthBias", jsonNull())
  if not slopeBias.isNull():
    self.slopeScaledDepthBias = -slopeBias.asFloat()
  let depthBiasOgl = json.get("depthBiasOGL", jsonNull())
  if not depthBiasOgl.isNull():
    self.depthBias = -depthBiasOgl.asFloat()
  let slopeBiasOgl = json.get("slopeScaledDepthBiasOGL", jsonNull())
  if not slopeBiasOgl.isNull():
    self.slopeScaledDepthBias = -slopeBiasOgl.asFloat()
  let vertexShader = json.get("vertexShader", jsonNull())
  if not vertexShader.isNull():
    self.unk1c = vertexShader.asString()
  let fragmentShader = json.get("fragmentShader", jsonNull())
  if not fragmentShader.isNull():
    self.unk20 = fragmentShader.asString()
  let geometryShader = json.get("geometryShader", jsonNull())
  let vrGeometryShader = json.get("vrGeometryShader", jsonNull())
  if not vrGeometryShader.isNull() and MceGlobalConstantBufferManager.instance[].isHolographic():
    self.unk24 = vrGeometryShader.asString()
  elif not geometryShader.isNull():
    self.unk24 = geometryShader.asString()
  let header = self.buildHeader(json)
  if self.unk1c.len != 0 and self.unk20.len != 0:
    self.shader = MceShaderGroup.getInstance().loadShader(header, self.unk1c, self.unk20, self.unk24)
  let mask = self.stateMask
  self.depthStencilStateDescription.depthTestEnabled = ((mask shr 1) and 1) == 0
  self.depthStencilStateDescription.depthWriteMask = uint8(((mask shr 6) and 1) xor 1)
  self.depthStencilStateDescription.stencilTestEnabled = ((mask shr 9) and 1) != 0
  if (mask and 0x10) == 0:
    self.blendStateDescription.colorWriteMask = uint8(((mask and 0xff) shr 2) and 8) xor 0xf
  else:
    self.blendStateDescription.colorWriteMask = 0
  self.blendStateDescription.blendEnabled = ((mask shr 2) and 1) != 0
  var alphaToCoverage = false
  if (mask and 0x400) != 0:
    alphaToCoverage = MceRenderDevice.instance[].checkFeatureSupport(MceRenderFeature(2))
  self.blendStateDescription.alphaToCoverage = alphaToCoverage
  if (self.stateMask and 8) == 0:
    self.rasterizerStateDescription.cullMode = (if (self.stateMask and 0x100) == 0: 2 else: 1)
  else:
    self.rasterizerStateDescription.cullMode = 0
  self.rasterizerStateDescription.depthBias = self.depthBias
  self.rasterizerStateDescription.slopeScaledDepthBias = self.slopeScaledDepthBias
  createBlendState(self.blendState, MceRenderContextImmediate.get()[], self.blendStateDescription)
  createDepthState(self.depthStencilState, MceRenderContextImmediate.get()[], self.depthStencilStateDescription)
  createRasterizerStateDescription(self.rasterizerState, MceRenderContextImmediate.get()[], self.rasterizerStateDescription)
  if self.blendStateDescription.alphaToCoverage:
    self.defines.incl "ALPHA_TO_COVERAGE"
  for i in 0 ..< 8:
    createSamplerState(self.samplerStates[i], MceRenderContextImmediate.get()[], self.samplerStateDescriptions[i], uint16(i))

proc parseStateName(self: MceRenderMaterial, name: string): MceRS {.impl: "mce_parseStateName".} =
  MceRS(stateNameValue(name))

proc addState(self: MceRenderMaterial, state: MceRS) {.impl: "mce_addState".} =
  self.stateMask = self.stateMask or (1'u32 shl (uint32(int32(state)) and 0x1f))

proc buildHeader(self: MceRenderMaterial, json: JsonValue): string {.impl: "mce_buildHeader".} =
  let device = MceRenderDevice.instance
  if not device[].checkFeatureSupport(MceRenderFeature(6)):
    self.defines.incl "R8G8B8A8_SNORM_UNSUPPORTED"
  if device[].checkFeatureSupport(MceRenderFeature(1)) and MceRendererSettings.instance.sampleDescription.count >= 2:
    self.defines.incl "MSAA_FRAMEBUFFER_ENABLED"
  if MceGlobalConstantBufferManager.instance[].isHolographic():
    self.defines.incl "VR_MODE"
  if MceGlobalConstantBufferManager.instance[].isHolographic():
    self.defines.incl "INSTANCEDSTEREO"
  if MceRendererSettings.instance.unk31:
    self.defines.incl "TEXEL_AA_FEATURE"
  for define in json.get("defines", jsonNull()):
    self.defines.incl define.asString("")
  for define in self.defines:
    result.add "#define " & define & "\n"
  result.add "#define MAT4 " & shaderPrecision(23) & " mat4\n"
  result.add "#define POS4 " & shaderPrecision(23) & " vec4\n"
  result.add "#define POS3 " & shaderPrecision(23) & " vec3\n"
  result.add "precision " & shaderPrecision(9) & " float;\n"

proc hasDefine(self: MceRenderMaterial, name: string): bool {.impl: "mce_hasDefine".} =
  name in self.defines

proc useWith(self: MceRenderMaterial, context: var MceRenderContext, format: MceVertexFormat, data: pointer) {.impl: "mce_useWith".} =
  bindBlendState(self.blendState, context)
  if not MceEnableScissorTest.mScissorTestEnabled:
    bindRasterizerState(self.rasterizerState, context)
  else:
    var scissored: MceRasterizerState
    construct(scissored)
    var description = self.rasterizerStateDescription
    description.scissorEnabled = true
    createRasterizerStateDescription(scissored, context, description)
    bindRasterizerState(scissored, context)
    let box = MceEnableScissorTest.mActiveScissorBox
    setScissorRect(scissored, context, box[0], box[1], box[2], box[3])
    destruct(scissored)
  bindDepthStencilState(self.depthStencilState, context)
  for sampler in self.samplerStates:
    bindSamplerState(sampler, context)
  MceRenderMaterial.lastUsed = self
  self.shader.bindShader(context, format, data, 7)

proc compileShader(self: MceRenderMaterial) {.impl: "mce_compileShader".} =
  if self.shader != nil:
    self.shader.compileAndLinkShader()

proc construct(self: MceTextureGroup, resourceLoadManager: var ResourceLoadManager) {.impl: "mce_constructV75".} =
  self.textures.clear()
  self.loadedResources = @[]
  self.texturePtrs.clear()
  self.tickingTextures = @[]
  self.manualTextures = @[]
  self.resourceLoadManager = addr resourceLoadManager

proc destruct(self: MceTextureGroup) {.impl: "mce_destructV59".} =
  for p in self.texturePtrs:
    cast[MceTexturePtr](p).onGroupDestroyed()
  for texture in self.tickingTextures:
    if texture != nil:
      texture.destruct()
  self.tickingTextures = @[]
  self.texturePtrs.clear()
  self.loadedResources = @[]
  self.textures.clear()

proc unloadAll(self: MceTextureGroup, includeManual: bool) {.impl: "mce_unloadAll".} =
  for pair in self.textures.values:
    unload(pair[])
  if includeManual:
    for pair in self.manualTextures:
      unload(pair[])
  for texture in self.tickingTextures:
    texture.unload()
  self.loadedResources.setLen(0)

proc reloadAll(self: MceTextureGroup) {.impl: "mce_reloadAll".} =
  for pair in self.textures.values:
    if not isCreated(MceTexture(pair[])):
      if not pair.textureData.isValid():
        discard ImageUtils.uncompress(pair.textureData, false)
      if pair.textureData.isValid():
        load(pair[])
  for pair in self.manualTextures:
    load(pair[])
  for texture in self.tickingTextures:
    texture.load()

proc clearLoadedResourcesRecord(self: MceTextureGroup) {.impl: "mce_clearLoadedResourcesRecord".} =
  self.loadedResources.setLen(0)

proc addRef(self: MceTextureGroup, texturePtr: MceTexturePtr) {.impl: "mce_addRefV2".} =
  self.texturePtrs.incl(cast[pointer](texturePtr))

proc removeRef(self: MceTextureGroup, texturePtr: MceTexturePtr) {.impl: "mce_removeRefV2".} =
  self.texturePtrs.excl(cast[pointer](texturePtr))

proc getTexture(self: MceTextureGroup, location: ResourceLocation, a1: bool, a2: bool): ptr MceTexture {.impl: "mce_getTexture".} =
  let pair = self.textures.getOrDefault(location)
  if pair != nil and not a1:
    if isCreated(MceTexture(pair[])) or not pair.textureData.isEmpty():
      if not a2:
        return cast[ptr MceTexture](addr pair[])
      let created = isCreated(MceTexture(pair[]))
      if MceTextureGroup.mCanLoadTextures:
        return cast[ptr MceTexture](addr pair[])
      if created:
        return cast[ptr MceTexture](addr pair[])
      load(pair[])
      return cast[ptr MceTexture](addr pair[])
  if a2:
    var found = self.loadTexture(location, true)
    if found == nil:
      found = self.loadTexture(location, false)
      if found == nil:

        found = if self.textures.len != 0: addr self.textures.valAt(0)[] else: nil
    return cast[ptr MceTexture](found)
  cast[ptr MceTexture](addr self.pairAt(location)[])

proc loadTexture(self: MceTextureGroup, location: ResourceLocation, a1: bool): ptr TexturePair {.impl: "mce_loadTexture".} =
  var container = Resource.loadRawTexture(location)
  let rawLength = container.getRawImage().len
  var pair: TexturePair
  construct2(pair, container)
  let packed = not (location.path.find("textures/items/") >= 0 or location.path.find("textures/blocks/") >= 0)
  if rawLength == 0:
    result = cast[ptr TexturePair](self.getMissingTexture())
  else:
    result = self.uploadTexture(location, pair, true, packed)
  destruct(MceTexture(pair))

proc getLocationFor(T: typedesc[MceTextureGroup], texture: DynamicTexture): ResourceLocation {.impl: "mce_getLocationFor".} =
  result = ResourceLocation(path: "", fileSystem: ResourceFileSystem(1), unk8: "")
  case texture
  of dynSeasonFoliage: result.path = "DYNAMIC_SEASON_FOLIAGE"
  of dynWeather: result.path = "DYNAMIC_WEATHER"
  of dynBrightness: result.path = "DYNAMIC_BRIGHTNESS"

proc getTickingTextureCount(self: MceTextureGroup): int32 {.impl: "mce_getTickingTextureCount".} =
  int32(self.tickingTextures.len)

proc getTickingTexture(self: MceTextureGroup, index: int32): TickingTexture {.impl: "mce_getTickingTexture".} =
  if index < 0 or index >= self.tickingTextures.len:
    return nil
  self.tickingTextures[index]

proc unloadFileSystem(self: MceTextureGroup, fileSystem: ResourceFileSystem) {.impl: "mce_unloadFileSystem".} =
  var removed: seq[ResourceLocation]
  for location, pair in self.textures.pairs:
    if int32(location.fileSystem) == int32(fileSystem):
      unload(pair[])
      removed.add location
  for location in removed:
    self.textures.del(location)

proc resourcePairLess(a, b: ResourceLocationPair): bool =
  a.location.path < b.location.path

proc resourcePairOrder(a, b: ResourceLocationPair): bool =
  if a.location.path < b.location.path:
    return true
  if b.location.path < a.location.path:
    return false
  a.identity < b.identity

proc resourcePairEqual(a, b: ResourceLocationPair): bool =
  a.location.path == b.location.path and int32(a.location.fileSystem) == int32(b.location.fileSystem)

proc resourcePairSame(a, b: ResourceLocationPair): bool =
  a.location.path == b.location.path and int32(a.location.fileSystem) == int32(b.location.fileSystem) and
    a.identity == b.identity

proc resourcePairDifference(a, b: seq[ResourceLocationPair],
    less: proc (a, b: ResourceLocationPair): bool {.nimcall, raises: [].}): seq[ResourceLocationPair] =

  var i = 0
  var j = 0
  while i < a.len:
    if j == b.len:
      break
    if less(a[i], b[j]):
      result.add a[i]
      inc i
    else:
      let behind = less(b[j], a[i])
      inc j
      if not behind:
        inc i
  while i < a.len:
    result.add a[i]
    inc i

proc loadTextures(self: MceTextureGroup, locations: seq[ResourceLocationPair]): uint32 {.impl: "mce_loadTextures".} =
  var wanted = locations
  self.unloadFileSystem(ResourceFileSystem(2))
  stdSort(wanted, resourcePairLess)
  stdSort(self.loadedResources, resourcePairLess)
  var difference = resourcePairDifference(self.loadedResources, wanted, resourcePairLess)
  if difference.len != 0:
    var removed = newSeq[bool](self.loadedResources.len)
    var first, kept = 0
    for resource in difference:
      self.unloadTexture(resource.location)
      while first < self.loadedResources.len and resourcePairLess(self.loadedResources[first], resource):
        inc first
      var i = first
      while i < self.loadedResources.len and self.loadedResources[i].location.path == resource.location.path:
        if not removed[i] and resourcePairSame(self.loadedResources[i], resource):
          removed[i] = true
          break
        inc i
    for i in 0 ..< self.loadedResources.len:
      if removed[i]: continue
      if kept != i: self.loadedResources[kept] = move(self.loadedResources[i])
      inc kept
    self.loadedResources.setLen(kept)
  for p in self.texturePtrs:
    cast[MceTexturePtr](p).onGroupReloaded(false, false)
  difference.setLen(0)
  stdSort(wanted, resourcePairOrder)
  stdSort(self.loadedResources, resourcePairOrder)
  difference = resourcePairDifference(wanted, self.loadedResources, resourcePairOrder)
  if difference.len == 0:
    return 0
  self.loadListAsync(ResourceLoadType(1), difference, true)
  1

proc unloadTexture(self: MceTextureGroup, location: ResourceLocation) {.impl: "mce_unloadTexture".} =
  let pair = self.textures.getOrDefault(location)
  if pair != nil:
    unload(pair[])
    self.textures.del(location)

proc reloadGroup(self: MceTextureGroup) {.impl: "mce_reloadGroup".} =
  for p in self.texturePtrs:
    cast[MceTexturePtr](p).onGroupReloaded(false, false)

proc newSharedTexturePair(): ref TexturePair =
  result = (ref TexturePair)()
  constructEmpty(result[])

type TextureSlots = ref object
  positions: HashMap[ResourceLocation, int]

proc queuePairLoad(self: MceTextureGroup, loadType: ResourceLoadType, captured: ResourceLocationPair,
    a2: bool, slots: TextureSlots) =
  let self {.cursor.} = self
  let pair = newSharedTexturePair()
  let load = proc () {.closure, raises: [].} =
    pair.textureData = Resource.loadRawTexture(captured.location)
  let complete = proc () {.closure, raises: [].} =
    discard self.uploadTexture(captured.location, pair[], a2, true)
    let index = slots.positions.getOrDefault(captured.location, -1)
    if index >= 0 and index < self.loadedResources.len and resourcePairEqual(self.loadedResources[index], captured):
      self.loadedResources[index] = captured
    else:
      slots.positions[captured.location] = self.loadedResources.len
      self.loadedResources.add captured
  self.resourceLoadManager[].loadResource(loadType, ResourceLoadType(0), load, complete)

proc loadListAsync(self: MceTextureGroup, loadType: ResourceLoadType, locations: seq[ResourceLocationPair], a2: bool) {.impl: "mce_loadListAsync".} =
  if locations.len == 0: return
  let slots = TextureSlots()
  for i, resource in self.loadedResources:
    discard slots.positions.mgetOrPut(resource.location, i)
  for entry in locations:
    self.queuePairLoad(loadType, entry, a2, slots)

proc getTexture(self: MceTextureGroup, location: ResourceLocation, a1: bool): MceTexturePtr {.impl: "mce_getTextureV2".} =
  newMceTexturePtr(self, location, a1)

proc getTexture(self: MceTextureGroup, texture: DynamicTexture): MceTexturePtr {.impl: "mce_getTextureV3".} =
  newMceTexturePtr(self, MceTextureGroup.getLocationFor(texture), false)

proc isLoaded(self: MceTextureGroup, location: ResourceLocation): bool {.impl: "mce_isLoaded".} =
  let pair = self.textures.getOrDefault(location)
  if pair == nil:
    return false
  isCreated(MceTexture(pair[]))

proc getTexturePair(self: MceTextureGroup, location: ResourceLocation): ptr TexturePair {.impl: "mce_getTexturePair".} =
  let pair = self.textures.getOrDefault(location)
  if pair == nil:
    return self.loadTexture(location, false)
  addr pair[]

proc getTexturePair(self: MceTextureGroup, texturePtr: MceTexturePtr): ptr TexturePair {.impl: "mce_getTexturePairV2".} =
  let texture = texturePtr.get()
  if texture != nil:
    for pair in self.textures.values:
      if cast[pointer](addr pair[]) == cast[pointer](texture):
        if pair.textureData.isValid() or ImageUtils.uncompress(pair.textureData, false):
          return addr pair[]
        break
  nil

proc getTexturePair(self: MceTextureGroup, texture: MceTextureBase): ptr TexturePair {.impl: "mce_getTexturePairV3".} =
  for pair in self.textures.values:
    if cast[pointer](addr pair[]) == cast[pointer](unsafeAddr texture):
      if pair.textureData.isValid() or ImageUtils.uncompress(pair.textureData, false):
        return addr pair[]
      return nil
  nil

proc loadTexture(self: MceTextureGroup, location: ResourceLocation, data: var string, a2: bool): ptr TexturePair {.impl: "mce_loadTextureV2".} =
  var container = AppPlatform.singleton().loadTextureFromStream(data)
  let valid = container.isValid()
  var pair: TexturePair
  construct2(pair, container)
  if valid:
    result = self.uploadTexture(location, pair, true, true)
  else:
    let missing = cast[ptr TexturePair](self.getMissingTexture())
    if missing != nil:
      var copy: TexturePair
      construct(copy, missing.textureData)
      discard self.uploadTexture(location, copy, true, true)
      destruct(MceTexture(copy))
    result = nil
  destruct(MceTexture(pair))

proc uploadTexture(self: MceTextureGroup, location: ResourceLocation, pair: var TexturePair, a2: bool, a3: bool): ptr TexturePair {.impl: "mce_uploadTexture".} =
  if not pair.textureData.isValid():
    discard ImageUtils.uncompress(pair.textureData, false)
  var force = a2
  if pair.textureData.isEmpty():
    let missing = cast[ptr TexturePair](self.getMissingTexture())
    if missing != nil:
      pair.setTextureData(missing.textureData)
      force = true
  let found = self.textures.getOrDefault(location)
  if not force and found != nil:
    return addr found[]
  var node: ref TexturePair
  if found == nil:
    node = (ref TexturePair)()
    construct(node[], pair)
    self.textures[location] = node
  else:
    found.unk78 = a3
    unload(found[])
    setTextureData2(found[], pair.textureData)
    if pair.textureData.getRawImage().len != 0:
      pair.textureData.clearImageBuffers()
    node = found
  load(node[])
  addr node[]

proc getMissingTexture(self: MceTextureGroup): ptr MceTexture {.impl: "mce_getMissingTexture".} =
  if MceTextureGroup.MISSING_TEXTURE_LOCATION notin self.textures:
    return nil
  let pair = self.pairAt(MceTextureGroup.MISSING_TEXTURE_LOCATION)
  if not pair.textureData.isValid():
    discard ImageUtils.uncompress(pair.textureData, true)
  cast[ptr MceTexture](addr pair[])

proc createEmptyTexture(self: MceTextureGroup, location: ResourceLocation, description: MceTextureDescription): MceTexturePtr {.impl: "mce_createEmptyTexture".} =
  let pair = self.pairAt(location)
  createTexture(MceTexture(pair[]), MceRenderContextImmediate.get()[], description)
  newMceTexturePtr(self, location, false)

proc tick(self: MceTextureGroup) {.impl: "mce_tick".} =
  var i = 0
  while i < self.tickingTextures.len:
    self.tickingTextures[i].tick()
    inc i

proc removeTickingTextures(self: MceTextureGroup) {.impl: "mce_removeTickingTextures".} =
  for texture in self.tickingTextures:
    if texture != nil:
      texture.unload()
  for texture in self.tickingTextures:
    if texture != nil:
      texture.destruct()
  self.tickingTextures.setLen(0)

proc addTickingTexture(self: MceTextureGroup, texture: TickingTexture) {.impl: "mce_addTickingTexture".} =
  texture.load()
  self.tickingTextures.add texture

proc addEmptyTexture(self: MceTextureGroup, location: ResourceLocation, width: int32, height: int32) {.impl: "mce_addEmptyTexture".} =
  var pair = self.textures.getOrDefault(location)
  if pair == nil:
    pair = (ref TexturePair)()
    construct(pair[], width, height)
    self.textures[location] = pair
  load(pair[])

proc queueLocationLoad(self: MceTextureGroup, loadType: ResourceLoadType, captured: ResourceLocation, a2: bool) =
  let self {.cursor.} = self
  let pair = newSharedTexturePair()
  let load = proc () {.closure, raises: [].} =
    pair.textureData = Resource.loadTexture(captured)
  let complete = proc () {.closure, raises: [].} =
    discard self.uploadTexture(captured, pair[], a2, true)
  self.resourceLoadManager[].loadResource(loadType, ResourceLoadType(0), load, complete)

proc loadListAsync(self: MceTextureGroup, loadType: ResourceLoadType, locations: seq[ResourceLocation], a2: bool) {.impl: "mce_loadListAsyncV2".} =
  for entry in locations:
    self.queueLocationLoad(loadType, entry, a2)

proc loadList(self: MceTextureGroup, location: ResourceLocation, a1: bool) {.impl: "mce_loadListV3".} =
  var data = ""
  discard Resource.load(location, data)
  var root: JsonValue
  if jsonParse(data, root, true):
    var locations: seq[ResourceLocation]
    let textures = root["textures"]
    for name in root["textures"].getMemberNames():
      let fileSystem = ResourceUtil.pathFromString(textures[name].asString(""))
      if int32(fileSystem) != 9:
        locations.add ResourceLocation(path: name, fileSystem: fileSystem, unk8: "")
    self.loadList(locations, a1)

proc loadList(self: MceTextureGroup, locations: seq[ResourceLocation], a1: bool) {.impl: "mce_loadListV4".} =
  for location in locations:
    let pair = newSharedTexturePair()
    pair.textureData = Resource.loadRawTexture(location)
    discard self.uploadTexture(location, pair[], a1, true)

proc findOrLoadTexture(self: MceTextureGroup, location: ResourceLocation): ptr TexturePair {.impl: "mce_findOrLoadTexture".} =
  var found = self.textures.getOrDefault(location)
  if found == nil:
    discard self.loadTexture(location, false)
    found = self.textures.getOrDefault(location)
  if found == nil: nil else: addr found[]

proc addManualTexture(self: MceTextureGroup, pair: var TexturePair) {.impl: "mce_addManualTexture".} =
  self.manualTextures.add(addr pair)

proc removeManualTextureData(self: MceTextureGroup, pair: var TexturePair) {.impl: "mce_removeManualTextureData".} =
  let index = self.manualTextures.find(addr pair)
  if index >= 0:
    self.manualTextures.delete(index)

proc getManualTextureData(self: MceTextureGroup, texturePtr: MceTexturePtr): ptr TexturePair {.impl: "mce_getManualTextureData".} =
  let texture = texturePtr.get()
  for pair in self.manualTextures:
    if pair != nil and cast[pointer](pair) == cast[pointer](texture):
      if pair.textureData.isValid():
        return pair
      return nil
  nil

proc makeTemporaryWrapper(T: typedesc[MceTexturePtr], texture: var MceTexture): MceTexturePtr {.impl: "mce_makeTemporaryWrapper".} =
  result = MceTexturePtr()
  result.group = nil
  result.resourceLocation = ResourceLocation()
  result.texture = addr texture

proc construct(self: MceTexturePtr) {.impl: "mce_constructV76".} =
  self.group = nil
  self.texture = nil
  self.resourceLocation = ResourceLocation()

proc construct(self: MceTexturePtr, group: MceTextureGroup, location: ResourceLocation, a2: bool) {.impl: "mce_constructV77".} =
  self.group = group
  self.texture = nil
  self.resourceLocation = location
  group.addRef(self)
  self.texture = self.group.getTexture(self.resourceLocation, a2, true)

proc onGroupReloaded(self: MceTexturePtr, a0: bool, a1: bool) {.impl: "mce_onGroupReloadedV2".} =
  self.texture = self.group.getTexture(self.resourceLocation, a0, a1)

proc construct(self: MceTexturePtr, other: MceTexturePtr) {.impl: "mce_constructV78".} =
  self.group = nil
  self.texture = nil
  self.resourceLocation = ResourceLocation()
  self.move(other)

proc move(self: MceTexturePtr, other: MceTexturePtr) {.impl: "mce_moveV3".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.texture = nil
  self.group = other.group
  self.texture = other.texture
  self.resourceLocation = move(other.resourceLocation)
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.texture = nil
  if self.group != nil:
    self.group.addRef(self)

proc assign(self: MceTexturePtr, other: MceTexturePtr) {.impl: "mce_assignV5".} =
  self.move(other)

proc destruct(self: MceTexturePtr) {.impl: "mce_destructV60".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.texture = nil

proc derefImpl(self: MceTexturePtr) {.impl: "mce_derefImpl".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.texture = nil

proc derefMut(self: MceTexturePtr): ptr MceTexture {.impl: "mce_derefMut".} =
  self.texture

proc `*`(self: MceTexturePtr): ptr MceTexture {.impl: "mce_operatorV5".} =
  self.texture

proc deref2(self: MceTexturePtr): ptr MceTexture {.impl: "mce_deref2".} =
  self.texture

proc deref(self: MceTexturePtr): ptr MceTexture {.impl: "mce_derefV2".} =
  self.texture

proc get(self: MceTexturePtr): ptr MceTexture {.impl: "mce_getV2".} =
  self.texture

proc toBool(self: MceTexturePtr): bool {.impl: "mce_toBool".} =
  self.texture != nil

proc onGroupDestroyed(self: MceTexturePtr) {.impl: "mce_onGroupDestroyed".} =
  self.group = nil
  self.texture = nil

proc clone(self: MceTexturePtr): MceTexturePtr {.impl: "mce_clone".} =
  result = MceTexturePtr()
  if self.group == nil:
    return
  result.group = self.group
  result.resourceLocation = self.resourceLocation
  result.group.addRef(result)
  result.texture = result.group.getTexture(result.resourceLocation, false, true)

proc getGroup(self: MceTexturePtr): MceTextureGroup {.impl: "mce_getGroup".} =
  self.group

proc hashCode(self: MceTexturePtr): uint32 {.impl: "mce_hashCode".} =
  stdStringHash(self.resourceLocation.path)

proc construct(self: var MceUniformMetaData) {.impl: "mce_constructV79".} =
  self.count = 1
  self.offset = 0
  self.primitiveType = MceShaderPrimitiveTypes(0)
  self.unkc = nil
  self.name = ""

proc destruct(self: var MceUniformMetaData) {.impl: "mce_destructV61".} = discard

proc getUniformPrimitiveSize(self: MceUniformMetaData): uint32 {.impl: "mce_getUniformPrimitiveSize".} =
  MceShaderPrimitiveTypeHelper.sizeInBytesFromShaderPrimitiveType(self.primitiveType)

proc getUniformSize(self: MceUniformMetaData): uint32 {.impl: "mce_getUniformSize".} =
  let size = MceShaderPrimitiveTypeHelper.sizeInBytesFromShaderPrimitiveType(self.primitiveType)
  size * (if self.count != 0: self.count else: 1'u32)

proc getElementsExtent(self: MceUniformMetaData): uint32 {.impl: "mce_getElementsExtentV2".} =
  if self.count != 0: self.count else: 1

proc construct(self: var MceVertexFormat) {.impl: "mce_constructV80".} =
  self.fieldMask = 0
  self.vertexSize = 0
  self.halfFloats = true
  for o in self.fieldOffsets.mitems:
    o = 0xff

proc disableHalfFloats(self: var MceVertexFormat) {.impl: "mce_disableHalfFloats".} =
  self.halfFloats = false

proc getVertexSize(self: MceVertexFormat): uint8 {.impl: "mce_getVertexSize".} =
  self.vertexSize

proc halfFloatsDisabled(self: MceVertexFormat): bool {.impl: "mce_halfFloatsDisabled".} =
  not self.halfFloats

proc getFieldSize(self: MceVertexFormat, field: MceVertexField): uint8 {.impl: "mce_getFieldSize".} =
  if int32(field) == 0:
    if not checkFeatureSupport(MceRenderDevice.instance[], MceRenderFeature(8)) or not self.halfFloats:
      return 0x10
    return 8
  MceVertexFormat.FieldSize[int32(field) and 0xff]

proc enableField(self: var MceVertexFormat, field: MceVertexField) {.impl: "mce_enableField".} =
  let index = uint32(int32(field)) and 0xff
  if ((self.fieldMask shr (index and 0x1f)) and 1) == 0:
    var size: uint8
    if index == 0:
      if not checkFeatureSupport(MceRenderDevice.instance[], MceRenderFeature(8)) or not self.halfFloats:
        size = 0x10
      else:
        size = 8
    else:
      size = MceVertexFormat.FieldSize[index]
    self.fieldOffsets[index] = self.vertexSize
    var total = size + self.vertexSize
    if (total and 3) != 0:
      total = (total + 4) - (total and 3)
    self.vertexSize = total
    self.fieldMask = self.fieldMask or uint8(1'u32 shl (index and 0x1f))

proc hasField(self: MceVertexFormat, field: MceVertexField): bool {.impl: "mce_hasField".} =
  ((self.fieldMask shr (uint32(int32(field)) and 0x1f)) and 1) != 0

proc `<`(self: MceVertexFormat, other: MceVertexFormat): bool {.impl: "mce_operatorV6".} =
  if self.fieldMask != other.fieldMask:
    return self.fieldMask < other.fieldMask
  for i in 0 .. 5:
    if self.fieldOffsets[i] != other.fieldOffsets[i]:
      return self.fieldOffsets[i] < other.fieldOffsets[i]
  if self.vertexSize != other.vertexSize:
    return self.vertexSize < other.vertexSize
  uint8(self.halfFloats) < uint8(other.halfFloats)

proc `==`(self: MceVertexFormat, other: MceVertexFormat): bool {.impl: "mce_operatorV7".} =
  self.fieldMask == other.fieldMask and self.vertexSize == other.vertexSize and self.fieldOffsets == other.fieldOffsets

proc isValid(self: MceVertexFormat): bool {.impl: "mce_isValidV3".} =
  self != MceVertexFormat.EMPTY

proc `!=`(self: MceVertexFormat, other: MceVertexFormat): bool {.impl: "mce_operatorV8".} =
  not (self.fieldMask == other.fieldMask and self.vertexSize == other.vertexSize and self.fieldOffsets == other.fieldOffsets)

proc getID(self: MceVertexFormat): uint8 {.impl: "mce_getID".} =
  self.fieldMask

proc getFieldOffset(self: MceVertexFormat, field: MceVertexField, base: pointer): pointer {.impl: "mce_getFieldOffset".} =
  cast[pointer](cast[uint](base) + uint(self.getFieldOffset(field)))

proc getFieldOffset(self: MceVertexFormat, field: MceVertexField): uint8 {.impl: "mce_getFieldOffsetV2".} =
  let i = int(int32(field))
  if i < 0 or i > 5:
    return 0
  self.fieldOffsets[i]

proc construct(self: var MceConstantBufferMetaData) {.impl: "mce_constructV81".} =
  self.name = ""
  self.uniforms = @[]

proc destruct(self: var MceConstantBufferMetaData) {.impl: "mce_destructV62".} = discard

proc getUniformMetaDataByIndex(self: MceConstantBufferMetaData, index: uint32): ptr MceUniformMetaData {.impl: "mce_getUniformMetaDataByIndex".} =
  if int(index) >= self.uniforms.len:
    return nil
  unsafeAddr self.uniforms[index]

proc getConstantBufferName(self: MceConstantBufferMetaData): string {.impl: "mce_getConstantBufferNameV3".} =
  self.name

proc getRequiredSpaceForUniforms(self: MceConstantBufferMetaData): uint32 {.impl: "mce_getRequiredSpaceForUniforms".} =
  if self.uniforms.len == 0:
    return 0
  let last = self.uniforms[^1]
  MceAlignmentHelper.getAlignedOffset(last.getUniformSize() + last.offset, 0x10)

proc construct(self: var MceAdapterDescription) {.impl: "mce_constructV82".} =
  self = MceAdapterDescription()

proc createDepthState(self: var MceDepthStencilStateBase, context: var MceRenderContext, description: MceDepthStencilStateDescription) {.impl: "mce_createDepthStateV2".} =
  self.description = description

proc bindDepthStencilState(self: MceDepthStencilStateBase, context: var MceRenderContext) {.impl: "mce_bindDepthStencilStateV2".} = discard

proc setStencilRef(self: var MceDepthStencilStateBase, context: var MceRenderContext) {.impl: "mce_setStencilRef".} =
  if not self.description.useStencilRefOverride:
    self.description.stencilRef = getStencilReferenceFromRenderContext(context)
  else:
    self.description.stencilRef = getStencilReferenceFromParameter(context, self.description.stencilRefOverride)

proc construct(self: MceFrameBufferAttachmentBase) {.impl: "mce_constructV83".} =
  self.texture = nil
  self.arrayIndex = 0
  self.frameBuffer = nil
  construct(self.description)
  self.created = false

proc construct(self: MceFrameBufferAttachmentBase, other: MceFrameBufferAttachmentBase) {.impl: "mce_constructV84".} =
  self.arrayIndex = 0
  self.frameBuffer = other.frameBuffer
  self.description = other.description
  self.created = other.created
  self.texture = move(other.texture)

proc destruct(self: MceFrameBufferAttachmentBase) {.impl: "mce_destructV63".} =
  self.texture = nil

proc createFrameBufferAttachment(self: MceFrameBufferAttachmentBase, context: var MceRenderContext) {.impl: "mce_createFrameBufferAttachmentV11".} = discard

proc createFrameBufferAttachment(self: MceFrameBufferAttachmentBase, context: var MceRenderContext, texture: var MceTexture, arrayIndex: uint8) {.impl: "mce_createFrameBufferAttachmentV12".} =
  let wrapped = (ref MceTexture)()
  construct(wrapped[], texture.getInternalTexture(), texture.getDescription())
  self.texture = wrapped
  self.arrayIndex = arrayIndex
  self.created = true

proc bindFrameBufferAttachment(self: MceFrameBufferAttachmentBase) {.impl: "mce_bindFrameBufferAttachmentV2".} = discard

proc getFrameBufferAttachmentDescription(self: MceFrameBufferAttachmentBase): MceFrameBufferAttachmentDescription {.impl: "mce_getFrameBufferAttachmentDescription".} =
  self.description

proc getTexture(self: MceFrameBufferAttachmentBase): ref MceTexture {.impl: "mce_getTextureV4".} =
  self.texture

proc allocateTexture(self: MceFrameBufferAttachmentBase, context: var MceRenderContext) {.impl: "mce_allocateTexture".} =
  let texture = (ref MceTexture)()
  construct(texture[])
  self.texture = texture
  createTexture(texture[], context, MceTextureDescription(self.description))
  self.created = true

proc createRasterizerStateDescription(self: var MceRasterizerStateBase, context: var MceRenderContext, description: MceRasterizerStateDescription) {.impl: "mce_createRasterizerStateDescriptionV3".} =
  self.description = description

proc bindRasterizerState(self: MceRasterizerStateBase, context: var MceRenderContext) {.impl: "mce_bindRasterizerStateV3".} = discard

proc setScissorRect(self: var MceRasterizerStateBase, context: var MceRenderContext, x: float32, y: float32, width: float32, height: float32) {.impl: "mce_setScissorRectV3".} = discard

proc construct(self: var MceRenderContextBase) {.impl: "mce_constructV85".} =
  construct(MceRenderContextStateBase(self))
  construct(self.lastVertexFormat)
  construct(self.immediateBuffer)
  self.unke0 = self.unke0 and 0xf0
  self.unke1 = false
  self.currentFrameBuffer = nil
  construct(MceSwapChainBase(self.swapChain))
  self.device = nil
  self.stencilReference = 0

proc destruct(self: var MceRenderContextBase) {.impl: "mce_destructV64".} =
  destruct(MceBufferOGL(self.immediateBuffer))
  destruct(self.rasterizerState)

proc getDevice(self: MceRenderContextBase): ptr MceRenderDevice {.impl: "mce_getDeviceV2".} =
  self.device

proc createWindowSizeDependentResources(self: var MceRenderContextBase) {.impl: "mce_createWindowSizeDependentResourcesV2".} = discard

proc clearContextState(self: var MceRenderContextBase) {.impl: "mce_clearContextStateV3".} =
  var fresh = initMceImmediateBuffer()
  assign(MceBufferOGL(self.immediateBuffer), MceBufferOGL(fresh))
  destruct(MceBufferOGL(fresh))
  self.unkb4 = nil
  self.unkb8 = nil
  self.unkbc = nil

proc lostContext(self: var MceRenderContextBase) {.impl: "mce_lostContextV3".} =
  var fresh = initMceImmediateBuffer()
  assign(MceBufferOGL(self.immediateBuffer), MceBufferOGL(fresh))
  destruct(MceBufferOGL(fresh))
  self.unkb4 = nil
  self.unkb8 = nil
  self.unkbc = nil

proc draw(self: var MceRenderContextBase, mode: McePrimitiveMode, a1: uint32, a2: uint32) {.impl: "mce_drawV3".} = discard

proc drawIndexed(self: var MceRenderContextBase, mode: McePrimitiveMode, a1: uint32, a2: uint32) {.impl: "mce_drawIndexedV3".} = discard

proc drawInstanced(self: var MceRenderContextBase, mode: McePrimitiveMode, a1: uint32, a2: uint32, a3: uint32) {.impl: "mce_drawInstancedV3".} = discard

proc drawIndexedInstanced(self: var MceRenderContextBase, mode: McePrimitiveMode, a1: uint32, a2: uint32, a3: uint32) {.impl: "mce_drawIndexedInstancedV3".} = discard

proc setDepthRange(self: var MceRenderContextBase, near: float32, far: float32) {.impl: "mce_setDepthRangeV3".} = discard

proc setViewport(self: var MceRenderContextBase, width: uint32, height: uint32, a2: float32, a3: float32) {.impl: "mce_setViewportV3".} = discard

proc clearColorBuffer(self: var MceRenderContextBase, color: Color) {.impl: "mce_clearColorBufferV3".} = discard

proc clearStencilBuffer(self: var MceRenderContextBase) {.impl: "mce_clearStencilBufferV3".} = discard

proc clearDepthStencilBuffer(self: var MceRenderContextBase) {.impl: "mce_clearDepthStencilBufferV3".} = discard

proc beginFrame(self: var MceRenderContextBase) {.impl: "mce_beginFrameV2".} = discard

proc endFrame(self: var MceRenderContextBase) {.impl: "mce_endFrameV2".} = discard

proc flush(self: var MceRenderContextBase) {.impl: "mce_flushV3".} = discard

proc swapBuffers(self: var MceRenderContextBase) {.impl: "mce_swapBuffersV3".} = discard

proc discardBackbuffer(self: var MceRenderContextBase) {.impl: "mce_discardBackbufferV3".} = discard

proc getDepthRange(self: MceRenderContextBase): Vec2 {.impl: "mce_getDepthRangeV3".} =
  Vec2(x: 0.0, y: 1.0)

proc unbindAllTextures(self: var MceRenderContextBase) {.impl: "mce_unbindAllTexturesV3".} = discard

proc setStencilReference(self: var MceRenderContextBase, reference: uint8) {.impl: "mce_setStencilReference".} =
  self.stencilReference = reference

proc getStencilReferenceFromRenderContext(self: MceRenderContextBase): uint8 {.impl: "mce_getStencilReferenceFromRenderContext".} =
  if self.unke1:
    return (self.stencilReference and 0xf) or (self.unke0 shl 4)
  self.stencilReference

proc getStencilReferenceFromParameter(self: MceRenderContextBase, reference: uint8): uint8 {.impl: "mce_getStencilReferenceFromParameter".} =
  if self.unke1:
    return (reference and 0xf) or (self.unke0 shl 4)
  reference

proc setRenderTarget(self: var MceRenderContextBase) {.impl: "mce_setRenderTargetV3".} =
  self.currentFrameBuffer = nil

proc getSwapChain(self: var MceRenderContextBase): ptr MceSwapChain {.impl: "mce_getSwapChain".} =
  addr self.swapChain

proc getRenderTargetSize(self: MceRenderContextBase): Vec2 {.impl: "mce_getRenderTargetSize".} =
  if self.currentFrameBuffer == nil:
    let settings = MceRendererSettings.instance
    return Vec2(x: settings.unk14, y: settings.unk18)
  result.x = float32(float64(getFrameBufferDescription(self.currentFrameBuffer[]).width))
  result.y = float32(float64(getFrameBufferDescription(self.currentFrameBuffer[]).height))

proc captureScreenAsRGB(self: var MceRenderContextBase, pixels: var seq[uint8], width: var int32, height: var int32): bool {.impl: "mce_captureScreenAsRGBV3".} =
  false

proc construct(self: var MceRenderContextStateBase) {.impl: "mce_constructV86".} =
  construct(self.blendState)
  construct(self.depthStencilState)
  construct(self.rasterizerState)
  for s in self.samplerStates.mitems:
    construct(s)
  self.unk70 = 0
  self.unk6c = 0
  self.unk78 = 0
  self.blendStateSet = false
  self.depthStencilStateSet = false
  self.rasterizerStateSet = false
  self.unk77 = false
  self.unk7e = 0
  self.unk7c = 0
  for slot in self.boundTextures.mitems:
    slot = nil
  self.unka0 = 0

proc removeIfBound(self: var MceRenderContextStateBase, texture: var MceTextureBase) {.impl: "mce_removeIfBound".} =
  for slot in self.boundTextures.mitems:
    if slot == addr texture:
      slot = nil

proc construct(self: MceShaderBase, vertexProgram: MceShaderProgram, fragmentProgram: MceShaderProgram, geometryProgram: MceShaderProgram) {.impl: "mce_constructV87".} =
  self.unk0 = 0
  self.vertexProgram = vertexProgram
  self.fragmentProgram = fragmentProgram
  self.geometryProgram = geometryProgram
  self.unk10 = 0

proc destruct(self: MceShaderBase) {.impl: "mce_destructV65".} = discard

proc bindShader(self: MceShaderBase, context: var MceRenderContext, format: MceVertexFormat, data: pointer, a3: uint32) {.impl: "mce_bindShaderV3".} = discard

proc getAttributeForName(self: MceShaderBase, name: string, index: uint32): uint8 {.impl: "mce_getAttributeForName".} =
  if name in MceShaderBase.builtinAttributeMap:
    return uint8(int32(MceShaderBase.builtinAttributeMap.getOrDefault(name)))
  let indexed = name & $index
  if indexed notin MceShaderBase.builtinAttributeMap:
    raiseAssert "unknown vertex attribute"
  uint8(int32(MceShaderBase.builtinAttributeMap.getOrDefault(indexed)))

proc isBuiltFrom(self: MceShaderBase, prefix: string, vertexName: string, fragmentName: string, geometryName: string): bool {.impl: "mce_isBuiltFromV2".} =
  if self.vertexProgram.unk0 != prefix & vertexName:
    return false
  if self.fragmentProgram.unk0 != prefix & fragmentName:
    return false
  if self.geometryProgram.unk0 == prefix & geometryName:
    return true
  not self.geometryProgram.isValid()

proc compileAndLinkShader(self: MceShaderBase) {.impl: "mce_compileAndLinkShaderV3".} = discard

proc finalizeShaderUniforms(self: MceShaderBase) {.impl: "mce_finalizeShaderUniformsV3".} = discard

proc freeCompilerResources(T: typedesc[MceShaderBase]) {.impl: "mce_freeCompilerResourcesV3".} = discard

proc resetLastProgram(T: typedesc[MceShaderBase]) {.impl: "mce_resetLastProgramV3".} = discard

proc validateVertexFormat(self: MceShaderBase, format: MceVertexFormat) {.impl: "mce_validateVertexFormat".} = discard

proc reflectShader(self: MceShaderBase, device: var MceRenderDevice) {.impl: "mce_reflectShaderV2".} = discard

proc construct(self: MceShaderProgramBase, a0: string, a1: string, shaderType: MceShaderType) {.impl: "mce_constructV88".} =
  self.unk0 = a0
  self.unk4 = a1
  self.shaderType = uint8(int32(shaderType))
  self.valid = false

proc construct(self: var MceSwapChainBase) {.impl: "mce_constructV89".} =
  self.description.sampleDescription.count = 1
  self.description.sampleDescription.quality = 0

proc createSwapChain(self: var MceSwapChainBase, device: var MceRenderDevice, description: MceSwapChainDescription) {.impl: "mce_createSwapChain".} =
  self.description = description

proc resizeBuffers(self: var MceSwapChainBase, device: var MceRenderDevice, width: uint32, height: uint32): int32 {.impl: "mce_resizeBuffers".} =
  0

proc releaseSwapChain(self: var MceSwapChainBase) {.impl: "mce_releaseSwapChain".} = discard

proc getSwapChainDescription(self: MceSwapChainBase): MceSwapChainDescription {.impl: "mce_getSwapChainDescription".} =
  self.description

proc getClosestSupportedSampleDescription(self: var MceSwapChainBase, description: MceSampleDescription): MceSampleDescription {.impl: "mce_getClosestSupportedSampleDescriptionV3".} =
  getClosestSupportedSampleDescription(MceRenderDevice.instance[], self.description.format, description)

proc getMultisampleQualityLevels(self: MceSwapChainBase, levels: var seq[MceSampleDescription]) {.impl: "mce_getMultisampleQualityLevelsV4".} =
  getMultisampleQualityLevels(MceRenderDevice.instance[], self.description.format, levels)

proc isMultisampledSwapChain(self: MceSwapChainBase): bool {.impl: "mce_isMultisampledSwapChain".} =
  self.description.sampleDescription.count > 1

proc present(self: var MceSwapChainBase): int32 {.impl: "mce_present".} =
  0

proc construct(self: var MceTextureBase) {.impl: "mce_constructV90".} =
  self.description = MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8))
  self.created = false
  self.ownsResource = true

proc construct(self: var MceTextureBase, description: MceTextureDescription) {.impl: "mce_constructV91".} =
  self.description = description
  self.created = false
  self.ownsResource = true

proc construct(self: var MceTextureBase, other: var MceTextureBase) {.impl: "mce_constructV92".} =
  self.created = other.created
  self.ownsResource = other.ownsResource
  self.description = other.description
  other.created = false
  other.ownsResource = true
  other.description = MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8))

proc assign(self: var MceTextureBase, other: var MceTextureBase) {.impl: "mce_assignV6".} =
  self.created = other.created
  self.ownsResource = other.ownsResource
  self.description = other.description
  if other.created:
    removeIfBound(MceRenderContextImmediate.get()[], other)
  other.created = false
  other.ownsResource = true
  other.description = MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8))

proc destruct(self: var MceTextureBase) {.impl: "mce_destructV66".} =
  if self.created:
    removeIfBound(MceRenderContextImmediate.get()[], self)

proc bindTexture(self: MceTextureBase, context: var MceRenderContext, unit: uint32, a2: uint32) {.impl: "mce_bindTextureV3".} = discard

proc unbindTexture(self: MceTextureBase, context: var MceRenderContext, unit: uint32) {.impl: "mce_unbindTextureV3".} = discard

proc subBuffer(self: var MceTextureBase, context: var MceRenderContext, data: pointer, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32) {.impl: "mce_subBufferV7".} = discard

proc subBuffer(self: var MceTextureBase, context: var MceRenderContext, data: pointer) {.impl: "mce_subBufferV8".} = discard

proc copyTexture(self: var MceTextureBase, context: var MceRenderContext, source: ptr MceTexture, a2: uint32, a3: uint32, a4: uint32, a5: uint32) {.impl: "mce_copyTextureV3".} = discard

proc createMipStorage(self: var MceTextureBase, context: var MceRenderContext, data: pointer, a2: uint32, a3: uint32, a4: uint32) {.impl: "mce_createMipStorageV2".} = discard

proc subBuffer(self: var MceTextureBase, context: var MceRenderContext, data: pointer, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32, a7: uint32) {.impl: "mce_subBufferV9".} = discard

proc copyTextureImage(self: var MceTextureBase, context: var MceRenderContext, source: ptr MceTexture, a2: uint32, a3: uint32, a4: uint32, a5: uint32, a6: uint32, a7: uint32, a8: uint32, a9: uint32) {.impl: "mce_copyTextureImageV3".} = discard

proc getDescription(self: MceTextureBase): MceTextureDescription {.impl: "mce_getDescriptionV2".} =
  self.description

proc convertToMipmapedTexture(self: var MceTextureBase, mipCount: uint32) {.impl: "mce_convertToMipmapedTexture".} = discard

proc isCreated(self: MceTextureBase): bool {.impl: "mce_isCreatedV2".} =
  self.created

proc createTexture(self: var MceTextureBase, context: var MceRenderContext, description: MceTextureDescription) {.impl: "mce_createTextureV3".} =
  self.description = description

proc deleteTexture(self: var MceTextureBase) {.impl: "mce_deleteTextureV3".} =
  self.created = false
  removeIfBound(MceRenderContextImmediate.get()[], self)

proc ownsResource(self: MceTextureBase): bool {.impl: "mce_ownsResourceV2".} =
  self.ownsResource

proc createBlendState(self: var MceBlendState, context: var MceRenderContext, description: MceBlendStateDescription) {.impl: "mce_createBlendState".} =
  createBlendState(MceBlendStateOGL(self), context, description)

proc bindBlendState(self: MceBlendState, context: var MceRenderContext) {.impl: "mce_bindBlendState".} =
  bindBlendState(MceBlendStateOGL(self), context, false)

proc construct(self: var MceBlendStateDescription) {.impl: "mce_constructV93".} =
  self.blendSource = 6
  self.blendDestination = 8
  self.alphaSource = 3
  self.alphaDestination = 8
  self.colorWriteMask = 0xf
  self.blendEnabled = false
  self.alphaToCoverage = false

proc `==`(self: MceBlendStateDescription, other: MceBlendStateDescription): bool {.impl: "mce_operatorV9".} =
  self.blendSource == other.blendSource and self.blendDestination == other.blendDestination and
    self.alphaSource == other.alphaSource and self.alphaDestination == other.alphaDestination and
    self.colorWriteMask == other.colorWriteMask and self.blendEnabled == other.blendEnabled and
    self.alphaToCoverage == other.alphaToCoverage

proc `!=`(self: MceBlendStateDescription, other: MceBlendStateDescription): bool {.impl: "mce_operatorV10".} =
  not (self == other)

proc construct(self: var MceBuffer) {.impl: "mce_constructV94".} =
  construct(MceBufferOGL(self))

proc construct(self: var MceBuffer, other: var MceBuffer) {.impl: "mce_constructV95".} =
  construct(MceBufferOGL(self), MceBufferOGL(other))

proc destruct(self: var MceBuffer) {.impl: "mce_destructV67".} =
  destruct(MceBufferOGL(self))

proc assign(self: var MceBuffer, other: var MceBuffer) {.impl: "mce_assignV7".} =
  assign(MceBufferOGL(self), MceBufferOGL(other))

proc bindBuffer(self: MceBuffer, context: var MceRenderContext) {.impl: "mce_bindBuffer".} =
  bindBuffer(MceBufferOGL(self), context)

proc createBuffer(self: var MceBuffer, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createBuffer".} =
  createBuffer(MceBufferOGL(self), context, stride, data, count, bufferType)

proc createDynamicBuffer(self: var MceBuffer, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createDynamicBuffer".} =
  createDynamicBuffer(MceBufferOGL(self), context, stride, data, count, bufferType)

proc createIndexBuffer(self: var MceBuffer, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32) {.impl: "mce_createIndexBuffer".} =
  createBuffer(MceBufferOGL(self), context, stride, data, count, bufIndex)

proc createVertexBuffer(self: var MceBuffer, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32) {.impl: "mce_createVertexBuffer".} =
  createBuffer(MceBufferOGL(self), context, stride, data, count, bufVertex)

proc createDynamicIndexBuffer(self: var MceBuffer, context: var MceRenderContext, stride: uint32, count: uint32) {.impl: "mce_createDynamicIndexBuffer".} =
  createDynamicBuffer(MceBufferOGL(self), context, stride, nil, count, bufIndex)

proc createDynamicVertexBuffer(self: var MceBuffer, context: var MceRenderContext, size: uint32) {.impl: "mce_createDynamicVertexBuffer".} =
  createDynamicBuffer(MceBufferOGL(self), context, 1, nil, size, bufVertex)

proc releaseBuffer(self: var MceBuffer) {.impl: "mce_releaseBuffer".} =
  releaseBuffer(MceBufferOGL(self))

proc recreateBuffer(self: var MceBuffer, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32) {.impl: "mce_recreateBuffer".} =
  recreateBuffer(MceBufferOGL(self), context, stride, data, count)

proc updateBuffer(self: var MceBuffer, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32) {.impl: "mce_updateBuffer".} =
  updateBuffer(MceBufferOGL(self), context, stride, data, count, MceMapType(3))

proc isValid(self: MceBuffer): bool {.impl: "mce_isValidV4".} =
  isValid(MceBufferOGL(self))

proc getInternalBufferSize(self: MceBuffer): uint32 {.impl: "mce_getInternalBufferSize".} =
  getInternalBufferSize(MceBufferBase(self))

proc createDepthState(self: var MceDepthStencilState, context: var MceRenderContext, description: MceDepthStencilStateDescription) {.impl: "mce_createDepthStateV3".} =
  createDepthState(MceDepthStencilStateOGL(self), context, description)

proc bindDepthStencilState(self: var MceDepthStencilState, context: var MceRenderContext) {.impl: "mce_bindDepthStencilStateV3".} =
  bindDepthStencilState(MceDepthStencilStateOGL(self), context, false)

proc construct(self: var MceDepthStencilStateDescription) {.impl: "mce_constructV96".} =
  self.depthTestEnabled = true
  self.stencilTestEnabled = false
  self.depthFunc = 3
  construct(self.frontFace)
  construct(self.backFace)
  self.depthWriteMask = 1
  self.stencilReadMask = 0xffffffff'u32
  self.stencilWriteMask = 0xffffffff'u32
  self.stencilRef = 0
  self.stencilRefOverride = 0
  self.useStencilRefOverride = false

proc `==`(self: MceDepthStencilStateDescription, other: MceDepthStencilStateDescription): bool {.impl: "mce_operatorV11".} =
  self.depthTestEnabled == other.depthTestEnabled and self.stencilTestEnabled == other.stencilTestEnabled and
    self.depthFunc == other.depthFunc and
    self.frontFace == other.frontFace and self.backFace == other.backFace and
    self.depthWriteMask == other.depthWriteMask and self.stencilReadMask == other.stencilReadMask and
    self.stencilWriteMask == other.stencilWriteMask and self.stencilRef == other.stencilRef and
    self.useStencilRefOverride == other.useStencilRefOverride

proc `!=`(self: MceDepthStencilStateDescription, other: MceDepthStencilStateDescription): bool {.impl: "mce_operatorV12".} =
  not (self == other)

proc construct(self: var MceImmediateBuffer) {.impl: "mce_constructV97".} =
  construct(MceImmediateBufferOGL(self))

proc isValid(self: MceImmediateBuffer): bool {.impl: "mce_isValidV5".} =
  isValid(MceBufferOGL(self))

proc createDynamicBuffer(self: var MceImmediateBuffer, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createDynamicBufferV2".} =
  createDynamicBuffer(MceImmediateBufferOGL(self), context, stride, data, count, bufferType)

proc releaseBuffer(self: var MceImmediateBuffer) {.impl: "mce_releaseBufferV2".} =
  releaseBuffer(MceBufferOGL(self))

proc updateBuffer(self: var MceImmediateBuffer, context: var MceRenderContext, stride: uint32, data: var pointer, count: uint32) {.impl: "mce_updateBufferV2".} =
  updateBuffer(MceImmediateBufferOGL(self), context, stride, data, count)

proc createSamplerState(self: var MceSamplerState, context: var MceRenderContext, description: MceSamplerStateDescription, textureUnit: uint16) {.impl: "mce_createSamplerState".} =
  createSamplerState(MceSamplerStateOGL(self), context, description, textureUnit)

proc bindSamplerState(self: MceSamplerState, context: var MceRenderContext) {.impl: "mce_bindSamplerState".} =
  bindSamplerState(MceSamplerStateOGL(self), context, false)

proc construct(self: var MceSamplerStateDescription) {.impl: "mce_constructV98".} =
  self.filtering = 0
  self.wrapping = 0
  self.unk4 = 2

proc `==`(self: MceSamplerStateDescription, other: MceSamplerStateDescription): bool {.impl: "mce_operatorV13".} =
  self.filtering == other.filtering and self.wrapping == other.wrapping and self.unk4 == other.unk4

proc `!=`(self: MceSamplerStateDescription, other: MceSamplerStateDescription): bool {.impl: "mce_operatorV14".} =
  not (self.filtering == other.filtering and self.wrapping == other.wrapping and self.unk4 == other.unk4)

proc construct(self: var MceStencilFaceDescription) {.impl: "mce_constructV99".} =
  self.stencilFunc = 2
  self.unk1 = 1
  self.unk2 = 1
  self.unk3 = 1

proc `==`(self: MceStencilFaceDescription, other: MceStencilFaceDescription): bool {.impl: "mce_operatorV15".} =
  self.stencilFunc == other.stencilFunc and self.unk1 == other.unk1 and self.unk2 == other.unk2 and self.unk3 == other.unk3

proc createBlendState(self: var MceBlendStateOGL, context: var MceRenderContext, description: MceBlendStateDescription) {.impl: "mce_createBlendStateV2".} =
  createBlendState(MceBlendStateBase(self), context, description)
  self.blendEnabled = description.blendEnabled
  self.colorMask = [(description.colorWriteMask and 1) != 0, (description.colorWriteMask and 2) != 0,
    (description.colorWriteMask and 4) != 0, (description.colorWriteMask and 8) != 0]
  self.glBlendSource = glBlendFactor(description.blendSource)
  self.glBlendDestination = glBlendFactor(description.blendDestination)
  self.glAlphaSource = glBlendFactor(description.alphaSource)
  self.glAlphaDestination = glBlendFactor(description.alphaDestination)
  if not context.blendStateSet:
    bindBlendState(self, context, true)
    context.blendState = description
    context.blendStateSet = true

proc bindBlendState(self: MceBlendStateOGL, context: var MceRenderContext, force: bool) {.impl: "mce_bindBlendStateV2".} =
  if context.blendState.blendEnabled != self.description.blendEnabled or force:

    if self.blendEnabled:
      glEnable(0xbe2)
    else:
      glDisable(0xbe2)
    context.blendState.blendEnabled = self.description.blendEnabled
  if context.blendState.colorWriteMask != self.description.colorWriteMask or force:
    glColorMask(self.colorMask[0], self.colorMask[1], self.colorMask[2], self.colorMask[3])
    context.blendState.colorWriteMask = self.description.colorWriteMask
  if context.blendState.blendSource != self.description.blendSource or
      context.blendState.alphaSource != self.description.alphaSource or
      context.blendState.blendDestination != self.description.blendDestination or
      context.blendState.alphaDestination != self.description.alphaDestination or force:
    if self.description.blendSource == self.description.alphaSource and
        self.description.blendDestination == self.description.alphaDestination:
      glBlendFunc(self.glBlendSource, self.glBlendDestination)
    else:
      glBlendFuncSeparate(self.glBlendSource, self.glBlendDestination, self.glAlphaSource, self.glAlphaDestination)
    context.blendState.blendSource = self.description.blendSource
    context.blendState.blendDestination = self.description.blendDestination
    context.blendState.alphaSource = self.description.alphaSource
    context.blendState.alphaDestination = self.description.alphaDestination
  if context.blendState.alphaToCoverage != self.description.alphaToCoverage or force:
    if self.description.alphaToCoverage:
      glEnable(0x809e)
    else:
      glDisable(0x809e)
    context.blendState.alphaToCoverage = self.description.alphaToCoverage
  bindBlendState(MceBlendStateBase(self), context)

proc glTargetFromBufferType(T: typedesc[Mce], bufferType: MceBufferType): uint32 {.impl: "mce_glTargetFromBufferType".} =
  case bufferType
  of bufVertex: 0x8892
  of bufIndex: 0x8893
  else: 0

proc construct(self: var MceBufferOGL) {.impl: "mce_constructV100".} =
  construct(MceBufferBase(self))
  self.glBuffer = 0
  self.glTarget = 0
  self.glUsage = 0x88e4

proc construct(self: var MceBufferOGL, other: var MceBufferOGL) {.impl: "mce_constructV101".} =
  construct(MceBufferBase(self))
  if addr(self) != addr(other):
    if self.glBuffer != 0:
      glDeleteBuffers(1, addr self.glBuffer)
      self.glBuffer = 0
      self.glTarget = 0
      releaseBuffer(MceBufferBase(self))
    self.glTarget = other.glTarget
    self.glBuffer = other.glBuffer
    self.glUsage = other.glUsage
    other.glTarget = 0
    other.glBuffer = 0
    other.glUsage = 0
  assign(MceBufferBase(self), MceBufferBase(other))

proc assign(self: var MceBufferOGL, other: var MceBufferOGL) {.impl: "mce_assignV8".} =
  if addr(self) != addr(other):
    if self.glBuffer != 0:
      glDeleteBuffers(1, addr self.glBuffer)
      self.glBuffer = 0
      self.glTarget = 0
      releaseBuffer(MceBufferBase(self))
    self.glTarget = other.glTarget
    self.glBuffer = other.glBuffer
    self.glUsage = other.glUsage
    other.glTarget = 0
    other.glBuffer = 0
    other.glUsage = 0
  assign(MceBufferBase(self), MceBufferBase(other))

proc destruct(self: var MceBufferOGL) {.impl: "mce_destructV68".} =
  if self.glBuffer != 0:
    glDeleteBuffers(1, addr self.glBuffer)
    self.glBuffer = 0
    self.glTarget = 0
    releaseBuffer(MceBufferBase(self))
  destruct(MceBufferBase(self))

proc releaseBuffer(self: var MceBufferOGL) {.impl: "mce_releaseBufferV3".} =
  if self.glBuffer != 0:
    glDeleteBuffers(1, addr self.glBuffer)
  self.glBuffer = 0
  self.glTarget = 0
  releaseBuffer(MceBufferBase(self))

proc bindBuffer(self: MceBufferOGL, context: var MceRenderContext) {.impl: "mce_bindBufferV2".} =
  let slot = ord(self.bufferType)
  if context.boundBuffers[slot] != self.glBuffer:
    glBindBuffer(self.glTarget, self.glBuffer)
    context.boundBuffers[ord(self.bufferType)] = self.glBuffer
    if slot == 1:
      context.indexStride = self.stride

proc createBuffer(self: var MceBufferOGL, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createBufferV2".} =
  createBuffer(MceBufferBase(self), context, stride, data, count, bufferType)
  self.glTarget = Mce.glTargetFromBufferType(bufferType)
  glGenBuffers(1, addr self.glBuffer)
  glBindBuffer(self.glTarget, self.glBuffer)
  context.boundBuffers[ord(bufferType)] = self.glBuffer
  if bufferType == bufIndex:
    context.indexStride = stride
  self.glUsage = 0x88e4
  glBufferData(self.glTarget, cast[int32](self.bufferSize), data, 0x88e4)

proc createBuffer(self: var MceBufferOGL, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType, dynamic: bool) {.impl: "mce_createBufferV3".} =
  self.glTarget = Mce.glTargetFromBufferType(bufferType)
  glGenBuffers(1, addr self.glBuffer)
  glBindBuffer(self.glTarget, self.glBuffer)
  context.boundBuffers[ord(bufferType)] = self.glBuffer
  if bufferType == bufIndex:
    context.indexStride = stride
  self.glUsage = if dynamic: 0x88e0'u32 else: 0x88e4'u32
  glBufferData(self.glTarget, cast[int32](self.bufferSize), data, self.glUsage)

proc createDynamicBuffer(self: var MceBufferOGL, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createDynamicBufferV3".} =
  createDynamicBuffer(MceBufferBase(self), context, stride, data, count, bufferType)
  self.glTarget = Mce.glTargetFromBufferType(bufferType)
  glGenBuffers(1, addr self.glBuffer)
  glBindBuffer(self.glTarget, self.glBuffer)
  context.boundBuffers[ord(bufferType)] = self.glBuffer
  if bufferType == bufIndex:
    context.indexStride = stride
  self.glUsage = 0x88e0
  glBufferData(self.glTarget, cast[int32](self.bufferSize), data, 0x88e0)

proc recreateBuffer(self: var MceBufferOGL, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32) {.impl: "mce_recreateBufferV2".} =
  let slot = ord(self.bufferType)
  if context.boundBuffers[slot] != self.glBuffer:
    glBindBuffer(self.glTarget, self.glBuffer)
    context.boundBuffers[ord(self.bufferType)] = self.glBuffer
    if slot == 1:
      context.indexStride = self.stride
  self.stride = stride
  self.count = count
  let size = cast[int32](count * stride)
  glBufferData(self.glTarget, size, nil, self.glUsage)
  glBufferData(self.glTarget, size, data, self.glUsage)
  self.bufferSize = cast[uint32](size)

proc updateBuffer(self: var MceBufferOGL, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, mapType: MceMapType) {.impl: "mce_updateBufferV3".} =
  let slot = ord(self.bufferType)
  if context.boundBuffers[slot] != self.glBuffer:
    glBindBuffer(self.glTarget, self.glBuffer)
    context.boundBuffers[ord(self.bufferType)] = self.glBuffer
    if slot == 1:
      context.indexStride = self.stride
  if self.bufferSize < count * stride:
    recreateBuffer(self, context, stride, data, count)
  else:
    glBufferSubData(self.glTarget, cast[int32](self.bufferOffset), cast[int32](count * stride), data)
  updateBuffer(MceBufferBase(self), context, stride, data, count)

proc isValid(self: MceBufferOGL): bool {.impl: "mce_isValidV6".} =
  self.glBuffer != 0

proc construct(self: var MceImmediateBufferOGL) {.impl: "mce_constructV102".} =
  construct(MceBufferOGL(self))

proc createDynamicBuffer(self: var MceImmediateBufferOGL, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createDynamicBufferV4".} =
  if not Gl.supportsImmediateMode():
    createDynamicBuffer(MceBufferOGL(self), context, stride, data, count, bufferType)
  else:
    createDynamicBuffer(MceBufferBase(self), context, stride, data, count, bufferType)
    self.glTarget = Mce.glTargetFromBufferType(bufferType)

proc updateBuffer(self: var MceImmediateBufferOGL, context: var MceRenderContext, stride: uint32, data: var pointer, count: uint32) {.impl: "mce_updateBufferV4".} =
  if not Gl.supportsImmediateMode():
    let wanted = self.bufferOffset + count * stride
    var mapType = MceMapType(4)
    if getInternalBufferSize(MceBufferBase(self)) < wanted:
      self.bufferOffset = 0
      mapType = MceMapType(3)
    updateBuffer(MceBufferOGL(self), context, stride, data, count, mapType)
    data = cast[pointer](uint(self.bufferOffset))
    self.bufferOffset = count * stride + self.bufferOffset
  else:
    glBindBuffer(self.glTarget, 0)
    let slot = ord(self.bufferType)
    context.boundBuffers[slot] = 0
    if slot == 1:
      context.indexStride = 0

proc construct(self: var MceSamplerStateOGL) {.impl: "mce_constructV103".} =
  construct(self.description)

proc createSamplerState(self: var MceSamplerStateOGL, context: var MceRenderContext, description: MceSamplerStateDescription, textureUnit: uint16) {.impl: "mce_createSamplerStateV2".} =
  self.description = initMceSamplerStateDescription()
  createSamplerState(MceSamplerStateBase(self), context, description, textureUnit)

proc bindSamplerState(self: MceSamplerStateOGL, context: var MceRenderContext, force: bool) {.impl: "mce_bindSamplerStateV2".} =
  let unit = int(self.textureUnit)
  doAssert unit < 8
  if context.boundTextures[unit] != nil:
    let cached = context.samplerCache[unit]
    if cached.filtering != self.description.filtering or cached.wrapping != self.description.wrapping or cached.dirty:
      var filtering = self.description.filtering
      if context.activeTexture != 0x84c0'u32 + uint32(unit):
        glActiveTexture(0x84c0'u32 + uint32(unit))
        context.activeTexture = 0x84c0'u32 + uint32(unit)
        filtering = self.description.filtering
      let texture = cast[ptr MceTextureOGL](context.boundTextures[unit])
      setFilteringMode(texture[], context, MceTextureFiltering(int32(filtering)))
      setWrappingMode(texture[], MceTextureWrapping(int32(self.description.wrapping)))
  context.samplerCache[unit].dirty = false
  context.samplerCache[unit].filtering = self.description.filtering
  context.samplerCache[unit].wrapping = self.description.wrapping
  bindSamplerState(MceSamplerStateBase(self), context)

proc GetProcAddress(T: typedesc[McePlatformOGL], name: cstring): pointer {.impl: "mce_GetProcAddress".} =
  result = libcDlsym(cast[pointer](nbRtldDefault), name)
  if result == nil:
    result = eglGetProcAddress(name)

proc createBlendState(self: var MceBlendStateBase, context: var MceRenderContext, description: MceBlendStateDescription) {.impl: "mce_createBlendStateV3".} =
  self.description = description

proc bindBlendState(self: MceBlendStateBase, context: var MceRenderContext) {.impl: "mce_bindBlendStateV3".} = discard

proc construct(self: var MceBufferBase) {.impl: "mce_constructV104".} =
  self.count = 0
  self.stride = 0
  self.bufferOffset = 0
  self.bufferType = bufNone
  self.bufferSize = 0

proc releaseBuffer(self: var MceBufferBase) {.impl: "mce_releaseBufferV4".} =
  self.stride = 0
  self.count = 0
  self.bufferType = bufNone
  self.bufferSize = 0

proc construct(self: var MceBufferBase, other: var MceBufferBase) {.impl: "mce_constructV105".} =
  swap(self.stride, other.stride)
  self.bufferType = other.bufferType
  swap(self.bufferSize, other.bufferSize)
  swap(self.count, other.count)
  swap(self.bufferOffset, other.bufferOffset)
  other.stride = 0
  other.count = 0
  other.bufferType = bufNone
  other.bufferSize = 0

proc assign(self: var MceBufferBase, other: var MceBufferBase) {.impl: "mce_assignV9".} =
  swap(self.stride, other.stride)
  swap(self.bufferType, other.bufferType)
  swap(self.bufferSize, other.bufferSize)
  swap(self.count, other.count)
  swap(self.bufferOffset, other.bufferOffset)

proc destruct(self: var MceBufferBase) {.impl: "mce_destructV69".} =
  self.stride = 0
  self.count = 0
  self.bufferType = bufNone
  self.bufferSize = 0

proc bindBuffer(self: MceBufferBase, context: var MceRenderContext) {.impl: "mce_bindBufferV3".} = discard

proc createBuffer(self: var MceBufferBase, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createBufferV4".} =
  self.bufferSize = count * stride
  self.stride = stride
  self.count = count
  self.bufferType = bufferType

proc createDynamicBuffer(self: var MceBufferBase, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, bufferType: MceBufferType) {.impl: "mce_createDynamicBufferV5".} =
  self.bufferSize = count * stride
  self.stride = stride
  self.count = count
  self.bufferType = bufferType

proc recreateBuffer(self: var MceBufferBase, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32) {.impl: "mce_recreateBufferV3".} = discard

proc updateBuffer(self: var MceBufferBase, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32) {.impl: "mce_updateBufferV5".} =
  self.stride = stride
  self.count = count

proc updateBuffer(self: var MceBufferBase, context: var MceRenderContext, stride: uint32, data: pointer, count: uint32, mapType: MceMapType) {.impl: "mce_updateBufferV6".} =
  self.stride = stride
  self.count = count

proc isValid(self: MceBufferBase): bool {.impl: "mce_isValidV7".} =
  true

proc getInternalBufferSize(self: MceBufferBase): uint32 {.impl: "mce_getInternalBufferSizeV2".} =
  self.bufferSize

proc createSamplerState(self: var MceSamplerStateBase, context: var MceRenderContext, description: MceSamplerStateDescription, textureUnit: uint16) {.impl: "mce_createSamplerStateV3".} =
  self.description = description
  self.textureUnit = textureUnit

proc bindSamplerState(self: MceSamplerStateBase, context: var MceRenderContext) {.impl: "mce_bindSamplerStateV3".} = discard

proc quatFromMatrix(m: Matrix): array[4, float32] =
  let m00 = m.m[0]
  let m11 = m.m[5]
  let m22 = m.m[10]
  if not (0'f32 >= m22):
    let t = m00 + m11
    let s = m22 + 1.0'f32
    if t > 0'f32:
      let v = t + s
      let k = 0.5'f32 / sqrt(v)
      [k * (m.m[6] - m.m[9]), k * (m.m[8] - m.m[2]), k * (m.m[1] - m.m[4]), k * v]
    else:
      let v = s - t
      let k = 0.5'f32 / sqrt(v)
      [k * (m.m[8] + m.m[2]), k * (m.m[9] + m.m[6]), k * v, k * (m.m[1] - m.m[4])]
  else:
    let d = m11 - m00
    let s = 1.0'f32 - m22
    if d > 0'f32:
      let v = d + s
      let k = 0.5'f32 / sqrt(v)
      [k * (m.m[1] + m.m[4]), k * v, k * (m.m[9] + m.m[6]), k * (m.m[8] - m.m[2])]
    else:
      let v = s - d
      let k = 0.5'f32 / sqrt(v)
      [v * k, (m.m[1] + m.m[4]) * k, (m.m[8] + m.m[2]) * k, (m.m[6] - m.m[9]) * k]

proc interpolateTransforms(T: typedesc[MceMathUtility], dst: var Matrix, a: Matrix, b: Matrix, t: float32) {.impl: "mce_interpolateTransforms".} =
  let qa = quatFromMatrix(a)
  let ta = [a.m[12], a.m[13], a.m[14], a.m[15]]
  var qb = quatFromMatrix(b)
  let tb = [b.m[12], b.m[13], b.m[14], b.m[15]]
  let dot = (qa[3] * qb[3] + (qa[2] * qb[2] + qb[0] * qa[0])) + qa[1] * qb[1]
  if not (dot >= 0'f32):
    for i in 0 .. 3:
      qb[i] = -qb[i]
  let u = 1.0'f32 - t
  var q: array[4, float32]
  for i in 0 .. 3:
    q[i] = qb[i] * t + qa[i] * u
  let len2 = (q[3] * q[3] + (q[2] * q[2] + q[0] * q[0])) + q[1] * q[1]
  if len2 < 0'f32 or len2 > 0'f32:

    let inv = 1.0'f32 / len2
    for i in 0 .. 3:
      q[i] = q[i] * inv
  var translation: array[4, float32]
  for i in 0 .. 3:
    translation[i] = t * tb[i] + ta[i] * u
  let x = q[0]
  let y = q[1]
  let z = q[2]
  let w = q[3]
  let yy = y * y
  let zz = z * z
  dst.m[0] = (zz + yy) * -2.0'f32 + 1.0'f32
  let wy = w * y
  let wz = w * z
  let zy = z * y
  let yx = y * x
  let d4 = yx - wz
  dst.m[4] = d4 + d4
  let zx = z * x
  let d8 = wy + zx
  dst.m[8] = d8 + d8
  let d1 = wz + yx
  dst.m[1] = d1 + d1
  let wx = w * x
  let xx = x * x
  let d5 = zz + xx
  dst.m[5] = 1.0'f32 - (d5 + d5)
  let d9 = zy - wx
  dst.m[9] = d9 + d9
  let d2 = zx - wy
  dst.m[2] = d2 + d2
  let d6 = zy + wx
  dst.m[6] = d6 + d6
  let d10 = xx + yy
  dst.m[10] = 1.0'f32 - (d10 + d10)
  dst.m[3] = 0
  dst.m[7] = 0
  dst.m[11] = 0
  for i in 0 .. 3:
    dst.m[12 + i] = translation[i]

proc getBestHorizDirFromViewMatrix(T: typedesc[MceMathUtility], view: Matrix): float32 {.impl: "mce_getBestHorizDirFromViewMatrix".} =
  arctan2(-view.m[2], view.m[0]) * 57.2957763671875'f32 + 180.0'f32

proc getRotationFromNegZToVector(T: typedesc[MceMathUtility], v: Vec3): Vec2 {.impl: "mce_getRotationFromNegZToVector".} =
  let eps = cast[float32](0x38d1b717'u32)
  let c1 = cast[float32](0x3f32b8c2'u32)
  let c2 = cast[float32](0xbf5f66f3'u32)
  let c3 = cast[float32](0x3fc90fdb'u32)
  let hx = if 0'f32 < abs(v.x): v.x else: eps
  let hz = if 0'f32 < abs(v.z): v.z else: eps
  let inv = 1.0'f32 / sqrt(hz * hz + hx * hx)
  let nx = hx * inv
  let nz = inv * hz
  let signX = if 0'f32 < nx: 1.0'f32 else: -1.0'f32
  let inv2 = 1.0'f32 / sqrt((v.y * v.y + v.x * v.x) + v.z * v.z)
  let ny = v.y * inv2
  let signY = if 0'f32 < ny: 1.0'f32 else: -1.0'f32
  let d = (nx * v.x + nz * v.z) * inv2
  result.x = ((c2 - (d * c1) * d) * d + c3) * signY
  result.y = (((c1 * nz) * nz - c2) * nz + c3) * signX

proc floatEqualsEpsilon(T: typedesc[MceMathUtility], a: float32, b: float32, epsilon: float32): bool {.impl: "mce_floatEqualsEpsilon".} =
  not (abs(a - b) >= epsilon)

proc rotateVec2(T: typedesc[MceMathUtility], v: Vec2, degrees: float32): Vec2 {.impl: "mce_rotateVec2".} =
  let radians = degrees * 0.01745329238474369'f32
  let c = cos(radians)
  let s = sin(radians)
  Vec2(x: v.x * c - v.y * s, y: v.y * c + v.x * s)

proc getStrideFromFormat(T: typedesc[MceImageDescription], format: MceTextureFormat): uint32 {.impl: "mce_getStrideFromFormat".} =
  case int32(format)
  of 0x1c, 0x1d, 0x23, 0x4d, 0x57, 0x5b, 0x62: 4
  of 0xb: 8
  of 0x3d, 0x3e: 1
  of 0x74: 3
  else: 0

proc construct(self: var MceImageDescription, width: uint32, height: uint32, format: MceTextureFormat, arraySize: uint32, isCubemap: bool) {.impl: "mce_constructV106".} =
  self.width = width
  self.height = height
  self.format = format
  self.arraySize = arraySize
  self.isCubemap = isCubemap

proc getStorageSize(self: MceImageDescription): uint32 {.impl: "mce_getStorageSize".} =
  var size = 0'u32
  if self.height != 0 or self.width != 0:
    size = self.height * self.width * MceImageDescription.getStrideFromFormat(self.format)
  let n = if self.isCubemap: 6'u32 else: self.arraySize
  size * n

proc getSubimageSize(self: MceImageDescription): uint32 {.impl: "mce_getSubimageSize".} =
  if self.width == 0 and self.height == 0:
    return 0
  self.height * self.width * MceImageDescription.getStrideFromFormat(self.format)

proc getArraySize(self: MceImageDescription): uint32 {.impl: "mce_getArraySize".} =
  if self.isCubemap: 6'u32 else: self.arraySize

proc construct(self: var MceTextureDescription, image: MceImageDescription, bindFlags: MceBindFlagsBit) {.impl: "mce_constructV107".} =
  self.width = image.width
  self.height = image.height
  self.format = image.format
  self.arraySize = image.arraySize
  self.isCubemap = image.isCubemap
  self.mipCount = 1
  self.sampleDescription.count = 1
  self.sampleDescription.quality = 0
  self.bindFlags = bindFlags
  self.unk24 = false

proc getMipWidth(self: MceTextureDescription, mip: uint32): uint32 {.impl: "mce_getMipWidth".} =
  self.width shr (mip and 0x1f)

proc getMipHeight(self: MceTextureDescription, mip: uint32): uint32 {.impl: "mce_getMipHeight".} =
  self.height shr (mip and 0x1f)

proc construct(self: var MceImageBuffer, description: MceImageDescription) {.impl: "mce_constructV108".} =
  self.storage = @[]
  self.subimageSize = 0
  self.arraySize = 0
  self.description = MceImageDescription(arraySize: 1)
  self.allocateStorage(description)

proc allocateStorage(self: var MceImageBuffer, description: MceImageDescription) {.impl: "mce_allocateStorage".} =
  self.description = description
  self.arraySize = description.getArraySize()
  if description.width != 0 or description.height != 0:
    self.subimageSize = description.getSubimageSize()
    self.storage.setLen(int(description.getStorageSize()))

proc construct(self: var MceImageBuffer, other: var MceImageBuffer) {.impl: "mce_constructV109".} =
  self.storage = move(other.storage)
  self.subimageSize = other.subimageSize
  self.arraySize = other.arraySize
  self.description = other.description

proc get(self: MceImageBuffer, index: uint32): ptr uint8 {.impl: "mce_getV3".} =
  let offset = int(self.subimageSize * index)
  if offset >= self.storage.len:
    return nil
  unsafeAddr self.storage[offset]

proc get(self: var MceImageBuffer, index: uint32): ptr uint8 {.impl: "mce_getV4".} =
  let offset = int(self.subimageSize * index)
  if offset >= self.storage.len:
    return nil
  addr self.storage[offset]

proc getStorageDEPRECATED(self: MceImageBuffer): seq[uint8] {.impl: "mce_getStorageDEPRECATED".} =
  self.storage

proc clear(self: var MceImageBuffer) {.impl: "mce_clear".} =
  self.storage.setLen(0)
  self.subimageSize = 0
  self.arraySize = 0

proc isEmpty(self: MceImageBuffer): bool {.impl: "mce_isEmpty".} =
  self.storage.len == 0

proc getImageDescription(self: MceImageBuffer): MceImageDescription {.impl: "mce_getImageDescription".} =
  self.description

proc construct(self: var MceTextureContainer, other: var MceTextureContainer) {.impl: "mce_constructV110".} =
  self.images = move(other.images)
  self.rawImage = move(other.rawImage)
  self.description = other.description

proc construct(self: var MceTextureContainer, image: var MceImageBuffer) {.impl: "mce_constructV111".} =
  self.images = @[]
  self.rawImage = ""
  construct(self.description, getImageDescription(image), MceBindFlagsBit(8))
  var description: MceTextureDescription
  construct(description, getImageDescription(image), MceBindFlagsBit(8))
  allocateStorage(self, description)
  self.images[0] = image

proc allocateStorage(self: var MceTextureContainer, description: MceTextureDescription) {.impl: "mce_allocateStorageV2".} =
  self.description = description
  self.images.setLen(int(self.description.mipCount))
  if self.description.mipCount != 0:
    for mip in 0 ..< int(self.description.mipCount):
      var image = MceImageDescription(width: self.description.getMipWidth(uint32(mip)),
        height: self.description.getMipHeight(uint32(mip)), format: self.description.format,
        arraySize: self.description.arraySize, isCubemap: self.description.isCubemap)
      allocateStorage(self.images[mip], image)

proc setImage(self: var MceTextureContainer, image: var MceImageBuffer, mip: uint32) {.impl: "mce_setImage".} =
  if int(mip) >= self.images.len:
    return
  self.images[mip].storage = image.storage
  self.images[mip].subimageSize = image.subimageSize
  self.images[mip].arraySize = image.arraySize
  self.images[mip].description = image.description

proc construct(self: var MceTextureContainer, rawImage: var string) {.impl: "mce_constructV112".} =
  self.images = @[]
  self.description = MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8))
  self.rawImage = move(rawImage)

proc getTextureDescription(self: MceTextureContainer): MceTextureDescription {.impl: "mce_getTextureDescription".} =
  self.description

proc updateDescriptionFromImage(self: var MceTextureContainer) {.impl: "mce_updateDescriptionFromImage".} =
  if self.images.len == 0:
    return
  let d = self.images[0].getImageDescription()
  self.description.width = d.width
  self.description.height = d.height
  self.description.format = d.format
  self.description.arraySize = d.arraySize
  self.description.isCubemap = d.isCubemap

proc getImage(self: var MceTextureContainer, mip: uint32): ptr MceImageBuffer {.impl: "mce_getImage".} =
  if int(mip) >= self.images.len:
    return nil
  addr self.images[mip]

proc clear(self: var MceTextureContainer) {.impl: "mce_clearV2".} =
  self.images.setLen(0)
  self.description = MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8))

proc clearImageBuffers(self: var MceTextureContainer) {.impl: "mce_clearImageBuffers".} =
  self.images.setLen(0)

proc isEmpty(self: MceTextureContainer): bool {.impl: "mce_isEmptyV2".} =
  self.images.len == 0

proc isValid(self: MceTextureContainer): bool {.impl: "mce_isValidV8".} =
  if self.images.len == 0:
    return false
  int32(self.description.format) != 0

proc getImageData(self: MceTextureContainer, mip: uint32, index: uint32): ptr uint8 {.impl: "mce_getImageData".} =
  if int(mip) >= self.images.len:
    return nil
  self.images[mip].get(index)

proc getImageData(self: var MceTextureContainer, mip: uint32, index: uint32): ptr uint8 {.impl: "mce_getImageDataV2".} =
  if int(mip) >= self.images.len:
    return nil
  self.images[mip].get(index)

proc getImage(self: MceTextureContainer, mip: uint32): ptr MceImageBuffer {.impl: "mce_getImageV2".} =
  if int(mip) >= self.images.len:
    return nil
  unsafeAddr self.images[mip]

proc setImageData(self: var MceTextureContainer, data: pointer, mip: uint32, index: uint32) {.impl: "mce_setImageData".} =
  if int(mip) >= self.images.len:
    return
  let dst = self.images[mip].get(index)
  let n = self.images[mip].getImageDescription().getSubimageSize()
  if dst != nil and data != nil and n != 0:
    copyMem(dst, data, int(n))

proc setImage2(self: var MceTextureContainer, image: MceImageBuffer, mip: uint32) {.impl: "mce_setImage2".} =
  if int(mip) >= self.images.len:
    return
  self.images[mip].storage = image.storage
  self.images[mip].subimageSize = image.subimageSize
  self.images[mip].arraySize = image.arraySize
  self.images[mip].description = image.description

proc getRawImage(self: MceTextureContainer): string {.impl: "mce_getRawImage".} =
  self.rawImage

proc setRawImage(self: var MceTextureContainer, rawImage: var string) {.impl: "mce_setRawImage".} =
  self.rawImage = move(rawImage)

proc construct(self: var MceClock) {.impl: "mce_constructV113".} =
  self.lastDeltaTime = 0
  self.accumulatedTime = 0
  self.currentTime = 0
  self.lastDeltaTimeSq = 0
  self.timeScale = 1.0

proc setTimeScale(self: var MceClock, scale: float32) {.impl: "mce_setTimeScale".} =
  self.timeScale = scale

proc update(self: var MceClock, deltaTime: float32, currentTime: float32) {.impl: "mce_update".} =
  var dt = 0'f32
  if not self.paused:
    dt = deltaTime * self.timeScale
  self.lastDeltaTime = dt
  self.lastDeltaTimeSq = dt * dt
  self.accumulatedTime = dt + self.accumulatedTime
  self.currentTime = currentTime

proc paused(self: MceClock): bool {.impl: "mce_paused".} =
  self.paused

proc pause(self: var MceClock) {.impl: "mce_pause".} =
  self.paused = true

proc resume(self: var MceClock) {.impl: "mce_resume".} =
  self.paused = false

proc lastDeltaTime(self: MceClock): float32 {.impl: "mce_lastDeltaTime".} =
  self.lastDeltaTime

proc accumulatedTime(self: MceClock): float32 {.impl: "mce_accumulatedTime".} =
  self.accumulatedTime

proc currentTime(self: MceClock): float32 {.impl: "mce_currentTime".} =
  self.currentTime

func uuidHexDigit(c: char): int =
  case c
  of '0' .. '9': int(c) - int('0')
  of 'a' .. 'f': int(c) - int('a') + 10
  of 'A' .. 'F': int(c) - int('A') + 10
  else: -1

func uuidMatchesPattern(s: string): bool =
  if s.len != 36:
    return false
  for i in 0 ..< 36:
    if i == 8 or i == 13 or i == 18 or i == 23:
      if s[i] != '-':
        return false
    elif uuidHexDigit(s[i]) < 0:
      return false
  true

func uuidPutHex(dst: var string, pos: var int, v: uint64, digits: int) =
  const hex = "0123456789abcdef"
  for i in countdown(digits - 1, 0):
    dst[pos] = hex[int((v shr (i * 4)) and 0x0f)]
    inc pos

proc fromString(T: typedesc[MceUUID], str: string): MceUUID {.impl: "mce_fromString".} =
  if not uuidMatchesPattern(str):
    return MceUUID()
  var n = 0
  for c in str:
    if c == '-':
      continue
    let v = uint64(uuidHexDigit(c))
    inc n
    if n <= 16:
      result.hi = result.hi or (v shl (64 - n * 4))
    else:
      result.lo = result.lo or (v shl (128 - n * 4))

proc seedFromString(T: typedesc[MceUUID], str: string): MceUUID {.impl: "mce_seedFromString".} =
  let hash = newCryptoHashHash(CryptoHashHashType(0))
  hash.update(cstring(str), uint32(str.len))
  result = hash.getUUID()
  hash.destruct()

proc asString(self: MceUUID): string {.impl: "mce_asString".} =
  result = newString(36)
  var pos = 0
  uuidPutHex(result, pos, self.hi shr 32, 8)
  result[pos] = '-'
  inc pos
  uuidPutHex(result, pos, self.hi shr 16, 4)
  result[pos] = '-'
  inc pos
  uuidPutHex(result, pos, self.hi, 4)
  result[pos] = '-'
  inc pos
  uuidPutHex(result, pos, self.lo shr 48, 4)
  result[pos] = '-'
  inc pos
  uuidPutHex(result, pos, self.lo shr 16, 8)
  uuidPutHex(result, pos, self.lo, 4)
