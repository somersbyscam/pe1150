import std/[algorithm, os, strutils]
import api

{.compile: "assetmap.c".}

proc mapAsset(path: cstring, size: var int64): pointer {.importc: "synonim_map_asset", cdecl.}
proc unmapAsset(data: pointer, size: int64) {.importc: "synonim_unmap_asset", cdecl.}

type
  AssetRec = object
    data: pointer
    size, position: int64
  AssetDirRec = object
    names: seq[string]
    next: int

var assetRoot: string

proc assetPath(path: string): string =
  if '\0' in path:
    return ""
  result = assetRoot
  for part in path.split({'/', '\\'}):
    if part == "..":
      return ""
    if part.len > 0 and part != ".":
      result.add '/'
      result.add part

proc hookAssetOpen(manager: pointer, path: string, mode: int32): pointer {.nimcall, raises: [].} =
  let native = assetPath(path)
  if native.len == 0:
    return nil
  var size: int64
  let data = mapAsset(native.cstring, size)
  if data == nil:
    return nil
  let asset = createShared(AssetRec)
  asset.data = data
  asset.size = size
  asset

proc hookAssetClose(asset: pointer) {.nimcall, raises: [].} =
  let a = cast[ptr AssetRec](asset)
  if a != nil:
    unmapAsset(a.data, a.size)
    deallocShared(a)

proc hookAssetRead(asset: pointer, dst: pointer, count: uint32): int32 {.nimcall, raises: [].} =
  let a = cast[ptr AssetRec](asset)
  let n = min(int64(count), a.size - a.position)
  if n <= 0:
    return 0
  copyMem(dst, cast[pointer](cast[uint](a.data) + uint(a.position)), int(n))
  a.position += n
  int32(n)

proc hookAssetSeek64(asset: pointer, offset: int64, origin: int32): int64 {.nimcall, raises: [].} =
  let a = cast[ptr AssetRec](asset)
  let target =
    case origin
    of 0: offset
    of 1: a.position + offset
    of 2: a.size + offset
    else: -1'i64
  if target < 0 or target > a.size:
    return -1
  a.position = target
  target

proc hookAssetOpenDir(manager: pointer, path: string): pointer {.nimcall, raises: [].} =
  let native = assetPath(path)
  if native.len == 0:
    return nil
  var names: seq[string]
  try:
    for kind, name in walkDir(native, relative = true):
      if kind == pcFile:
        names.add name
  except OSError:
    return nil
  names.sort()
  let dir = create(AssetDirRec)
  dir.names = move(names)
  dir

proc hookAssetDirNextFileName(dir: pointer, name: var string): bool {.nimcall, raises: [].} =
  let d = cast[ptr AssetDirRec](dir)
  if d == nil or d.next >= d.names.len:
    return false
  name = d.names[d.next]
  inc d.next
  true

proc hookAssetDirClose(dir: pointer) {.nimcall, raises: [].} =
  let d = cast[ptr AssetDirRec](dir)
  if d != nil:
    reset(d[])
    dealloc(d)

proc installAssetHooks*(folder: string) =
  assetRoot = folder
  nbAssetManagerOfActivityHook = proc (activity: pointer): pointer {.nimcall, raises: [].} = activity
  nbAssetOpenHook = hookAssetOpen
  nbAssetCloseHook = hookAssetClose
  nbAssetGetLengthHook = proc (asset: pointer): int32 {.nimcall, raises: [].} = int32(cast[ptr AssetRec](asset).size)
  nbAssetGetBufferHook = proc (asset: pointer): pointer {.nimcall, raises: [].} = cast[ptr AssetRec](asset).data
  nbAssetReadHook = hookAssetRead
  nbAssetSeek64Hook = hookAssetSeek64
  nbAssetGetLength64Hook = proc (asset: pointer): int64 {.nimcall, raises: [].} = cast[ptr AssetRec](asset).size
  nbAssetGetRemainingLength64Hook = proc (asset: pointer): int64 {.nimcall, raises: [].} =
    let a = cast[ptr AssetRec](asset)
    a.size - a.position
  nbAssetOpenDirHook = hookAssetOpenDir
  nbAssetDirNextFileNameHook = hookAssetDirNextFileName
  nbAssetDirCloseHook = hookAssetDirClose
