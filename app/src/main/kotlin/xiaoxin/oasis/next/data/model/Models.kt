package xiaoxin.oasis.next.data.model

data class UserProfile(
    val id: String = "",
    val phone: String = "",
    val username: String = "",
    val avatar: String? = null,
) {
    val displayName: String get() = username.ifBlank { phone.ifBlank { "Oasis 用户" } }
    val maskedPhone: String
        get() = if (phone.length >= 7) {
            "${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}"
        } else {
            phone
        }
}

data class SavedAccount(
    val id: String,
    val phone: String,
    val username: String,
    val token: String,
    val lastUsedMs: Long,
) {
    val displayName: String get() = username.ifBlank { phone }
    val maskedPhone: String
        get() = if (phone.length >= 7) {
            "${phone.substring(0, 3)}****${phone.substring(phone.length - 4)}"
        } else {
            phone
        }
}

data class DeviceItem(
    val id: String,
    val name: String,
    val location: String = "",
    val online: Boolean = true,
    val favorite: Boolean = false,
)

data class WalletInfo(
    val id: String = "",
    val name: String = "默认钱包",
    val balance: Double = 0.0,
    val giftBalance: Double = 0.0,
) {
    val totalBalance: Double get() = balance + giftBalance
}

data class OrderItem(
    val id: String,
    val category: String,
    val status: Int,
    val payment: Double,
    val message: String,
    val createTime: String,
) {
    val statusLabel: String
        get() = when (status) {
            1 -> "未付款"
            2 -> "待确认"
            3 -> "已付款"
            4 -> "失败"
            9 -> "已取消"
            else -> "状态 $status"
        }
}

data class ScoreMission(
    val id: String,
    val refId: String,
    val name: String,
    val score: Int,
    val limit: Int,
    val doneToday: Int = 0,
) {
    val remaining: Int get() = (limit - doneToday).coerceAtLeast(0)
}

data class ScoreOverview(
    val score: Int = 0,
    val signedInToday: Boolean = false,
    val missions: List<ScoreMission> = emptyList(),
)

data class ScoreLogEntry(
    val timeMs: Long,
    val title: String,
    val success: Boolean,
    val verifiedDelta: Int? = null,
    val message: String = "",
) {
    val verificationBadge: String
        get() = when {
            !success -> "失败"
            verifiedDelta == null -> "待核验"
            verifiedDelta > 0 -> "已核验 +$verifiedDelta"
            else -> "异常未到账"
        }
}

data class ThemeConfig(
    val mode: String = "system", // "system" | "light" | "dark"
    val amoledDark: Boolean = false,
    val seedColor: Int = 0xFF0284C7.toInt(),
    val surfaceStyle: String = "soft", // "soft" | "outlined" | "glass"
    val cardRadiusDp: Float = 18f,
)
