package xiaoxin.oasis.next.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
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
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import top.yukonga.miuix.kmp.basic.ButtonDefaults
import top.yukonga.miuix.kmp.basic.Text
import top.yukonga.miuix.kmp.basic.TextButton
import top.yukonga.miuix.kmp.basic.TextField
import top.yukonga.miuix.kmp.basic.TopAppBar
import top.yukonga.miuix.kmp.preference.SwitchPreference
import top.yukonga.miuix.kmp.theme.MiuixTheme
import xiaoxin.oasis.next.state.OasisUiState
import xiaoxin.oasis.next.state.OasisViewModel
import xiaoxin.oasis.next.ui.components.OasisCard

@Composable
fun SettingsScreen(viewModel: OasisViewModel, state: OasisUiState) {
    val seedPresets = listOf(
        0xFF0284C7.toInt(),
        0xFF0EA5E9.toInt(),
        0xFF10B981.toInt(),
        0xFF8B5CF6.toInt(),
        0xFFF59E0B.toInt(),
    )
    var versionDraft by remember(state.customClientVersion) {
        mutableStateOf(state.customClientVersion)
    }

    Column(modifier = Modifier.fillMaxSize()) {
        TopAppBar(title = "设置")

        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            // 外观与材质（同步桌面小组件）
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Text("外观与材质（实时同步桌面卡片）", fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(10.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf("system" to "跟随系统", "light" to "浅色", "dark" to "深色").forEach { (key, label) ->
                            TextButton(
                                text = label,
                                onClick = { viewModel.updateTheme { it.copy(mode = key) } },
                                colors = if (state.themeConfig.mode == key) ButtonDefaults.textButtonColorsPrimary() else ButtonDefaults.textButtonColors(),
                                modifier = Modifier.weight(1f),
                            )
                        }
                    }
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf("soft" to "柔和", "outlined" to "描边", "glass" to "玻璃").forEach { (key, label) ->
                            TextButton(
                                text = label,
                                onClick = { viewModel.updateTheme { it.copy(surfaceStyle = key) } },
                                colors = if (state.themeConfig.surfaceStyle == key) ButtonDefaults.textButtonColorsPrimary() else ButtonDefaults.textButtonColors(),
                                modifier = Modifier.weight(1f),
                            )
                        }
                    }
                    Spacer(Modifier.height(12.dp))
                    Row(
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text("主色", fontSize = 13.sp, color = MiuixTheme.colorScheme.onSurfaceVariantSummary)
                        seedPresets.forEach { argb ->
                            val selected = state.themeConfig.seedColor == argb
                            Box(
                                modifier = Modifier
                                    .size(28.dp)
                                    .clip(CircleShape)
                                    .background(Color(argb))
                                    .border(
                                        width = if (selected) 2.5.dp else 0.dp,
                                        color = if (selected) MiuixTheme.colorScheme.onSurface else Color.Transparent,
                                        shape = CircleShape,
                                    )
                                    .clickable { viewModel.updateTheme { it.copy(seedColor = argb) } },
                            )
                        }
                    }
                    Spacer(Modifier.height(8.dp))
                    SwitchPreference(
                        title = "OLED 纯黑深色",
                        checked = state.themeConfig.amoledDark,
                        onCheckedChange = { v -> viewModel.updateTheme { it.copy(amoledDark = v) } },
                    )
                }
            }

            // 桌面小组件与磁贴
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Text("桌面小组件与防误触", fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(10.dp))
                    TextButton(
                        text = "添加 4×1 饮水卡片到桌面",
                        onClick = { viewModel.pinWidget() },
                        colors = ButtonDefaults.textButtonColorsPrimary(),
                        modifier = Modifier.fillMaxWidth(),
                    )
                    Spacer(Modifier.height(8.dp))
                    SwitchPreference(
                        title = "小组件防误触（3秒双击启动）",
                        checked = state.antiMisclick,
                        onCheckedChange = { viewModel.setAntiMisclick(it) },
                    )
                }
            }

            // 提醒与预警
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Text("余额预警", fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                    Spacer(Modifier.height(6.dp))
                    SwitchPreference(
                        title = "低余额通知（低于 ¥${"%.1f".format(state.lowBalanceThreshold)}）",
                        checked = state.lowBalanceEnabled,
                        onCheckedChange = { viewModel.setLowBalance(it, state.lowBalanceThreshold) },
                    )
                }
            }

            // 客户端版本号覆盖
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Text(
                        text = "伪装客户端版本号（当前：${state.clientVersion}）",
                        fontSize = 14.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Spacer(Modifier.height(8.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        TextField(
                            value = versionDraft,
                            onValueChange = { versionDraft = it },
                            label = "留空恢复自动策略",
                            modifier = Modifier.weight(1f),
                        )
                        TextButton(
                            text = "应用",
                            onClick = { viewModel.setCustomClientVersion(versionDraft) },
                        )
                    }
                }
            }

            // 关于与退出
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Text(
                        text = "Oasis-Next v3.0.0 · xiaoxin.oasis.next · arm64-v8a",
                        fontSize = 13.sp,
                        color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                    )
                    Spacer(Modifier.height(10.dp))
                    TextButton(
                        text = "退出当前账号",
                        onClick = { viewModel.logout() },
                        modifier = Modifier.fillMaxWidth(),
                    )
                }
            }

            item { Spacer(Modifier.height(16.dp)) }
        }
    }
}
