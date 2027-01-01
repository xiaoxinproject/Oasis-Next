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
fun WalletScreen(
    viewModel: OasisViewModel,
    state: OasisUiState,
    onOpenScore: () -> Unit,
    onOpenAccounts: () -> Unit,
) {
    val accent = LocalAccentColor.current
    val lowBalance = state.lowBalanceEnabled && state.totalBalance < state.lowBalanceThreshold

    Column(modifier = Modifier.fillMaxSize()) {
        TopAppBar(
            title = "钱包",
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
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween,
                    ) {
                        Column {
                            Text(
                                text = "总余额",
                                fontSize = 13.sp,
                                color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                            )
                            Spacer(Modifier.height(4.dp))
                            Text(
                                text = "¥${"%.2f".format(state.totalBalance)}",
                                fontSize = 32.sp,
                                fontWeight = FontWeight.Bold,
                                color = if (lowBalance) Color(0xFFDC2626) else accent,
                            )
                        }
                        if (lowBalance) {
                            StatusBadge(text = "余额偏低", color = Color(0xFFDC2626))
                        }
                    }
                    Spacer(Modifier.height(14.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(10.dp),
                    ) {
                        TextButton(
                            text = "积分任务",
                            onClick = onOpenScore,
                            colors = ButtonDefaults.textButtonColorsPrimary(),
                            modifier = Modifier.weight(1f),
                        )
                        TextButton(
                            text = "多账号管理",
                            onClick = onOpenAccounts,
                            modifier = Modifier.weight(1f),
                        )
                    }
                }
            }

            items(state.wallets, key = { it.id.ifBlank { it.name } }) { wallet ->
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column {
                            Text(
                                text = wallet.name,
                                fontSize = 15.sp,
                                fontWeight = FontWeight.SemiBold,
                                color = MiuixTheme.colorScheme.onSurface,
                            )
                            if (wallet.giftBalance > 0) {
                                Text(
                                    text = "赠送 ¥${"%.2f".format(wallet.giftBalance)}",
                                    fontSize = 12.sp,
                                    color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                                )
                            }
                        }
                        Text(
                            text = "¥${"%.2f".format(wallet.totalBalance)}",
                            fontSize = 17.sp,
                            fontWeight = FontWeight.Bold,
                            color = MiuixTheme.colorScheme.onSurface,
                        )
                    }
                }
            }

            item { Spacer(Modifier.height(12.dp)) }
        }
    }
}
