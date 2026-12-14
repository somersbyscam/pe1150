import std/[os, osproc, strutils]

proc refresh(tool, folder: string) =
  if findExe(tool).len == 0:
    stderr.writeLine("missing " & tool & " to refresh " & folder)
    return
  let process = startProcess(tool, args = [folder], options = {poUsePath, poParentStreams})
  defer: process.close()
  if process.waitForExit() != 0:
    raise newException(IOError, tool & " failed")

proc installLauncher*(folder, title: string) =
  let
    apps = folder / "applications"
    mime = folder / "mime"
    binary = getAppFilename()
    icon = getAppDir() / "assets/icon.png"
  if binary.find({'\n', '\r'}) >= 0 or title.find({'\n', '\r'}) >= 0:
    raise newException(ValueError, "invalid launcher path or title")
  createDir(apps)
  createDir(mime / "packages")
  var types = ""
  var xml = "<mime-info xmlns=\"http://www.freedesktop.org/standards/shared-mime-info\">\n"
  for ext in ["mcworld", "mcpack", "mcaddon", "mctemplate"]:
    let kind = "application/x-" & ext
    types.add kind & ";"
    xml.add "<mime-type type=\"" & kind & "\"><comment>" & ext &
      "</comment><glob pattern=\"*." & ext & "\"/></mime-type>\n"
  xml.add "</mime-info>\n"
  var command = ""
  for c in binary:
    if c in {'"', '\\', '`', '$'}: command.add '\\'
    if c == '%': command.add '%'
    command.add c
  writeFile(mime / "packages/synonim.xml", xml)
  writeFile(apps / "synonim.desktop",
    "[Desktop Entry]\nType=Application\nName=" & title & "\nIcon=" & icon.replace("\\", "\\\\") &
    "\nExec=\"" & command.replace("\\", "\\\\") & "\" %f\nTerminal=false\nCategories=Game;\nMimeType=" & types & "\n")
  refresh("update-mime-database", mime)
  refresh("update-desktop-database", apps)
