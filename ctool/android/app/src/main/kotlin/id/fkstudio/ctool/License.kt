package id.fkstudio.ctool

import android.annotation.SuppressLint
import android.content.Context
import android.os.Build
import android.provider.Settings
import android.util.Base64
import org.json.JSONObject
import java.security.KeyFactory
import java.security.MessageDigest
import java.security.Signature
import java.security.spec.X509EncodedKeySpec

/** Checks C-Tools Pro licences signed by fkstudio.id. Holds only the public key, so it cannot make one. */
object License {
    /** Printed by `php artisan ctool:key` on the server. Changing it ends every licence sold so far. */
    private const val PUBLIC_KEY =
        "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAELL8mut4DivnK+QK2VOlizbtmQjWZZTlRVQmylzCUiv3SUaPcfJnUEaJYSt88AIhB1G5/nP1uvg0/MM+xYf2qfQ=="

    /** The same after a reinstall, different after a factory reset, and meaningless to anyone but us. */
    @SuppressLint("HardwareIds")
    fun device(context: Context): String {
        val id = Settings.Secure.getString(context.contentResolver, Settings.Secure.ANDROID_ID).orEmpty()
        return MessageDigest.getInstance("SHA-256").digest("ctool:$id".toByteArray()).joinToString("") { "%02x".format(it) }
    }

    fun deviceName(): String {
        val maker = Build.MANUFACTURER.replaceFirstChar { it.uppercase() }
        return (if (Build.MODEL.startsWith(Build.MANUFACTURER, true)) Build.MODEL else "$maker ${Build.MODEL}").take(100)
    }

    fun valid(license: String, device: String, publicKey: String = PUBLIC_KEY): Boolean = runCatching {
        val (body, signature) = license.split(".").also { require(it.size == 2) }
        val key = KeyFactory.getInstance("EC").generatePublic(X509EncodedKeySpec(Base64.decode(publicKey, Base64.DEFAULT)))
        val genuine = Signature.getInstance("SHA256withECDSA").run {
            initVerify(key)
            update(body.toByteArray())
            verify(Base64.decode(signature, Base64.URL_SAFE))
        }
        genuine && JSONObject(String(Base64.decode(body, Base64.URL_SAFE))).getString("dev") == device
    }.getOrDefault(false)
}
