package org.synonim.client;

import android.content.Context;
import android.os.Build;
import java.io.*;
import java.util.Enumeration;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

final class GameData {
    static String prepare(Context app) throws IOException {
        File apk = new File(app.getApplicationInfo().sourceDir);
        File storage = Build.VERSION.SDK_INT >= 21 ? app.getNoBackupFilesDir() : app.getFilesDir();
        File base = GameActivity.directory(new File(storage, "packs"));
        File data = new File(base, apk.lastModified() + "-" + apk.length());
        if (data.isDirectory()) return data.getPath();
        File temp = new File(base, "staging");
        clear(temp);
        GameActivity.directory(temp);
        String prefix = temp.getCanonicalPath() + "/";
        byte[] buffer = new byte[65536];
        try (ZipFile archive = new ZipFile(apk)) {
            Enumeration<? extends ZipEntry> entries = archive.entries();
            while (entries.hasMoreElements()) {
                ZipEntry entry = entries.nextElement();
                if (entry.isDirectory() || !entry.getName().startsWith("assets/")) continue;
                File path = new File(temp, entry.getName().substring(7));
                if (!path.getCanonicalPath().startsWith(prefix)) throw new IOException("Invalid asset");
                GameActivity.directory(path.getParentFile());
                try (InputStream in = archive.getInputStream(entry);
                     OutputStream out = new FileOutputStream(path)) {
                    int size;
                    while ((size = in.read(buffer)) != -1) out.write(buffer, 0, size);
                }
            }
        }
        if (!temp.renameTo(data)) throw new IOException("Cannot install assets");
        File[] old = base.listFiles();
        if (old != null) for (File path : old) if (!path.equals(data)) clear(path);
        return data.getPath();
    }

    private static void clear(File path) {
        File[] children = path.listFiles();
        if (children != null) for (File child : children) clear(child);
        path.delete();
    }
}
