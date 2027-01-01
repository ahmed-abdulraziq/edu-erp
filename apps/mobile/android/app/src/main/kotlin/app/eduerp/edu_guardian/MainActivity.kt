package app.eduerp.edu_guardian

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // قناة الإشعارات التي يرسل إليها الخادم. إنشاؤها ثانية يحدّث اسمها بلغة الجهاز، ولا يغيّر اختيار ولي الأمر
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel("school", getString(R.string.channel_school), NotificationManager.IMPORTANCE_HIGH)
            channel.description = getString(R.string.channel_school_description)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
