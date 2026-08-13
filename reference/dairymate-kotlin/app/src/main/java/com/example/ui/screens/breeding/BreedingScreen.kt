package com.example.ui.screens.breeding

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
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.Pets
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import com.example.data.model.BreedingRecord
import com.example.ui.viewmodel.BreedingSort
import com.example.util.DateUtils

@Composable
fun BreedingScreen(
    breedingRecords: List<BreedingRecord>,
    searchQuery: String,
    categoryFilter: String,
    statusFilter: String,
    activeSort: BreedingSort,
    cowGestationDays: Int,
    buffaloGestationDays: Int,
    onSearchQueryChanged: (String) -> Unit,
    onCategoryFilterChanged: (String) -> Unit,
    onStatusFilterChanged: (String) -> Unit,
    onSortChanged: (BreedingSort) -> Unit,
    onSaveBreeding: (
        id: String?,
        animalName: String,
        category: String,
        breedingDate: String,
        expectedCalvingDate: String,
        actualCalvingDate: String?,
        status: String,
        notes: String
    ) -> Unit,
    onDeleteBreeding: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    var showAddEditDialog by remember { mutableStateOf(false) }
    var recordToEdit by remember { mutableStateOf<BreedingRecord?>(null) }
    var recordToDelete by remember { mutableStateOf<BreedingRecord?>(null) }
    var historyAnimalName by remember { mutableStateOf<String?>(null) }

    // Filter & Search & Sort logic
    val filteredRecords = remember(
        breedingRecords, searchQuery, categoryFilter, statusFilter, activeSort
    ) {
        breedingRecords.filter { rec ->
            val matchesQuery = searchQuery.isBlank() || rec.animalName.contains(searchQuery, ignoreCase = true)
            val matchesCategory = categoryFilter == "All" || rec.category.equals(categoryFilter, ignoreCase = true)
            val matchesStatus = statusFilter == "All" || rec.status.equals(statusFilter, ignoreCase = true)
            matchesQuery && matchesCategory && matchesStatus
        }.sortedWith { a, b ->
            when (activeSort) {
                BreedingSort.NEWEST_BREEDING -> b.breedingDate.compareTo(a.breedingDate)
                BreedingSort.OLDEST_BREEDING -> a.breedingDate.compareTo(b.breedingDate)
                BreedingSort.ANIMAL_NAME -> a.animalName.compareTo(b.animalName, ignoreCase = true)
                BreedingSort.EXPECTED_CALVING -> a.expectedCalvingDate.compareTo(b.expectedCalvingDate)
            }
        }
    }

    // Upcoming Calving List (Active records sorted by nearest expected calving date)
    val upcomingRecords = remember(breedingRecords) {
        breedingRecords
            .filter { it.status == "Active" }
            .sortedBy { it.expectedCalvingDate }
    }

    Scaffold(
        modifier = modifier.fillMaxSize(),
        floatingActionButton = {
            FloatingActionButton(
                onClick = {
                    recordToEdit = null
                    showAddEditDialog = true
                },
                containerColor = MaterialTheme.colorScheme.primary,
                contentColor = MaterialTheme.colorScheme.onPrimary,
                modifier = Modifier.testTag("fab_add_breeding")
            ) {
                Icon(Icons.Default.Add, contentDescription = "Add Breeding")
            }
        }
    ) { padding ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            item {
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = "Breeding & Livestock",
                    style = MaterialTheme.typography.headlineMedium.copy(
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.primary
                    )
                )

                Spacer(modifier = Modifier.height(12.dp))

                // --- SEARCH BAR ---
                OutlinedTextField(
                    value = searchQuery,
                    onValueChange = onSearchQueryChanged,
                    placeholder = { Text("Search animal...") },
                    leadingIcon = { Icon(Icons.Default.Search, contentDescription = null) },
                    singleLine = true,
                    shape = RoundedCornerShape(16.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("search_animal_input")
                )

                Spacer(modifier = Modifier.height(12.dp))

                // --- CATEGORY & STATUS FILTERS ---
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    listOf("All", "Cow", "Buffalo").forEach { cat ->
                        FilterChip(
                            selected = categoryFilter == cat,
                            onClick = { onCategoryFilterChanged(cat) },
                            label = { Text(if (cat == "Cow") "🐄 Cow" else if (cat == "Buffalo") "🐃 Buffalo" else "All Categories") }
                        )
                    }
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    listOf("All", "Active", "Calved").forEach { st ->
                        FilterChip(
                            selected = statusFilter == st,
                            onClick = { onStatusFilterChanged(st) },
                            label = { Text(st) }
                        )
                    }
                }
            }

            // --- UPCOMING CALVING SECTION ---
            if (upcomingRecords.isNotEmpty()) {
                item {
                    Text(
                        text = "Upcoming Calving",
                        style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                    )
                    Spacer(modifier = Modifier.height(8.dp))

                    upcomingRecords.take(3).forEach { up ->
                        val daysLeft = DateUtils.getDaysDifferenceFromToday(up.expectedCalvingDate)
                        val icon = if (up.category == "Buffalo") "🐃" else "🐄"

                        Card(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(bottom = 8.dp),
                            shape = RoundedCornerShape(16.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.secondaryContainer)
                        ) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(14.dp),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Text(icon, fontSize = 22.sp)
                                    Spacer(modifier = Modifier.width(10.dp))
                                    Column {
                                        Text(up.animalName, style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold))
                                        Text("Expected: ${DateUtils.formatIsoToDisplay(up.expectedCalvingDate)}", style = MaterialTheme.typography.bodySmall)
                                    }
                                }

                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(10.dp))
                                        .background(
                                            if (daysLeft < 0) MaterialTheme.colorScheme.error
                                            else MaterialTheme.colorScheme.secondary
                                        )
                                        .padding(horizontal = 8.dp, vertical = 4.dp)
                                ) {
                                    Text(
                                        text = if (daysLeft < 0) "⚠️ Calving date passed" else "$daysLeft days left",
                                        style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold, color = Color.White)
                                    )
                                }
                            }
                        }
                    }
                }
            }

            item {
                Spacer(modifier = Modifier.height(8.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "All Breeding Records (${filteredRecords.size})",
                        style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                    )
                }
            }

            if (filteredRecords.isEmpty()) {
                item {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(
                            modifier = Modifier.padding(24.dp),
                            horizontalAlignment = Alignment.CenterHorizontally
                        ) {
                            Text("No breeding records yet.", style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold))
                            Spacer(modifier = Modifier.height(4.dp))
                            Text("Click + to add your first breeding record.", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.outline)
                        }
                    }
                }
            } else {
                items(filteredRecords, key = { it.id }) { record ->
                    val icon = if (record.category == "Buffalo") "🐃" else "🐄"
                    val statusBg = when (record.status) {
                        "Active" -> MaterialTheme.colorScheme.primaryContainer
                        "Calved" -> MaterialTheme.colorScheme.secondaryContainer
                        else -> MaterialTheme.colorScheme.surfaceVariant
                    }
                    val statusText = when (record.status) {
                        "Active" -> "🟢 Active"
                        "Calved" -> "🔵 Calved"
                        else -> "🔴 Cancelled"
                    }

                    ElevatedCard(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.elevatedCardColors(containerColor = MaterialTheme.colorScheme.surface)
                    ) {
                        Column(modifier = Modifier.padding(16.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Text(icon, fontSize = 24.sp)
                                    Spacer(modifier = Modifier.width(10.dp))
                                    Column {
                                        Text(
                                            text = record.animalName,
                                            style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                                        )
                                        Text(
                                            text = record.category,
                                            style = MaterialTheme.typography.bodySmall,
                                            color = MaterialTheme.colorScheme.outline
                                        )
                                    }
                                }

                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(10.dp))
                                        .background(statusBg)
                                        .padding(horizontal = 10.dp, vertical = 4.dp)
                                ) {
                                    Text(
                                        text = statusText,
                                        style = MaterialTheme.typography.labelMedium.copy(fontWeight = FontWeight.Bold)
                                    )
                                }
                            }

                            Spacer(modifier = Modifier.height(12.dp))

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Column {
                                    Text("Breeding Date", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.outline)
                                    Text(DateUtils.formatIsoToDisplay(record.breedingDate), style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.SemiBold))
                                }

                                Column {
                                    Text("Expected Calving", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.outline)
                                    Text(DateUtils.formatIsoToDisplay(record.expectedCalvingDate), style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.SemiBold))
                                }

                                record.actualCalvingDate?.let { actual ->
                                    Column {
                                        Text("Actual Calving", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.outline)
                                        Text(DateUtils.formatIsoToDisplay(actual), style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.SemiBold))
                                    }
                                }
                            }

                            if (record.notes.isNotEmpty()) {
                                Spacer(modifier = Modifier.height(8.dp))
                                Text(
                                    text = "Notes: ${record.notes}",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }

                            Spacer(modifier = Modifier.height(12.dp))

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.End,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                TextButton(onClick = { historyAnimalName = record.animalName }) {
                                    Icon(Icons.Default.History, contentDescription = null, modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text("History")
                                }

                                TextButton(
                                    onClick = {
                                        recordToEdit = record
                                        showAddEditDialog = true
                                    }
                                ) {
                                    Icon(Icons.Default.Edit, contentDescription = null, modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text("Edit")
                                }

                                TextButton(
                                    onClick = { recordToDelete = record },
                                    colors = ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error)
                                ) {
                                    Icon(Icons.Default.Delete, contentDescription = null, modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text("Delete")
                                }
                            }
                        }
                    }
                }
            }

            item {
                Spacer(modifier = Modifier.height(48.dp))
            }
        }
    }

    // Add / Edit Dialog
    if (showAddEditDialog) {
        AddEditBreedingDialog(
            initialRecord = recordToEdit,
            cowGestationDays = cowGestationDays,
            buffaloGestationDays = buffaloGestationDays,
            onDismiss = { showAddEditDialog = false },
            onSave = { id, name, cat, bDate, eDate, aDate, st, nts ->
                onSaveBreeding(id, name, cat, bDate, eDate, aDate, st, nts)
            }
        )
    }

    // Delete Confirmation Dialog
    recordToDelete?.let { record ->
        AlertDialog(
            onDismissRequest = { recordToDelete = null },
            title = { Text("Delete Record?") },
            text = { Text("This action cannot be undone.") },
            confirmButton = {
                Button(
                    onClick = {
                        onDeleteBreeding(record.id)
                        recordToDelete = null
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error)
                ) {
                    Text("Delete")
                }
            },
            dismissButton = {
                TextButton(onClick = { recordToDelete = null }) {
                    Text("Cancel")
                }
            }
        )
    }

    // Animal Breeding History Dialog
    historyAnimalName?.let { name ->
        val animalHistory = breedingRecords.filter { it.animalName.equals(name, ignoreCase = true) }

        Dialog(onDismissRequest = { historyAnimalName = null }) {
            Surface(
                shape = RoundedCornerShape(24.dp),
                color = MaterialTheme.colorScheme.surface,
                tonalElevation = 6.dp,
                modifier = Modifier.fillMaxWidth()
            ) {
                Column(modifier = Modifier.padding(20.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = "$name's Breeding History",
                            style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                        )
                        IconButton(onClick = { historyAnimalName = null }) {
                            Icon(Icons.Default.Close, contentDescription = "Close")
                        }
                    }

                    Spacer(modifier = Modifier.height(12.dp))

                    if (animalHistory.isEmpty()) {
                        Text("No history available for $name.")
                    } else {
                        animalHistory.forEach { cycle ->
                            Card(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(vertical = 4.dp),
                                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                            ) {
                                Column(modifier = Modifier.padding(12.dp)) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween
                                    ) {
                                        Text("Breeding: ${DateUtils.formatIsoToDisplay(cycle.breedingDate)}", fontWeight = FontWeight.Bold)
                                        Text(cycle.status, color = MaterialTheme.colorScheme.primary, fontWeight = FontWeight.Bold)
                                    }
                                    Text("Expected: ${DateUtils.formatIsoToDisplay(cycle.expectedCalvingDate)}")
                                    cycle.actualCalvingDate?.let {
                                        Text("Actual: ${DateUtils.formatIsoToDisplay(it)}")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
