package xiaoxin.oasis.next.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import top.yukonga.miuix.kmp.basic.ButtonDefaults
import top.yukonga.miuix.kmp.basic.Text
import top.yukonga.miuix.kmp.basic.TextButton
import top.yukonga.miuix.kmp.basic.TopAppBar
import top.yukonga.miuix.kmp.theme.MiuixTheme
import xiaoxin.oasis.next.state.OasisUiState
import xiaoxin.oasis.next.state.OasisViewModel
import xiaoxin.oasis.next.ui.components.OasisCard
import xiaoxin.oasis.next.ui.components.StatusBadge
import xiaoxin.oasis.next.ui.theme.LocalAccentColor

@Composable
fun ScoreScreen(
    viewModel: OasisViewModel,
    state: OasisUiState,
    onBack: () -> Unit,
) {
    val accent = LocalAccentColor.current

    Column(modifier = Modifier.fillMaxSize()) {
        TopAppBar(
            title = "积分任务",
            navigationIcon = {
                TextButton(text = "返回", onClick = onBack)
            },
            actions = {
                TextButton(text = "刷新", onClick = { viewModel.refreshAll() })
            },
        )

        if (!state.scoreRiskAccepted) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(16.dp),
                verticalArrangement = Arrangement.Center,
            ) {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Text(
                        text = "积分任务风险提示",
                        fontSize = 18.sp,
                        fontWeight = FontWeight.Bold,
                        color = MiuixTheme.colorScheme.onSurface,
                    )
                    Spacer(Modifier.height(10.dp))
                    Text(
                        text = "第三方积分任务存在账号受限、积分冻结/扣除或接口返回成功但未实际到账的风险。" +
                            "应用会在每次执行前后核验真实积分变化，连续失败 3 次会自动熔断停止。",
                        fontSize = 14.sp,
                        color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                    )
                    Spacer(Modifier.height(16.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        TextButton(
                            text = "返回",
                            onClick = onBack,
                            modifier = Modifier.weight(1f),
                        )
                        TextButton(
                            text = "我已了解风险",
                            onClick = { viewModel.acceptScoreRisk() },
                            colors = ButtonDefaults.textButtonColorsPrimary(),
                            modifier = Modifier.weight(1f),
                        )
                    }
                }
            }
            return
        }

        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column {
                            Text("当前积分", fontSize = 13.sp, color = MiuixTheme.colorScheme.onSurfaceVariantSummary)
                            Text(
                                text = "${state.scoreOverview.score}",
                                fontSize = 30.sp,
                                fontWeight = FontWeight.Bold,
                                color = accent,
                            )
                        }
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            StatusBadge(
                                text = if (state.waterAuthValid == true) "用水端正常" else "用水端待检",
                                color = if (state.waterAuthValid == true) Color(0xFF16A34A) else Color(0xFFF59E0B),
                            )
                            StatusBadge(
                                text = if (state.scoreAuthValid == true) "积分端正常" else "积分端待检",
                                color = if (state.scoreAuthValid == true) Color(0xFF16A34A) else Color(0xFFDC2626),
                            )
                        }
                    }
                    Spacer(Modifier.height(12.dp))
                    TextButton(
                        text = if (state.autoQueueRunning) "停止自动队列" else "一键执行剩余任务",
                        onClick = { viewModel.toggleAutoScoreQueue() },
                        colors = ButtonDefaults.textButtonColorsPrimary(),
                        modifier = Modifier.fillMaxWidth(),
                    )
                    if (state.autoQueueStatus.isNotBlank()) {
                        Spacer(Modifier.height(6.dp))
                        Text(
                            text = state.autoQueueStatus,
                            fontSize = 12.sp,
                            color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                        )
                    }
                }
            }

            items(state.scoreOverview.missions, key = { it.id.ifBlank { it.name } }) { mission ->
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(mission.name, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                            Text(
                                text = "+${mission.score} 积分 · 剩余 ${mission.remaining}/${mission.limit}",
                                fontSize = 12.sp,
                                color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                            )
                        }
                        TextButton(
                            text = if (mission.remaining > 0) "执行" else "已完成",
                            enabled = mission.remaining > 0,
                            onClick = { viewModel.runScoreMission(mission) },
                        )
                    }
                }
            }

            if (state.scoreLogs.isNotEmpty()) {
                item {
                    Text(
                        text = "执行与核验日志",
                        fontSize = 13.sp,
                        fontWeight = FontWeight.SemiBold,
                        color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                    )
                }
                items(state.scoreLogs.take(20)) { log ->
                    OasisCard(modifier = Modifier.fillMaxWidth()) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(log.title, fontSize = 14.sp, fontWeight = FontWeight.Medium)
                                if (log.message.isNotBlank()) {
                                    Text(
                                        text = log.message,
                                        fontSize = 12.sp,
                                        color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                                    )
                                }
                            }
                            StatusBadge(
                                text = log.verificationBadge,
                                color = when {
                                    !log.success -> Color(0xFFDC2626)
                                    (log.verifiedDelta ?: 0) > 0 -> Color(0xFF16A34A)
                                    else -> Color(0xFFF59E0B)
                                },
                            )
                        }
                    }
                }
            }

            item { Spacer(Modifier.height(16.dp)) }
        }
    }
}
