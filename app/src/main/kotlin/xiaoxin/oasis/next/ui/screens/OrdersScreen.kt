package xiaoxin.oasis.next.ui.screens

import androidx.compose.foundation.horizontalScroll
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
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
fun OrdersScreen(viewModel: OasisViewModel, state: OasisUiState) {
    val accent = LocalAccentColor.current
    var onlyFlagged by remember { mutableStateOf(false) }
    var daysFilter by remember { mutableIntStateOf(0) } // 0=全部, 7=近7天, 30=近30天

    val filtered = remember(state.orders, state.flaggedOrderIds, onlyFlagged, daysFilter) {
        val nowMs = System.currentTimeMillis()
        val sdf = java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss", java.util.Locale.CHINA)
        state.orders.filter { o ->
            if (onlyFlagged && !state.flaggedOrderIds.contains(o.id)) return@filter false
            if (daysFilter > 0 && o.createTime.isNotBlank()) {
                val parsedMs = runCatching { sdf.parse(o.createTime)?.time }.getOrNull()
                if (parsedMs != null && (nowMs - parsedMs) > daysFilter * 86_400_000L) {
                    return@filter false
                }
            }
            true
        }
    }

    Column(modifier = Modifier.fillMaxSize()) {
        TopAppBar(title = "订单")

        Row(
            modifier = Modifier
                .fillMaxWidth()
                .horizontalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 6.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            TextButton(
                text = "全部",
                onClick = { onlyFlagged = false; daysFilter = 0 },
                colors = if (!onlyFlagged && daysFilter == 0) ButtonDefaults.textButtonColorsPrimary() else ButtonDefaults.textButtonColors(),
            )
            TextButton(
                text = "仅异常 (${state.flaggedOrderIds.size})",
                onClick = { onlyFlagged = !onlyFlagged },
                colors = if (onlyFlagged) ButtonDefaults.textButtonColorsPrimary() else ButtonDefaults.textButtonColors(),
            )
            TextButton(
                text = "近7天",
                onClick = { daysFilter = if (daysFilter == 7) 0 else 7 },
                colors = if (daysFilter == 7) ButtonDefaults.textButtonColorsPrimary() else ButtonDefaults.textButtonColors(),
            )
            TextButton(
                text = "近30天",
                onClick = { daysFilter = if (daysFilter == 30) 0 else 30 },
                colors = if (daysFilter == 30) ButtonDefaults.textButtonColorsPrimary() else ButtonDefaults.textButtonColors(),
            )
        }

        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            if (filtered.isEmpty()) {
                item {
                    OasisCard(modifier = Modifier.fillMaxWidth()) {
                        Text(
                            text = if (onlyFlagged) "暂无已标记的异常订单" else "暂无订单记录",
                            fontSize = 14.sp,
                            color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                        )
                    }
                }
            } else {
                items(filtered, key = { it.id }) { order ->
                    val flagged = state.flaggedOrderIds.contains(order.id)
                    OasisCard(modifier = Modifier.fillMaxWidth()) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween,
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    text = order.message.ifBlank { "订单 #${order.id}" },
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = MiuixTheme.colorScheme.onSurface,
                                )
                                Spacer(Modifier.height(4.dp))
                                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    StatusBadge(text = order.statusLabel, color = if (flagged) Color(0xFFDC2626) else accent)
                                    Text(
                                        text = order.createTime,
                                        fontSize = 12.sp,
                                        color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                                    )
                                }
                            }
                            Column(horizontalAlignment = Alignment.End) {
                                Text(
                                    text = "¥${"%.2f".format(order.payment)}",
                                    fontSize = 15.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = if (flagged) Color(0xFFDC2626) else accent,
                                )
                                TextButton(
                                    text = if (flagged) "取消标记" else "标记异常",
                                    onClick = { viewModel.toggleFlagOrder(order.id) },
                                )
                            }
                        }
                    }
                }
            }
            item { Spacer(Modifier.height(12.dp)) }
        }
    }
}
