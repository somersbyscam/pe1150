package org.synonim.client;

import android.content.ContentResolver;
import android.content.Intent;
import android.database.Cursor;
import android.net.Uri;
import android.provider.OpenableColumns;
import android.util.Log;
import android.widget.Toast;

import java.io.*;
import java.util.Locale;
import java.util.concurrent.*;

final class ContentImports {
    static final class Entry {
        final String path;
        final byte[] name;

        Entry(File file, String label) {
            path = file.getPath();
            name = label.getBytes(GameActivity.UTF8);
        }
    }

    private final GameActivity activity;
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    final ConcurrentLinkedQueue<Entry> ready = new ConcurrentLinkedQueue<>();

    ContentImports(GameActivity activity) {
        this.activity = activity;
    }

    void receive(Intent intent) {
        String action = intent.getAction();
        Uri uri;
        if (Intent.ACTION_VIEW.equals(action)) uri = intent.getData();
        else if (Intent.ACTION_SEND.equals(action)) {
            Object stream = intent.getParcelableExtra(Intent.EXTRA_STREAM);
            if (!(stream instanceof Uri)) return;
            uri = (Uri)stream;
        } else return;
        if (uri == null || !("content".equals(uri.getScheme()) || "file".equals(uri.getScheme()))) return;
        worker.execute(() -> stage(uri));
    }

    private String label(ContentResolver resolver, Uri uri) {
        if ("content".equals(uri.getScheme())) {
            String[] columns = {OpenableColumns.DISPLAY_NAME};
            try (Cursor cursor = resolver.query(uri, columns, null, null, null)) {
                if (cursor != null && cursor.moveToFirst() && !cursor.isNull(0)) return cursor.getString(0);
            } catch (RuntimeException e) {
                Log.w("synonim", "cannot query import name", e);
            }
        }
        return uri.getLastPathSegment();
    }

    private void stage(Uri uri) {
        File temp = null;
        try {
            ContentResolver resolver = activity.getContentResolver();
            String name = label(resolver, uri);
            if (name == null || name.length() > 255 || name.indexOf('\0') >= 0)
                throw new IOException("Invalid file name");
            String extension = name.substring(Math.max(0, name.lastIndexOf('.'))).toLowerCase(Locale.ROOT);
            if (!extension.equals(".mcpack") && !extension.equals(".mcworld") &&
                !extension.equals(".mcaddon") && !extension.equals(".mctemplate"))
                throw new IOException("Unsupported file format");
            File folder = GameActivity.directory(new File(activity.getFilesDir(), "profile/incoming"));
            temp = File.createTempFile("content-", extension, folder);
            try (InputStream in = resolver.openInputStream(uri);
                 OutputStream out = new FileOutputStream(temp)) {
                if (in == null) throw new IOException("Cannot read file");
                byte[] bytes = new byte[65536];
                long total = 0;
                int size;
                while ((size = in.read(bytes)) != -1) {
                    if (Thread.currentThread().isInterrupted()) return;
                    total += size;
                    if (total > (8L << 30)) throw new IOException("Import too large");
                    out.write(bytes, 0, size);
                }
            }
            synchronized (this) {
                if (worker.isShutdown()) return;
                ready.add(new Entry(temp, name));
                temp = null;
            }
        } catch (IOException | RuntimeException e) {
            Log.e("synonim", "import failed", e);
            activity.runOnUiThread(() -> Toast.makeText(activity, e.getMessage(), Toast.LENGTH_LONG).show());
        } finally {
            if (temp != null) temp.delete();
        }
    }

    synchronized void close() {
        worker.shutdownNow();
        Entry item;
        while ((item = ready.poll()) != null) new File(item.path).delete();
    }
}
