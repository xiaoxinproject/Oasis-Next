package xiaoxin.oasis.next.data.crypto

import java.nio.charset.StandardCharsets

/** 积分奖励提交签名（服务端协议 3.1.10）。 */
object ScoreSigner {
    private const val WINDOW_MS = 30_000L
    private const val OCT_KEY_PREFIX = "Ys3yx=j7"
    private const val SCORE_SEND_PATH = "/api/v1/acc/score/score-send"

    fun windowValue(nowMs: Long): Long = (nowMs / WINDOW_MS) * 30L

    fun tail8(value: String): String =
        if (value.length <= 8) value else value.substring(value.length - 8)

    fun normalizeAdId(adId: String): String {
        val parts = adId.split('&')
        return parts.sortedBy { it.substringBefore('=') }.joinToString("&")
    }

    fun pathToken(path: String = SCORE_SEND_PATH): String {
        val digits = path.trim().lowercase().replace(Regex("[^a-z0-9]"), "")
        val padded = digits.padStart(8, '0')
        return padded.substring(padded.length - 8)
    }

    private fun pad8TakeLast8(value: String): String {
        val padded = value.padStart(8, '0')
        return padded.substring(padded.length - 8)
    }

    private fun middle8(token: String): String {
        val start = ((token.length - 8) / 2).coerceIn(0, token.length)
        val end = (start + 8).coerceIn(0, token.length)
        return token.substring(start, end)
    }

    fun sign(adId: String, token: String, uid: String, nowMs: Long): String {
        val bucket = windowValue(nowMs)
        val payload = "${normalizeAdId(adId)}$bucket${tail8(token)}${tail8(uid)}"
        val key = "$OCT_KEY_PREFIX${pad8TakeLast8(bucket.toString())}${middle8(token)}${pathToken()}"
        return Blake3Keyed.keyedHashHex(
            key.toByteArray(StandardCharsets.UTF_8),
            payload.toByteArray(StandardCharsets.UTF_8),
        ).substring(0, 32)
    }
}
