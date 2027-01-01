package xiaoxin.oasis.next.state

import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import xiaoxin.oasis.next.MainActivity
import xiaoxin.oasis.next.OasisApp
import xiaoxin.oasis.next.R
import xiaoxin.oasis.next.data.model.DeviceItem
import xiaoxin.oasis.next.data.model.OrderItem
import xiaoxin.oasis.next.data.model.SavedAccount
import xiaoxin.oasis.next.data.model.ScoreLogEntry
import xiaoxin.oasis.next.data.model.ScoreMission
import xiaoxin.oasis.next.data.model.ScoreOverview
import xiaoxin.oasis.next.data.model.ThemeConfig
import xiaoxin.oasis.next.data.model.UserProfile
import xiaoxin.oasis.next.data.model.WalletInfo
import xiaoxin.oasis.next.widget.WaterMonitorService
import xiaoxin.oasis.next.widget.WidgetPinHelper

data class OasisUiState(
    val isLoggedIn: Boolean = false,
    val user: UserProfile = UserProfile(),
    val accounts: List<SavedAccount> = emptyList(),
    val devices: List<DeviceItem> = emptyList(),
    val defaultWidgetDeviceId: String = "",
    val wallets: List<WalletInfo> = emptyList(),
    val orders: List<OrderItem> = emptyList(),
    val flaggedOrderIds: Set<String> = emptySet(),
    val scoreOverview: ScoreOverview = ScoreOverview(),
    val scoreLogs: List<ScoreLogEntry> = emptyList(),
    val scoreAuthValid: Boolean? = null,
    val waterAuthValid: Boolean? = null,
    val scoreRiskAccepted: Boolean = false,
    val themeConfig: ThemeConfig = ThemeConfig(),
    val antiMisclick: Boolean = false,
    val lowBalanceEnabled: Boolean = true,
    val lowBalanceThreshold: Double = 5.0,
    val clientVersion: String = "3.1.11",
    val customClientVersion: String = "",
    val captchaBytes: ByteArray? = null,
    val isLoading: Boolean = false,
    val autoQueueRunning: Boolean = false,
    val autoQueueStatus: String = "",
    val countdownLabel: String? = null,
    val countdownSecondsLeft: Int = 0,
    val toastMessage: String? = null,
) {
    val totalBalance: Double get() = wallets.sumOf { it.totalBalance }
}

class OasisViewModel(application: Application) : AndroidViewModel(application) {
    private val app = application as OasisApp
    private val prefs = app.prefs
    private val client = app.client

    private val _state = MutableStateFlow(
        OasisUiState(
            isLoggedIn = prefs.token.isNotBlank(),
            user = prefs.loadUser(),
            accounts = prefs.loadAccounts(),
            defaultWidgetDeviceId = prefs.defaultWidgetDeviceId(),
            flaggedOrderIds = prefs.loadFlaggedOrderIds(),
            scoreRiskAccepted = prefs.scoreRiskAccepted,
            themeConfig = prefs.loadThemeConfig(),
            antiMisclick = prefs.antiMisclick,
            lowBalanceEnabled = prefs.lowBalanceEnabled,
            lowBalanceThreshold = prefs.lowBalanceThreshold,
            clientVersion = prefs.effectiveClientVersion,
            customClientVersion = prefs.customClientVersion,
        ),
    )
    val state: StateFlow<OasisUiState> = _state.asStateFlow()

    private var countdownJob: Job? = null
    private var autoQueueJob: Job? = null

    init {
        if (_state.value.isLoggedIn) {
            refreshAll()
        } else {
            refreshCaptcha()
        }
    }

    fun consumeToast() {
        _state.update { it.copy(toastMessage = null) }
    }

    private fun toast(msg: String) {
        _state.update { it.copy(toastMessage = msg) }
    }

    fun refreshCaptcha() {
        viewModelScope.launch {
            val bytes = withContext(Dispatchers.IO) {
                client.fetchCaptcha(random = (1000..9999).random())
            }
            _state.update { it.copy(captchaBytes = bytes) }
        }
    }

    fun sendSms(phone: String, captcha: String) {
        viewModelScope.launch {
            val res = withContext(Dispatchers.IO) { client.sendSmsCode(phone, captcha) }
            toast(if (res.ok) "验证码已发送" else res.message.ifBlank { "发送失败" })
        }
    }

    fun login(phone: String, smsCode: String) {
        viewModelScope.launch {
            _state.update { it.copy(isLoading = true) }
            val res = withContext(Dispatchers.IO) { client.login(phone, smsCode) }
            if (res.ok && res.data != null) {
                val (user, token) = res.data
                prefs.token = token
                prefs.saveUser(user)
                prefs.upsertAccount(user, token)
                _state.update {
                    it.copy(
                        isLoggedIn = true,
                        user = user,
                        accounts = prefs.loadAccounts(),
                        isLoading = false,
                        toastMessage = "登录成功",
                    )
                }
                refreshAll()
            } else {
                _state.update { it.copy(isLoading = false, toastMessage = res.message.ifBlank { "登录失败" }) }
            }
        }
    }

    fun logout() {
        prefs.clearSession()
        _state.update {
            it.copy(
                isLoggedIn = false,
                user = UserProfile(),
                devices = emptyList(),
                wallets = emptyList(),
                orders = emptyList(),
                scoreOverview = ScoreOverview(),
                scoreLogs = emptyList(),
                scoreAuthValid = null,
                waterAuthValid = null,
            )
        }
        refreshCaptcha()
    }

    fun switchAccount(account: SavedAccount) {
        val user = UserProfile(id = account.id, phone = account.phone, username = account.username)
        prefs.token = account.token
        prefs.saveUser(user)
        prefs.upsertAccount(user, account.token)
        _state.update {
            it.copy(
                isLoggedIn = true,
                user = user,
                accounts = prefs.loadAccounts(),
                toastMessage = "已切换到 ${account.displayName}",
            )
        }
        refreshAll()
    }

    fun removeAccount(id: String) {
        prefs.removeAccount(id)
        _state.update { it.copy(accounts = prefs.loadAccounts()) }
    }

    fun refreshAll() {
        viewModelScope.launch {
            _state.update { it.copy(isLoading = true) }
            val (devRes, walletRes, orderRes, scoreRes) = withContext(Dispatchers.IO) {
                Quadruple(
                    client.fetchDevices(),
                    client.fetchWallets(),
                    client.fetchOrders(),
                    client.fetchScoreOverview(),
                )
            }
            if (devRes.ok && devRes.data != null) {
                prefs.syncDevicesToWidget(devRes.data)
            }
            val wallets = if (walletRes.ok && walletRes.data != null) walletRes.data else _state.value.wallets
            val total = wallets.sumOf { it.totalBalance }
            if (walletRes.ok) {
                prefs.saveLastBalance(total)
                if (_state.value.lowBalanceEnabled && total < _state.value.lowBalanceThreshold) {
                    postLocalNotification(
                        5101,
                        "余额不足提醒",
                        "当前钱包余额 ¥${"%.2f".format(total)}，低于阈值 ¥${"%.1f".format(_state.value.lowBalanceThreshold)}",
                    )
                }
            }
            _state.update {
                it.copy(
                    isLoading = false,
                    devices = devRes.data ?: it.devices,
                    defaultWidgetDeviceId = prefs.defaultWidgetDeviceId(),
                    wallets = wallets,
                    orders = orderRes.data ?: it.orders,
                    scoreOverview = scoreRes.data ?: it.scoreOverview,
                    waterAuthValid = devRes.ok,
                    scoreAuthValid = scoreRes.ok,
                )
            }
        }
    }

    fun startDevice(device: DeviceItem) {
        prefs.setDefaultWidgetDevice(device)
        val code = WaterMonitorService.start(app, device.id)
        val msg = when (code) {
            WaterMonitorService.RESULT_STARTED -> "正在启动 ${device.name}"
            WaterMonitorService.RESULT_ALREADY_RUNNING -> "已有接水会话正在监测"
            WaterMonitorService.RESULT_NOT_READY -> "请先登录并选择设备"
            else -> "启动失败，请稍后重试"
        }
        _state.update { it.copy(defaultWidgetDeviceId = device.id, toastMessage = msg) }
    }

    fun stopDevice(device: DeviceItem) {
        viewModelScope.launch {
            WaterMonitorService.requestStop(app)
            val res = withContext(Dispatchers.IO) { client.stopDevice(device.id) }
            toast(if (res.ok) "已发送停止指令" else res.message.ifBlank { "停止失败" })
        }
    }

    fun bindWidgetDevice(device: DeviceItem) {
        prefs.setDefaultWidgetDevice(device)
        _state.update { it.copy(defaultWidgetDeviceId = device.id, toastMessage = "已设为桌面卡片默认设备") }
    }

    fun pinWidget() {
        val ok = WidgetPinHelper.requestPin(app)
        if (!ok) {
            toast("请在桌面小组件列表中搜索 Oasis-Next 手动添加")
        }
    }

    fun toggleFlagOrder(orderId: String) {
        val next = _state.value.flaggedOrderIds.toMutableSet()
        if (!next.add(orderId)) next.remove(orderId)
        prefs.saveFlaggedOrderIds(next)
        _state.update { it.copy(flaggedOrderIds = next) }
    }

    fun acceptScoreRisk() {
        prefs.scoreRiskAccepted = true
        _state.update { it.copy(scoreRiskAccepted = true) }
    }

    fun runScoreMission(mission: ScoreMission) {
        viewModelScope.launch {
            val before = _state.value.scoreOverview.score
            val res = withContext(Dispatchers.IO) {
                client.submitScoreMission(mission, _state.value.user.id)
            }
            val refreshed = withContext(Dispatchers.IO) { client.fetchScoreOverview() }
            val after = refreshed.data?.score ?: before
            val delta = if (res.ok) after - before else null
            val entry = ScoreLogEntry(
                timeMs = System.currentTimeMillis(),
                title = mission.name,
                success = res.ok,
                verifiedDelta = delta,
                message = res.message,
            )
            _state.update {
                it.copy(
                    scoreOverview = refreshed.data ?: it.scoreOverview,
                    scoreAuthValid = refreshed.ok,
                    scoreLogs = (listOf(entry) + it.scoreLogs).take(100),
                    toastMessage = "${mission.name}：${entry.verificationBadge}",
                )
            }
        }
    }

    fun toggleAutoScoreQueue() {
        if (_state.value.autoQueueRunning) {
            autoQueueJob?.cancel()
            autoQueueJob = null
            _state.update { it.copy(autoQueueRunning = false, autoQueueStatus = "已手动停止") }
            return
        }
        autoQueueJob = viewModelScope.launch {
            _state.update { it.copy(autoQueueRunning = true, autoQueueStatus = "准备执行…") }
            var failures = 0
            while (true) {
                val next = _state.value.scoreOverview.missions.firstOrNull { it.remaining > 0 }
                if (next == null) {
                    _state.update { it.copy(autoQueueRunning = false, autoQueueStatus = "全部任务已完成") }
                    break
                }
                _state.update { it.copy(autoQueueStatus = "正在执行「${next.name}」…") }
                val before = _state.value.scoreOverview.score
                val res = withContext(Dispatchers.IO) {
                    client.submitScoreMission(next, _state.value.user.id)
                }
                val refreshed = withContext(Dispatchers.IO) { client.fetchScoreOverview() }
                val delta = if (res.ok) (refreshed.data?.score ?: before) - before else null
                val entry = ScoreLogEntry(System.currentTimeMillis(), next.name, res.ok, delta, res.message)
                _state.update {
                    it.copy(
                        scoreOverview = refreshed.data ?: it.scoreOverview,
                        scoreLogs = (listOf(entry) + it.scoreLogs).take(100),
                    )
                }
                if (res.ok) {
                    failures = 0
                } else {
                    failures++
                    if (failures >= 3) {
                        _state.update {
                            it.copy(
                                autoQueueRunning = false,
                                autoQueueStatus = "连续失败 3 次已自动熔断：${res.message}",
                            )
                        }
                        break
                    }
                }
                delay(30_000L)
            }
        }
    }

    fun startCountdown(label: String, minutes: Int) {
        countdownJob?.cancel()
        val totalSec = minutes * 60
        _state.update { it.copy(countdownLabel = label, countdownSecondsLeft = totalSec, toastMessage = "已开启 $minutes 分钟提醒") }
        countdownJob = viewModelScope.launch {
            var left = totalSec
            while (left > 0) {
                delay(1_000L)
                left--
                _state.update { it.copy(countdownSecondsLeft = left) }
            }
            postLocalNotification(5102, "${label}倒计时结束", "预设的 $minutes 分钟已到，请及时查看设备。")
            _state.update { it.copy(countdownLabel = null, countdownSecondsLeft = 0) }
        }
    }

    fun cancelCountdown() {
        countdownJob?.cancel()
        countdownJob = null
        _state.update { it.copy(countdownLabel = null, countdownSecondsLeft = 0) }
    }

    fun updateTheme(transform: (ThemeConfig) -> ThemeConfig) {
        val next = transform(_state.value.themeConfig)
        prefs.saveThemeConfig(next)
        _state.update { it.copy(themeConfig = next) }
    }

    fun setAntiMisclick(enabled: Boolean) {
        prefs.antiMisclick = enabled
        _state.update { it.copy(antiMisclick = enabled) }
    }

    fun setLowBalance(enabled: Boolean, threshold: Double) {
        prefs.lowBalanceEnabled = enabled
        prefs.lowBalanceThreshold = threshold
        _state.update { it.copy(lowBalanceEnabled = enabled, lowBalanceThreshold = threshold) }
    }

    fun setCustomClientVersion(version: String) {
        prefs.customClientVersion = version
        _state.update {
            it.copy(
                customClientVersion = prefs.customClientVersion,
                clientVersion = prefs.effectiveClientVersion,
                toastMessage = if (version.isBlank()) "已恢复自动版本策略" else "已覆盖版本号为 $version",
            )
        }
    }

    private fun postLocalNotification(id: Int, title: String, body: String) {
        val channelId = "oasis_general_alerts"
        val manager = app.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && manager.getNotificationChannel(channelId) == null) {
            manager.createNotificationChannel(
                NotificationChannel(channelId, "提醒与预警", NotificationManager.IMPORTANCE_DEFAULT),
            )
        }
        val pi = PendingIntent.getActivity(
            app,
            id,
            Intent(app, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val n = NotificationCompat.Builder(app, channelId)
            .setSmallIcon(R.drawable.ic_water_drop)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(pi)
            .setAutoCancel(true)
            .build()
        manager.notify(id, n)
    }

    private data class Quadruple<A, B, C, D>(val a: A, val b: B, val c: C, val d: D)
}
