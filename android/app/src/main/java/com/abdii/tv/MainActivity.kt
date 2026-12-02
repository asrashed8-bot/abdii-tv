package com.abdii.tv

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp

data class Channel(val name: String, val url: String)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme {
                val channels = listOf(
                    Channel("BeIN Sports 1", "https://example.com/stream1.m3u8"),
                    Channel("MBC 1", "https://example.com/stream2.m3u8"),
                    Channel("Al Jazeera", "https://example.com/stream3.m3u8")
                )
                Scaffold { padding ->
                    LazyVerticalGrid(
                        columns = GridCells.Fixed(3),
                        modifier = Modifier.padding(padding).padding(16.dp),
                        horizontalArrangement = Arrangement.spacedBy(12.dp),
                        verticalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        items(channels) { channel ->
                            Button(
                                onClick = {
                                    val intent = Intent(this@MainActivity, PlayerActivity::class.java)
                                    intent.putExtra("url", channel.url)
                                    intent.putExtra("name", channel.name)
                                    startActivity(intent)
                                },
                                modifier = Modifier.height(80.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF1A1A1A))
                            ) {
                                Text(channel.name, color = Color.White)
                            }
                        }
                    }
                }
            }
        }
    }
}
