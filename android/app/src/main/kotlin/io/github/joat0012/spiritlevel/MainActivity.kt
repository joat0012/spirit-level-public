package io.github.joat0012.spiritlevel

import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Draw behind system bars on all Android versions, not only Android 15+.
        // Must run after super.onCreate, which sets a translucent status bar
        // scrim below API 35.
        WindowCompat.enableEdgeToEdge(window)
    }
}
