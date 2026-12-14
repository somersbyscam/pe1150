import std/[os, strutils, tempfiles]
import api
when defined(posix):
  import ../shell/posix/files
else:
  import ../shell/win/winfile

type
  ImportJob* = ref object
    name*: string
    error*: string
    done*: bool
    stage: string
    folders: seq[string]
    bytes: int64

proc require(value: bool, reason: string) =
  if not value:
    raise newException(ValueError, reason)

proc importPaths*(args: seq[string]): seq[string] =
  var pending = false
  for arg in args:
    if pending:
      require(arg.len > 0 and not arg.startsWith("-"), "expected a file after --import")
      result.add absolutePath(arg)
      pending = false
    elif arg in ["-i", "--import"]:
      pending = true
    elif arg.startsWith("--import="):
      require(arg.len > 9, "expected a file after --import")
      result.add absolutePath(arg[9 .. ^1])
  require(not pending, "expected a file after --import")

proc importOptions*(profile, source: string) =
  require(getFileSize(source) in 1'i64 .. 1048576'i64, "invalid options size")
  let data = readFile(source)
  var hasOption = false
  for line in data.splitLines:
    if line.len == 0: continue
    let key = line.split(':', 1)
    require(key.len == 2 and key[0].len > 0 and '\0' notin line, "invalid options file")
    if key[0].startsWith("game_") or key[0].startsWith("gfx_"):
      hasOption = true
  require(hasOption, "unrecognized options file")
  let folder = profile / "games" / "com.mojang" / "minecraftpe"
  createDir(folder)
  let dest = folder / "options.txt"
  if fileExists(dest):
    let backup = createTempFile("options-", ".bak", folder)
    backup.cfile.close()
    copyFile(dest, backup.path)
  let temp = createTempFile("options-", ".tmp", folder)
  temp.cfile.close()
  defer: removeFile(temp.path)
  writeFile(temp.path, data)
  moveFile(temp.path, dest)

proc extract(job: ImportJob, archive, folder: string) =
  let zip = unzOpen64(archive, nil)
  require(zip != nil, "cannot open archive")
  defer: discard unzClose(zip)
  var count: uint64
  require(unzGetGlobalInfo64(zip, count) == 0 and count in 1'u64 .. 100000'u64, "invalid archive")
  createDir(toNative(folder))
  var buffer: array[65536, byte]
  for index in 0 ..< int(count):
    if index > 0:
      require(unzGoToNextFile(zip) == 0, "missing entry")
    var name: string
    require(unzGetCurrentFileInfo64(zip, name, 1024) == 0 and name.len in 1 .. 1023, "bad entry")
    name = name.replace('\\', '/')
    let directory = name.endsWith("/")
    if directory: name.setLen(name.len - 1)
    for part in name.split('/'):
      require(part.len > 0 and part[^1] notin {' ', '.'} and ':' notin part, "invalid archive path")
    if directory or name.startsWith("__MACOSX/"): continue
    let path = toNative(folder & "/" & name)
    require(not fileExists(path), "duplicate archive entry")
    createDir(parentDir(path))
    require(unzOpenCurrentFile(zip) == 0, "cannot open entry")
    var closed: int32
    block:
      defer: closed = unzCloseCurrentFile(zip)
      let output = open(path, fmWrite)
      defer: output.close()
      while true:
        let size = unzReadCurrentFile(zip, addr buffer[0], uint32(buffer.len))
        require(size >= 0, "corrupt archive")
        if size == 0: break
        job.bytes += int64(size)
        require(job.bytes <= 8'i64 shl 30, "import too large")
        require(output.writeBuffer(addr buffer[0], int(size)) == int(size), "write failed")
      output.flushFile()
    require(closed == 0, "entry checksum mismatch")

proc collect(job: ImportJob, folder: string, depth: int) =
  require(depth <= 8, "too many nested folders")
  let path = toNative(folder)
  if fileExists(path / "level.dat"):
    let input = open(path / "level.dat", fmRead)
    defer: input.close()
    var header: array[2, uint32]
    require(input.readBuffer(addr header[0], sizeof(header)) == sizeof(header) and
      header[0] != 0 and header[1] > 0 and int64(header[1]) == input.getFileSize() - 8,
      "invalid level.dat")
  if fileExists(path / "level.dat") or
      fileExists(path / "manifest.json") or fileExists(path / "pack_manifest.json"):
    job.folders.add folder
    return
  for kind, name in walkDir(path, relative = true):
    let child = folder & "/" & name
    if kind == pcDir:
      job.collect(child, depth + 1)
    elif kind == pcFile and name.splitFile.ext.toLowerAscii in [".mcpack", ".mctemplate", ".mcworld"]:
      let inner = job.stage & "/" & createTempDir("bundle-", "", toNative(job.stage)).lastPathPart
      job.extract(child, inner)
      job.collect(inner, depth + 1)

proc startImport*(source: string): ImportJob =
  let job = ImportJob(name: extractFilename(source))
  result = job
  if job.name.toLowerAscii == "options.txt":
    try:
      importOptions(nbShellRoot, source)
    except CatchableError as e:
      job.error = e.msg
    job.done = true
    return
  let work = proc (): bool {.closure, raises: [].} =
    try:
      require(source.splitFile.ext.toLowerAscii in [".mcworld", ".mcpack", ".mcaddon", ".mctemplate"], "unsupported format")
      require(fileExists(source), "missing file")
      job.stage = "/" & createTempDir("import-", "", nbShellRoot).lastPathPart
      let archive = job.stage & "/source.zip"
      when defined(android):
        moveFile(source, toNative(archive))
      else:
        copyFile(source, toNative(archive))
      let folder = job.stage & "/content"
      job.extract(archive, folder)
      job.collect(folder, 0)
      require(job.folders.len != 0, "missing manifest or level.dat")
    except CatchableError as e:
      job.error = e.msg
    true
  TaskGroup.DISK.queue(work, proc () {.closure, raises: [].} = job.done = true, 1, -1)

proc manifestAt(game: MinecraftGame, folder: string): PackManifest =
  let manager = game.getContentManager()
  var keys: HashMap[string, string]
  let report = newPackReport()
  let location = ResourceLocation(path: folder, fileSystem: ResourceFileSystem(2))
  result = manager.manifestFactory[].create(location, manager.repository.entitlementManager, report, keys)
  require(result != nil and not report.hasErrors(), "invalid manifest")

proc install(game: MinecraftGame, folder: string) =
  let repo = game.getResourcePackRepository()
  let path = toNative(folder)
  if fileExists(path / "level.dat") and not fileExists(path / "manifest.json"):
    let root = toNative(game.getFilePathManager()[].getWorldsPath())
    createDir(root)
    let dest = createTempDir("", "", root)
    removeDir(dest)
    moveDir(path, dest)
    return
  let manifest = game.manifestAt(folder)
  let kind = int8(manifest.getPackType())
  let root = case kind
    of 1: repo.getResourcePacksPath()
    of 2: repo.getBehaviorPacksPath()
    of 3: ExternalContentManager.getTemplateFolder()
    of 5: game.getSkinRepository().getSkinPacksPath()
    else: raise newException(ValueError, "unsupported pack type")
  let dest = root & "/" & manifest.getIdentity().id.asString()
  require(not dirExists(toNative(dest)) and not game.getContentManager()[].packExists(manifest), "already installed")
  createDir(toNative(root))
  moveDir(path, toNative(dest))
  try:
    let installed = game.manifestAt(dest)
    case kind
    of 1, 2:
      repo.addKnownPackFromImport(installed)
      repo.refreshPacks()
      require(repo.getResourcePackInPath(dest) != nil, "pack not loaded")
    of 3: game.getWorldTemplateManager()[].populateWorldTemplates()
    of 5: require(game.getSkinRepository().loadPremiumSkinPack(installed), "invalid skins")
    else: discard
  except CatchableError:
    moveDir(toNative(dest), path)
    raise

proc finishImport*(game: MinecraftGame, job: ImportJob) =
  if job.error.len == 0 and job.name.toLowerAscii == "options.txt":
    game.getOptions().load()
  if job.error.len == 0:
    for folder in job.folders:
      try:
        game.install(folder)
      except CatchableError as e:
        job.error = e.msg
  if job.stage.len > 0:
    removeDir(toNative(job.stage))
  let context = newDefaultImportContext(game.getResourcePackRepository(), game.getEventing(),
    game.getToastManager()[], job.name)
  let key = if job.error.len == 0: "content.import.succeeded" else: "content.import.failed"
  context.pushToast(job.name, key, job.error, context.generateToastData(nil))
