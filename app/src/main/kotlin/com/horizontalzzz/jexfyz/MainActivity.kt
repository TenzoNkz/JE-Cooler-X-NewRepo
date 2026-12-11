package com.horizontalzzz.jexfyz

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import com.horizontalzzz.jexfyz.ui.theme.JeTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { JeTheme { JeCoolerApp() } }
    }
}
