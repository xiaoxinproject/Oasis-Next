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

@Composable
fun AccountsScreen(
    viewModel: OasisViewModel,
    state: OasisUiState,
    onBack: () -> Unit,
) {
    Column(modifier = Modifier.fillMaxSize()) {
        TopAppBar(
            title = "多账号管理",
            navigationIcon = {
                TextButton(text = "返回", onClick = onBack)
            },
            actions = {
                TextButton(text = "巡检", onClick = { viewModel.refreshAll() })
            },
        )

        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            item {
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text("当前双端状态：", fontSize = 13.sp)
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
            }

            items(state.accounts, key = { it.id }) { account ->
                val isCurrent = account.id == state.user.id || (state.user.phone.isNotBlank() && account.phone == state.user.phone)
                OasisCard(modifier = Modifier.fillMaxWidth()) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                            ) {
                                Text(
                                    text = account.displayName,
                                    fontSize = 15.sp,
                                    fontWeight = FontWeight.SemiBold,
                                )
                                if (isCurrent) {
                                    StatusBadge(text = "当前", color = Color(0xFF16A34A))
                                }
                            }
                            Text(
                                text = account.maskedPhone,
                                fontSize = 12.sp,
                                color = MiuixTheme.colorScheme.onSurfaceVariantSummary,
                            )
                        }
                        if (!isCurrent) {
                            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                TextButton(
                                    text = "切换",
                                    colors = ButtonDefaults.textButtonColorsPrimary(),
                                    onClick = { viewModel.switchAccount(account) },
                                )
                                TextButton(
                                    text = "移除",
                                    onClick = { viewModel.removeAccount(account.id) },
                                )
                            }
                        }
                    }
                }
            }

            item { Spacer(Modifier.height(16.dp)) }
        }
    }
}
