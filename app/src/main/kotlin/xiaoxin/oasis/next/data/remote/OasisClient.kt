package xiaoxin.oasis.next.data.remote

import java.io.BufferedReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.ConnectException
import java.net.SocketTimeoutException
import java.net.URL
import java.net.UnknownHostException
import java.nio.charset.StandardCharsets
import org.json.JSONArray
import org.json.JSONObject
import xiaoxin.oasis.next.data.crypto.LoginSigner
import xiaoxin.oasis.next.data.crypto.ScoreSigner
import xiaoxin.oasis.next.data.local.AppPrefs
import xiaoxin.oasis.next.data.model.DeviceItem
import xiaoxin.oasis.next.data.model.OrderItem
import xiaoxin.oasis.next.data.model.ScoreMission
import xiaoxin.oasis.next.data.model.ScoreOverview
import xiaoxin.oasis.next.data.model.UserProfile
import xiaoxin.oasis.next.data.model.WalletInfo

data class ApiResult<T>(
    val ok: Boolean,
    val code: Int,
    val message: String,
    val data: T? = null,
)

/** 轻量级纯原生 HTTP 客户端（零第三方网络库，内置 3.1.10 签名协议与服务端校时）。 */
class OasisClient(private val prefs: AppPrefs) {
    companion object {
        private const val BASE_URL = "https://i.ilife798.com/api/v1/"
        private const val TIMEOUT_MS = 15_000
    }

    @Volatile
    private var serverClockOffsetMs: Long = 0L

    private fun serverNowMs(): Long = System.currentTimeMillis() + serverClockOffsetMs

    private fun applyHeaders(conn: HttpURLConnection, includeAuth: Boolean) {
        val ver = prefs.effectiveClientVersion
        conn.setRequestProperty("Content-Type", "application/json")
        conn.setRequestProperty("ApplicationType", "1,1")
        conn.setRequestProperty("versioncode", ver)
        conn.setRequestProperty("User-Agent", "Android_ilife798_$ver")
        conn.setRequestProperty("Accept", "*/*")
        if (includeAuth && prefs.token.isNotBlank()) {
            conn.setRequestProperty("Authorization", prefs.token)
        }
    }

    private fun updateServerOffset(conn: HttpURLConnection) {
        val serverDate = conn.getHeaderFieldDate("Date", 0L)
        if (serverDate > 0L) {
            serverClockOffsetMs = serverDate - System.currentTimeMillis()
        }
    }

    private fun friendlyNetworkError(e: Exception): String = when (e) {
        is UnknownHostException, is ConnectException -> "网络暂不可用，请检查联网权限或稍后重试"
        is SocketTimeoutException -> "连接超时，请检查网络后重试"
        else -> e.message?.takeIf { it.length <= 60 } ?: "网络异常，请稍后重试"
    }

    private fun requestJson(
        method: String,
        path: String,
        body: JSONObject? = null,
        includeAuth: Boolean = true,
    ): ApiResult<JSONObject> {
        var lastError: Exception? = null
        for (attempt in 0 until 3) {
            var conn: HttpURLConnection? = null
            try {
                conn = (URL(BASE_URL + path.trimStart('/')).openConnection() as HttpURLConnection).apply {
                    requestMethod = method
                    connectTimeout = TIMEOUT_MS
                    readTimeout = TIMEOUT_MS
                    applyHeaders(this, includeAuth)
                    if (body != null) {
                        doOutput = true
                        OutputStreamWriter(outputStream, StandardCharsets.UTF_8).use {
                            it.write(body.toString())
                        }
                    }
                }
                updateServerOffset(conn)
                val status = conn.responseCode
                val stream = if (status in 200..299) conn.inputStream else conn.errorStream
                val text = stream?.bufferedReader()?.use(BufferedReader::readText).orEmpty()
                if (status !in 200..299) {
                    return ApiResult(false, status, "网络请求失败（$status）")
                }
                val json = JSONObject(text)
                val code = json.optInt("code", -1)
                val msg = json.optString("msg", "")
                return ApiResult(code == 0, code, msg, json)
            } catch (e: Exception) {
                lastError = e
                val retryable = e is UnknownHostException || e is ConnectException || e is SocketTimeoutException
                if (!retryable || attempt == 2) {
                    return ApiResult(false, -1, friendlyNetworkError(e))
                }
                runCatching { Thread.sleep(700L * (attempt + 1)) }
            } finally {
                conn?.disconnect()
            }
        }
        return ApiResult(false, -1, lastError?.let { friendlyNetworkError(it) } ?: "网络异常，请稍后重试")
    }

    fun fetchCaptcha(scale: Double = 2.0, random: Int = 1234): ByteArray? {
        for (attempt in 0 until 3) {
            var conn: HttpURLConnection? = null
            try {
                conn = (URL("${BASE_URL}acc/captcha?s=$scale&r=$random").openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = TIMEOUT_MS
                    readTimeout = TIMEOUT_MS
                    applyHeaders(this, includeAuth = false)
                }
                updateServerOffset(conn)
                if (conn.responseCode in 200..299) return conn.inputStream.readBytes()
                return null
            } catch (e: Exception) {
                if (attempt < 2 && (e is UnknownHostException || e is ConnectException || e is SocketTimeoutException)) {
                    runCatching { Thread.sleep(700L * (attempt + 1)) }
                } else {
                    return null
                }
            } finally {
                conn?.disconnect()
            }
        }
        return null
    }

    fun sendSmsCode(phone: String, captcha: String): ApiResult<Unit> {
        val body = JSONObject().apply {
            put("un", phone)
            put("captcha", captcha)
        }
        val res = requestJson("POST", "acc/authcode", body, includeAuth = false)
        return ApiResult(res.ok, res.code, res.message)
    }

    fun login(phone: String, smsCode: String): ApiResult<Pair<UserProfile, String>> {
        val sign = LoginSigner.sign(phone = phone, smsCode = smsCode, nowMs = serverNowMs())
        val body = JSONObject().apply {
            put("authCode", smsCode)
            put("un", phone)
        }
        val res = requestJson("POST", "acc/login?sign=$sign", body, includeAuth = false)
        if (!res.ok) return ApiResult(false, res.code, res.message.ifBlank { "登录失败" })
        val data = res.data?.optJSONObject("data") ?: return ApiResult(false, -1, "登录返回为空")
        val token = data.optString("token", "")
        val account = data.optJSONObject("account") ?: data
        val user = UserProfile(
            id = account.optString("id", ""),
            phone = account.optString("phone", phone),
            username = account.optString("name", account.optString("username", "")),
            avatar = account.optString("avatar", "").ifBlank { null },
        )
        return ApiResult(token.isNotBlank(), 0, "登录成功", Pair(user, token))
    }

    fun fetchDevices(): ApiResult<List<DeviceItem>> {
        val res = requestJson("GET", "ui/app/master")
        if (!res.ok) return ApiResult(false, res.code, res.message.ifBlank { "获取设备失败" })
        val data = res.data?.optJSONObject("data")
        val list = mutableListOf<DeviceItem>()
        val favArr = data?.optJSONArray("fav") ?: data?.optJSONArray("devices") ?: JSONArray()
        for (i in 0 until favArr.length()) {
            val o = favArr.optJSONObject(i) ?: continue
            val id = o.optString("id", "").trim()
            if (id.isEmpty()) continue
            val addr = o.optJSONObject("address")?.optString("detail", "").orEmpty()
            list.add(
                DeviceItem(
                    id = id,
                    name = o.optString("name", "").ifBlank { "设备 ${id.takeLast(4)}" },
                    location = addr,
                    online = o.optInt("online", 1) != 0,
                    favorite = true,
                ),
            )
        }
        return ApiResult(true, 0, "", list)
    }

    fun startDevice(deviceId: String): ApiResult<Unit> {
        val res = requestJson("GET", "dev/start?did=$deviceId&upgrade=true&ptype=91&rcp=false")
        return ApiResult(res.ok, res.code, res.message)
    }

    fun stopDevice(deviceId: String): ApiResult<Unit> {
        val res = requestJson("GET", "dev/end?did=$deviceId&rcp=false")
        return ApiResult(res.ok, res.code, res.message)
    }

    fun fetchWallets(): ApiResult<List<WalletInfo>> {
        val res = requestJson("GET", "acc/wallet")
        if (!res.ok) return ApiResult(false, res.code, res.message.ifBlank { "获取钱包失败" })
        val data = res.data?.optJSONObject("data")
        val arr = data?.optJSONArray("wallets") ?: res.data?.optJSONArray("data") ?: JSONArray()
        val list = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    WalletInfo(
                        id = o.optString("id", ""),
                        name = o.optString("name", "钱包"),
                        balance = o.optDouble("balance", 0.0),
                        giftBalance = o.optDouble("giftBalance", o.optDouble("gift", 0.0)),
                    ),
                )
            }
        }
        return ApiResult(true, 0, "", list)
    }

    fun fetchOrders(status: Int? = null, page: Int = 0, size: Int = 30): ApiResult<List<OrderItem>> {
        val statusParam = if (status != null) "&status=$status" else ""
        val res = requestJson("GET", "bill/lst-owner?page=$page&size=$size&hasCount=1$statusParam")
        if (!res.ok) return ApiResult(false, res.code, res.message.ifBlank { "获取订单失败" })
        val arr = res.data?.optJSONArray("data") ?: JSONArray()
        val list = buildList {
            for (i in 0 until arr.length()) {
                val o = arr.optJSONObject(i) ?: continue
                add(
                    OrderItem(
                        id = o.optString("id", ""),
                        category = o.optString("cata", ""),
                        status = o.optInt("status", 1),
                        payment = o.optDouble("payment", 0.0),
                        message = o.optString("msg", o.optString("message", "")),
                        createTime = o.optString("ctime", o.optString("createTime", "")),
                    ),
                )
            }
        }
        return ApiResult(true, 0, "", list)
    }

    fun fetchScoreOverview(): ApiResult<ScoreOverview> {
        val res = requestJson("GET", "acc/score/overview")
        if (!res.ok) return ApiResult(false, res.code, res.message.ifBlank { "获取积分失败" })
        val data = res.data?.optJSONObject("data") ?: JSONObject()
        val missionsArr = data.optJSONArray("missions") ?: JSONArray()
        val missions = buildList {
            for (i in 0 until missionsArr.length()) {
                val o = missionsArr.optJSONObject(i) ?: continue
                add(
                    ScoreMission(
                        id = o.optString("id", ""),
                        refId = o.optString("refId", o.optString("adId", "")),
                        name = o.optString("name", "积分任务"),
                        score = o.optInt("score", 0),
                        limit = o.optInt("limit", 1),
                        doneToday = o.optInt("done", 0),
                    ),
                )
            }
        }
        val overview = ScoreOverview(
            score = data.optInt("score", 0),
            signedInToday = data.optBoolean("signedIn", false),
            missions = missions,
        )
        return ApiResult(true, 0, "", overview)
    }

    fun submitScoreMission(mission: ScoreMission, uid: String): ApiResult<Int> {
        val sign = ScoreSigner.sign(
            adId = mission.refId,
            token = prefs.token,
            uid = uid,
            nowMs = serverNowMs(),
        )
        val body = JSONObject().apply {
            put("adId", mission.refId)
            put("uid", uid)
        }
        val res = requestJson("POST", "acc/score/score-send?sign=$sign", body)
        val gained = res.data?.optJSONObject("data")?.optInt("score", mission.score) ?: 0
        return ApiResult(res.ok, res.code, res.message.ifBlank { if (res.ok) "请求成功" else "执行失败" }, gained)
    }
}
