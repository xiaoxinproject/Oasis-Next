package xiaoxin.oasis.next.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import top.yukonga.miuix.kmp.basic.ButtonDefaults
import top.yukonga.miuix.kmp.basic.Icon
import top.yukonga.miuix.kmp.basic.Text
import top.yukonga.miuix.kmp.basic.TextButton
import top.yukonga.miuix.kmp.basic.TopAppBar
import top.yukonga.miuix.kmp.theme.MiuixTheme
import xiaoxin.oasis.next.data.model.DeviceItem
import xiaoxin.oasis.next.state.OasisUiState
import xiaoxin.oasis.next.state.OasisViewModel
import xiaoxin.oasis.next.ui.components.DeviceCategoryHelper
import xiaoxin.oasis.next.ui.components.OasisCard
import xiaoxin.oasis.next.ui.components.StatusBadge
import xiaoxin.oasis.next.ui.theme.LocalAccentColor

@Composable
fun DevicesScreen(viewModel: OasisViewModel, state: OasisUiState) {
    val accent = LocalAccentColor.current

    Column(modifier = Modifier.fillMaxSize()) {
        TopAppBar(
            title = "设备",
            actions = {
                TextButton(text = "刷新", onClick = { viewModel.refreshAll() })
            },
        )

        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            if (state.countdownLabel != null && state.countdownSecondsLeft > 0) {
                item {
                    val m = state.countdownSecondsLeft / 60
                    val s = state.countdownSecondsLeft % 60
                    OasisCard(modifier = Modifier.fillMaxWidth()) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween,
                        ) {
                            Text(
                                text = "${state.countdownLabel} · 剩余 %02d:%02d".format(m, s),
                                fontSize = 14.sp,
                                fontWeight = FontWeight.Medium,
                                color = accent,
                            )
                            TextButton(text = "取消", onClick = { viewModel.cancelCountdown() })
                        }
                    }
                }
            }

            if (state.devices.isEmpty()) {
                item {
                    OasisCard(modifier = Modifier.fillMaxWidth()) {
                        Text(
                            text = if (state.isLoading) "正在同步设备…" else "暂无收藏设备，请在原厂收藏或稍后下拉刷新",
                            fontSize = 14.sp,
                            color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                        )
                    }
                }
            } else {
                items(state.devices, key = { it.id }) { device ->
                    DeviceCard(
                        device = device,
                        isDefaultWidget = device.id == state.defaultWidgetDeviceId,
                        accent = accent,
                        onStart = { viewModel.startDevice(device) },
                        onStop = { viewModel.stopDevice(device) },
                        onPinDefault = { viewModel.bindWidgetDevice(device) },
                        onStartTimer = { label, mins -> viewModel.startCountdown(label, mins) },
                    )
                }
            }

            item { Spacer(Modifier.height(12.dp)) }
        }
    }
}

@Composable
private fun DeviceCard(
    device: DeviceItem,
    isDefaultWidget: Boolean,
    accent: Color,
    onStart: () -> Unit,
    onStop: () -> Unit,
    onPinDefault: () -> Unit,
    onStartTimer: (String, Int) -> Unit,
) {
    val category = DeviceCategoryHelper.detect(device.name, device.location)
    OasisCard(modifier = Modifier.fillMaxWidth()) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(
                modifier = Modifier
                    .size(42.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(accent.copy(alpha = 0.14f)),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = category.icon,
                    contentDescription = category.label,
                    tint = accent,
                    modifier = Modifier.size(22.dp),
                )
            }
            Spacer(Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                ) {
                    Text(
                        text = device.name,
                        fontSize = 15.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = MiuixTheme.colorScheme.onSurface,
                    )
                    StatusBadge(
                        text = category.label,
                        color = accent,
                    )
                    if (isDefaultWidget) {
                        StatusBadge(text = "桌面默认", color = Color(0xFF16A34A))
                    }
                }
                Spacer(Modifier.height(2.dp))
                Text(
                    text = buildString {
                        if (device.location.isNotBlank()) append("${device.location} · ")
                        append(if (device.online) "在线" else "离线")
                    },
                    fontSize = 12.sp,
                    color = if (device.online) Color(0xFF16A34A) else MiuixTheme.colorScheme.onSurfaceVariantSummary,
                )
            }
        }
        Spacer(Modifier.height(12.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            TextButton(
                text = "启动",
                onClick = onStart,
                colors = ButtonDefaults.textButtonColorsPrimary(),
                modifier = Modifier.weight(1f),
            )
            TextButton(
                text = "停止",
                onClick = onStop,
                modifier = Modifier.weight(1f),
            )
            TextButton(
                text = "${category.defaultMinutes}分提醒",
                onClick = { onStartTimer("${category.label}（${device.name}）", category.defaultMinutes) },
            )
            if (!isDefaultWidget) {
                TextButton(text = "设默认", onClick = onPinDefault)
            }
        }
    }
}
