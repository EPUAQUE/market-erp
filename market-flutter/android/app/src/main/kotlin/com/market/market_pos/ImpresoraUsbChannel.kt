package com.market.market_pos

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Envía bytes ESC/POS crudos a una impresora térmica USB conectada por OTG
 * (SAT 15T2U / SAT Q22UE y cualquier otra que exponga un endpoint bulk OUT).
 * El ticket se arma completo en Dart (`lib/features/impresion/`); este canal
 * solo lista dispositivos, pide el permiso USB de Android y transfiere.
 */
class ImpresoraUsbChannel(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CANAL = "inven365/impresora_usb"
        private const val ACCION_PERMISO = "com.market.market_pos.PERMISO_USB"
        private const val TAMANO_BLOQUE = 16 * 1024
        private const val TIMEOUT_MS = 5000
    }

    private val usbManager = context.getSystemService(Context.USB_SERVICE) as UsbManager
    private val executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    init {
        MethodChannel(messenger, CANAL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "listar" -> result.success(listar())
            "imprimir" -> {
                val vendorId = call.argument<Int>("vendorId")
                val productId = call.argument<Int>("productId")
                val bytes = call.argument<ByteArray>("bytes")
                if (vendorId == null || productId == null || bytes == null) {
                    result.error("ARGUMENTOS", "Faltan vendorId, productId o bytes.", null)
                    return
                }
                imprimir(vendorId, productId, bytes, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun listar(): List<Map<String, Any?>> =
        usbManager.deviceList.values
            .filter { buscarSalida(it) != null }
            .map {
                mapOf(
                    "vendorId" to it.vendorId,
                    "productId" to it.productId,
                    "nombre" to (runCatching { it.productName }.getOrNull() ?: it.deviceName),
                    "fabricante" to runCatching { it.manufacturerName }.getOrNull(),
                    "esImpresora" to (buscarSalida(it)?.first?.interfaceClass == UsbConstants.USB_CLASS_PRINTER),
                )
            }

    private fun imprimir(vendorId: Int, productId: Int, bytes: ByteArray, result: MethodChannel.Result) {
        val device = usbManager.deviceList.values.firstOrNull {
            it.vendorId == vendorId && it.productId == productId
        }
        if (device == null) {
            result.error("NO_CONECTADA", "La impresora no está conectada.", null)
            return
        }
        if (usbManager.hasPermission(device)) {
            enviarEnSegundoPlano(device, bytes, result)
        } else {
            pedirPermiso(device) { concedido ->
                if (concedido) {
                    enviarEnSegundoPlano(device, bytes, result)
                } else {
                    result.error("SIN_PERMISO", "No se concedió permiso para usar la impresora USB.", null)
                }
            }
        }
    }

    private fun pedirPermiso(device: UsbDevice, alResponder: (Boolean) -> Unit) {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                if (intent.action != ACCION_PERMISO) return
                context.unregisterReceiver(this)
                alResponder(intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false))
            }
        }
        val filtro = IntentFilter(ACCION_PERMISO)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(receiver, filtro, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(receiver, filtro)
        }
        // MUTABLE: UsbManager agrega EXTRA_PERMISSION_GRANTED al intent.
        // Con setPackage el intent es explícito (requisito de Android 14 para
        // PendingIntent mutables).
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
        val intent = Intent(ACCION_PERMISO).setPackage(context.packageName)
        usbManager.requestPermission(device, PendingIntent.getBroadcast(context, 0, intent, flags))
    }

    private fun enviarEnSegundoPlano(device: UsbDevice, bytes: ByteArray, result: MethodChannel.Result) {
        executor.execute {
            val error = runCatching { enviar(device, bytes) }.exceptionOrNull()
            main.post {
                if (error == null) {
                    result.success(null)
                } else {
                    result.error("ERROR_USB", error.message ?: "No se pudo imprimir.", null)
                }
            }
        }
    }

    private fun enviar(device: UsbDevice, bytes: ByteArray) {
        val (interfaz, salida) = buscarSalida(device)
            ?: throw IllegalStateException("El dispositivo no tiene un endpoint de salida.")
        val conexion = usbManager.openDevice(device)
            ?: throw IllegalStateException("No se pudo abrir la impresora USB.")
        try {
            if (!conexion.claimInterface(interfaz, true)) {
                throw IllegalStateException("La impresora está ocupada por otra aplicación.")
            }
            var offset = 0
            while (offset < bytes.size) {
                val largo = minOf(TAMANO_BLOQUE, bytes.size - offset)
                val enviados = conexion.bulkTransfer(salida, bytes, offset, largo, TIMEOUT_MS)
                if (enviados <= 0) {
                    throw IllegalStateException("La impresora no respondió (¿sin papel o apagada?).")
                }
                offset += enviados
            }
            conexion.releaseInterface(interfaz)
        } finally {
            conexion.close()
        }
    }

    /** Prefiere una interfaz de clase impresora; si no hay, cualquier bulk OUT. */
    private fun buscarSalida(device: UsbDevice): Pair<UsbInterface, UsbEndpoint>? {
        val candidatas = (0 until device.interfaceCount).map { device.getInterface(it) }
            .sortedByDescending { it.interfaceClass == UsbConstants.USB_CLASS_PRINTER }
        for (interfaz in candidatas) {
            for (i in 0 until interfaz.endpointCount) {
                val ep = interfaz.getEndpoint(i)
                if (ep.type == UsbConstants.USB_ENDPOINT_XFER_BULK &&
                    ep.direction == UsbConstants.USB_DIR_OUT
                ) {
                    return interfaz to ep
                }
            }
        }
        return null
    }
}
