package com.fixitpro.servis

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothSocket
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.io.OutputStream
import java.util.UUID

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.fixitpro.servis/bt_print"
        private const val TAG = "BTPrint"
        // SPP UUID — standar semua thermal printer Bluetooth
        private val SPP_UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
    }

    private var btSocket: BluetoothSocket? = null
    private var outStream: OutputStream? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "connect"     -> handleConnect(call.argument("address") ?: "", result)
                    "print"       -> handlePrint(call.argument("bytes") ?: byteArrayOf(), result)
                    "disconnect"  -> handleDisconnect(result)
                    else          -> result.notImplemented()
                }
            }
    }

    // ── Connect ───────────────────────────────────────────────────────────────

    private fun handleConnect(address: String, result: MethodChannel.Result) {
        Thread {
            try {
                closeSilently()

                val adapter = BluetoothAdapter.getDefaultAdapter()
                    ?: throw IOException("Bluetooth tidak tersedia")

                // Hentikan discovery — bisa mengganggu koneksi SPP
                adapter.cancelDiscovery()

                val device: BluetoothDevice = adapter.getRemoteDevice(address)

                // createInsecureRfcommSocketToServiceRecord = kompatibel lebih banyak printer
                // (printer murah China biasanya tidak support secure RFCOMM)
                val socket = try {
                    device.createInsecureRfcommSocketToServiceRecord(SPP_UUID)
                } catch (e: Exception) {
                    Log.w(TAG, "Insecure RFCOMM gagal, coba secure: ${e.message}")
                    device.createRfcommSocketToServiceRecord(SPP_UUID)
                }

                socket.connect()   // blocking call, timeout ~12 detik
                btSocket  = socket
                outStream = socket.outputStream

                Log.i(TAG, "Terhubung ke $address")
                runOnUiThread { result.success(true) }

            } catch (e: Exception) {
                Log.e(TAG, "Koneksi gagal: ${e.message}")
                closeSilently()
                runOnUiThread { result.success(false) }
            }
        }.start()
    }

    // ── Print ─────────────────────────────────────────────────────────────────

    private fun handlePrint(bytes: ByteArray, result: MethodChannel.Result) {
        Thread {
            try {
                val os = outStream
                if (os == null || btSocket?.isConnected != true) {
                    Log.e(TAG, "Print gagal: tidak ada koneksi aktif")
                    runOnUiThread { result.success(false) }
                    return@Thread
                }

                // Kirim dalam chunk 256 byte + flush tiap chunk
                // Flush penting agar data benar-benar keluar dari buffer OS
                val chunkSize = 256
                var offset = 0
                while (offset < bytes.size) {
                    val end = minOf(offset + chunkSize, bytes.size)
                    os.write(bytes, offset, end - offset)
                    os.flush()
                    offset = end
                    Thread.sleep(30)  // 30ms antar chunk — cukup untuk semua SPP printer
                }

                Log.i(TAG, "Berhasil kirim ${bytes.size} bytes")
                runOnUiThread { result.success(true) }

            } catch (e: IOException) {
                Log.e(TAG, "Write gagal: ${e.message}")
                closeSilently()
                runOnUiThread { result.success(false) }
            }
        }.start()
    }

    // ── Disconnect ────────────────────────────────────────────────────────────

    private fun handleDisconnect(result: MethodChannel.Result) {
        closeSilently()
        runOnUiThread { result.success(true) }
    }

    private fun closeSilently() {
        try { outStream?.close() } catch (_: Exception) {}
        try { btSocket?.close()  } catch (_: Exception) {}
        outStream = null
        btSocket  = null
    }
}
