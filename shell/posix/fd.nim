type CFile* {.importc: "FILE", header: "<stdio.h>", incompleteStruct.} = object

proc cfopen*(path, mode: cstring): ptr CFile {.importc: "fopen", header: "<stdio.h>".}
proc cfclose*(f: ptr CFile): int32 {.importc: "fclose", header: "<stdio.h>".}
proc cfread*(dst: pointer, size: csize_t, count: csize_t, f: ptr CFile): csize_t {.importc: "fread", header: "<stdio.h>".}
proc cfwrite*(src: pointer, size: csize_t, count: csize_t, f: ptr CFile): csize_t {.importc: "fwrite", header: "<stdio.h>".}
proc cfflush*(f: ptr CFile): int32 {.importc: "fflush", header: "<stdio.h>".}
proc cfeof*(f: ptr CFile): int32 {.importc: "feof", header: "<stdio.h>".}
proc cfgets*(buffer: cstring, size: int32, f: ptr CFile): cstring {.importc: "fgets", header: "<stdio.h>".}
proc cferror*(f: ptr CFile): cint {.importc: "ferror", header: "<stdio.h>".}
proc cfileno*(f: ptr CFile): cint {.importc: "fileno", header: "<stdio.h>".}
proc cStderr*(): ptr CFile {.importc: "synStderr", cdecl.}
proc cfseek(f: ptr CFile, offset: clong, origin: int32): cint {.importc: "fseek", header: "<stdio.h>".}
proc cftell(f: ptr CFile): clong {.importc: "ftell", header: "<stdio.h>".}
proc cftell64*(f: ptr CFile): int64 = int64(cftell(f))

proc cfseek64*(f: ptr CFile, offset: int64, origin: int32): int32 =
  if offset < low(clong) or offset > high(clong):
    return -1
  cfseek(f, clong(offset), origin)

proc cRemove*(path: cstring): cint {.importc: "remove", header: "<stdio.h>".}
proc cRename*(source, target: cstring): cint {.importc: "rename", header: "<stdio.h>".}
proc cUnlink*(path: cstring): cint {.importc: "unlink", header: "<unistd.h>".}
proc cMkdir*(path: cstring, mode: uint32): cint {.importc: "mkdir", header: "<sys/stat.h>".}
proc cChmod*(path: cstring, mode: uint32): cint {.importc: "chmod", header: "<sys/stat.h>".}
proc cRmdir*(path: cstring): cint {.importc: "rmdir", header: "<unistd.h>".}
proc cAccess*(path: cstring, mode: int32): cint {.importc: "access", header: "<unistd.h>".}
proc cStat*(path: cstring, mode, low, high: var uint32, mtime: var int32): cint {.importc: "synStat", cdecl.}
proc cOpendir*(path: cstring): pointer {.importc: "opendir", header: "<dirent.h>".}
proc cReaddir*(dir: pointer): cstring {.importc: "synReadDir", cdecl.}
proc cClosedir*(dir: pointer): cint {.importc: "closedir", header: "<dirent.h>".}
proc cOpen*(path: cstring, flags: int32, mode: uint32): cint {.importc: "open", header: "<fcntl.h>".}
proc cPread*(fd: cint, dst: pointer, count: csize_t, offset: clong): int {.importc: "pread", header: "<unistd.h>".}
proc cMmap*(base: pointer, length: csize_t, prot, flags, fd: cint, offset: clong): pointer {.importc: "mmap", header: "<sys/mman.h>".}
proc cMunmap*(base: pointer, length: csize_t): cint {.importc: "munmap", header: "<sys/mman.h>".}
proc cFsync*(fd: cint): cint {.importc: "fsync", header: "<unistd.h>".}
proc cFdatasync*(fd: cint): cint {.importc: "fdatasync", header: "<unistd.h>".}
proc cLockFile*(fd: cint, lockType: int16): cint {.importc: "synLock", cdecl.}
proc cClose*(fd: cint): cint {.importc: "close", header: "<unistd.h>".}
