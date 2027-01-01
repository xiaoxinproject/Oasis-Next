package xiaoxin.oasis.next.ui.screens

import android.widget.Toast
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.ReceiptLong
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.WaterDrop
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import top.yukonga.miuix.kmp.basic.NavigationBar
import top.yukonga.miuix.kmp.basic.NavigationBarItem
import top.yukonga.miuix.kmp.basic.NavigationItem
import top.yukonga.miuix.kmp.basic.Scaffold
import xiaoxin.oasis.next.state.OasisUiState
import xiaoxin.oasis.next.state.OasisViewModel

private enum class SubPage { NONE, SCORE, ACCOUNTS }

@Composable
fun HomeScreen(viewModel: OasisViewModel, state: OasisUiState) {
    val context = LocalContext.current
    var selectedTab by remember { mutableIntStateOf(0) }
    var subPage by remember { mutableStateOf(SubPage.NONE) }

    LaunchedEffect(state.toastMessage) {
        state.toastMessage?.let { msg ->
            Toast.makeText(context, msg, Toast.LENGTH_SHORT).show()
            viewModel.consumeToast()
        }
    }

    if (subPage == SubPage.SCORE) {
        ScoreScreen(viewModel = viewModel, state = state, onBack = { subPage = SubPage.NONE })
        return
    }
    if (subPage == SubPage.ACCOUNTS) {
        AccountsScreen(viewModel = viewModel, state = state, onBack = { subPage = SubPage.NONE })
        return
    }

    val items = listOf(
        NavigationItem("设备", Icons.Rounded.WaterDrop),
        NavigationItem("订单", Icons.Rounded.ReceiptLong),
        NavigationItem("钱包", Icons.Rounded.AccountBalanceWallet),
        NavigationItem("设置", Icons.Rounded.Settings),
    )

    Scaffold(
        bottomBar = {
            NavigationBar {
                items.forEachIndexed { index, item ->
                    NavigationBarItem(
                        selected = selectedTab == index,
                        onClick = { selectedTab = index },
                        icon = item.icon,
                        label = item.label,
                    )
                }
            }
        },
    ) { innerPadding: PaddingValues ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding),
        ) {
            Column(modifier = Modifier.fillMaxSize()) {
                when (selectedTab) {
                    0 -> DevicesScreen(viewModel = viewModel, state = state)
                    1 -> OrdersScreen(viewModel = viewModel, state = state)
                    2 -> WalletScreen(
                        viewModel = viewModel,
                        state = state,
                        onOpenScore = { subPage = SubPage.SCORE },
                        onOpenAccounts = { subPage = SubPage.ACCOUNTS },
                    )
                    3 -> SettingsScreen(viewModel = viewModel, state = state)
                }
            }
        }
    }
}
