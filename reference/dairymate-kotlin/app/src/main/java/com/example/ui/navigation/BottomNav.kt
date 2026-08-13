package com.example.ui.navigation

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.WaterDrop
import androidx.compose.material.icons.filled.ReceiptLong
import androidx.compose.material.icons.filled.Pets
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import com.example.ui.viewmodel.MainTab

@Composable
fun DairyMateBottomNav(
    currentTab: MainTab,
    onTabSelected: (MainTab) -> Unit,
    modifier: Modifier = Modifier
) {
    NavigationBar(modifier = modifier) {
        NavigationBarItem(
            selected = currentTab == MainTab.HOME,
            onClick = { onTabSelected(MainTab.HOME) },
            icon = { Icon(Icons.Default.Home, contentDescription = "Home") },
            label = { Text("Home") },
            modifier = Modifier.testTag("nav_home")
        )
        NavigationBarItem(
            selected = currentTab == MainTab.MILK,
            onClick = { onTabSelected(MainTab.MILK) },
            icon = { Icon(Icons.Default.WaterDrop, contentDescription = "Milk") },
            label = { Text("Milk") },
            modifier = Modifier.testTag("nav_milk")
        )
        NavigationBarItem(
            selected = currentTab == MainTab.BILLS,
            onClick = { onTabSelected(MainTab.BILLS) },
            icon = { Icon(Icons.Default.ReceiptLong, contentDescription = "Bills") },
            label = { Text("Bills") },
            modifier = Modifier.testTag("nav_bills")
        )
        NavigationBarItem(
            selected = currentTab == MainTab.BREEDING,
            onClick = { onTabSelected(MainTab.BREEDING) },
            icon = { Icon(Icons.Default.Pets, contentDescription = "Breeding") },
            label = { Text("Breeding") },
            modifier = Modifier.testTag("nav_breeding")
        )
    }
}
