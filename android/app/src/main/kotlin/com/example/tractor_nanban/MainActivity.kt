package com.example.tractor_nanban

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val upiChannel = "tractor_nanban/upi"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, upiChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "launchUpi") {
                    val uriString = call.argument<String>("uri")
                    if (uriString.isNullOrBlank()) {
                        result.error("INVALID_URI", "UPI URI is empty", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uriString))
                        val chooser = Intent.createChooser(intent, "Pay with UPI App")
                        startActivity(chooser)
                        result.success(true)
                    } catch (e: ActivityNotFoundException) {
                        result.error("NO_UPI_APP", "No UPI payment app found on this device.", null)
                    } catch (e: Exception) {
                        result.error("UPI_ERROR", e.message ?: "Unable to open UPI app.", null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
