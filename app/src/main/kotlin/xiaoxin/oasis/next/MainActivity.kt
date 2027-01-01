package xiaoxin.oasis.next

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import xiaoxin.oasis.next.state.OasisViewModel
import xiaoxin.oasis.next.ui.screens.HomeScreen
import xiaoxin.oasis.next.ui.screens.LoginScreen
import xiaoxin.oasis.next.ui.theme.OasisTheme
import xiaoxin.oasis.next.widget.WidgetPinHelper

class MainActivity : ComponentActivity() {
    private val viewModel: OasisViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        handlePinShortcut(intent)

        setContent {
            val state by viewModel.state.collectAsState()
            OasisTheme(config = state.themeConfig) {
                if (state.isLoggedIn) {
                    HomeScreen(viewModel = viewModel, state = state)
                } else {
                    LoginScreen(viewModel = viewModel, state = state)
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handlePinShortcut(intent)
    }

    private fun handlePinShortcut(intent: Intent?) {
        if (intent?.action == "xiaoxin.oasis.next.ACTION_PIN_WIDGET") {
            WidgetPinHelper.requestPin(this)
        }
    }
}
