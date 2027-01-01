package xiaoxin.oasis.next.data.crypto

import java.nio.charset.StandardCharsets

/** 短信登录签名（服务端协议 3.1.10）。 */
object LoginSigner {
    private const val WINDOW_MS = 30_000L
    private const val OCT_KEY_PREFIX = "Ys3yx=j7"
    private const val LOGIN_PATH = "/api/v1/acc/login"

    fun windowValue(nowMs: Long): Long = (nowMs / WINDOW_MS) * 30L

    fun pathToken(path: String = LOGIN_PATH): String {
        val digits = path.trim().lowercase().replace(Regex("[^a-z0-9]"), "")
        val padded = digits.padStart(8, '0')
        return padded.substring(padded.length - 8)
    }

    private fun pad8TakeLast8(value: String): String {
        val padded = value.padStart(8, '0')
        return padded.substring(padded.length - 8)
    }

    private fun middle8(value: String): String {
        val start = ((value.length - 8) / 2).coerceIn(0, value.length)
        val end = (start + 8).coerceIn(0, value.length)
        return value.substring(start, end)
    }

    fun sign(phone: String, smsCode: String, nowMs: Long): String {
        val bucket = windowValue(nowMs)
        val payload = "authCode=$smsCode&un=$phone"
        val key = "$OCT_KEY_PREFIX${pad8TakeLast8(bucket.toString())}${middle8(phone)}${pathToken()}"
        return Blake3Keyed.keyedHashHex(
            key.toByteArray(StandardCharsets.UTF_8),
            payload.toByteArray(StandardCharsets.UTF_8),
        ).substring(0, 32)
    }
}
