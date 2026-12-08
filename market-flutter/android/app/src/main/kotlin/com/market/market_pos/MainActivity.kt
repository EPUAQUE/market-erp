package com.market.market_pos

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

// `biometric_storage` (contraseña atada a la huella) requiere una Activity
// basada en FragmentActivity para mostrar el BiometricPrompt nativo —
// FlutterActivity (plana) no sirve, hay que usar FlutterFragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ImpresoraUsbChannel(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }
}
