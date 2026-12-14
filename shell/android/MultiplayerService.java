package org.synonim.client;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Intent;
import android.os.Build;
import android.os.IBinder;
import android.util.Log;
import java.util.Locale;

public final class MultiplayerService extends Service {
    private static final String CHANNEL = "multiplayer";

    @Override public IBinder onBind(Intent intent) { return null; }

    @Override public int onStartCommand(Intent intent, int flags, int id) {
        if (Build.VERSION.SDK_INT < 16) return START_NOT_STICKY;
        boolean ru = "ru".equals(Locale.getDefault().getLanguage());
        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= 26) {
            NotificationChannel channel = new NotificationChannel(CHANNEL,
                ru ? "Сетевая игра" : "Multiplayer", NotificationManager.IMPORTANCE_LOW);
            getSystemService(NotificationManager.class).createNotificationChannel(channel);
            builder = new Notification.Builder(this, CHANNEL);
        } else {
            builder = new Notification.Builder(this).setPriority(Notification.PRIORITY_LOW);
        }
        Intent open = new Intent(this, GameActivity.class).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
        Notification status = builder.setSmallIcon(getApplicationInfo().icon)
            .setContentTitle(getApplicationInfo().loadLabel(getPackageManager()))
            .setContentText(ru ? "Подключение к серверу активно" : "Connected to server")
            .setContentIntent(PendingIntent.getActivity(this, 0, open, PendingIntent.FLAG_IMMUTABLE))
            .setOngoing(true).build();
        try {
            startForeground(1, status);
        } catch (RuntimeException e) {
            Log.w("synonim", "background session unavailable", e);
            stopSelf(id);
        }
        return START_NOT_STICKY;
    }
}
