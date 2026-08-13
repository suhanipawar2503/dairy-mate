package com.example.ui.screens.breeding

import android.app.DatePickerDialog
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.Button
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import com.example.data.model.BreedingRecord
import com.example.util.Calculations
import com.example.util.DateUtils
import java.util.Calendar

@Composable
fun AddEditBreedingDialog(
    initialRecord: BreedingRecord? = null,
    cowGestationDays: Int = 283,
    buffaloGestationDays: Int = 310,
    onDismiss: () -> Unit,
    onSave: (
        id: String?,
        animalName: String,
        category: String,
        breedingDate: String,
        expectedCalvingDate: String,
        actualCalvingDate: String?,
        status: String,
        notes: String
    ) -> Unit
) {
    val context = LocalContext.current

    var animalName by remember { mutableStateOf(initialRecord?.animalName ?: "") }
    var category by remember { mutableStateOf(initialRecord?.category ?: "Cow") }
    var breedingDate by remember { mutableStateOf(initialRecord?.breedingDate ?: DateUtils.getTodayIso()) }
    var expectedCalvingDate by remember { mutableStateOf(initialRecord?.expectedCalvingDate ?: "") }
    var actualCalvingDate by remember { mutableStateOf(initialRecord?.actualCalvingDate ?: "") }
    var status by remember { mutableStateOf(initialRecord?.status ?: "Active") }
    var notes by remember { mutableStateOf(initialRecord?.notes ?: "") }
    var errorMessage by remember { mutableStateOf<String?>(null) }

    // Auto calculate expected calving date if not manually set or on category/breeding date change
    LaunchedEffect(breedingDate, category) {
        if (initialRecord == null || expectedCalvingDate.isEmpty()) {
            expectedCalvingDate = Calculations.calculateExpectedCalvingDate(
                breedingDate = breedingDate,
                category = category,
                cowGestationDays = cowGestationDays,
                buffaloGestationDays = buffaloGestationDays
            )
        }
    }

    // Helper DatePickerDialog launchers
    fun showDatePicker(initialIso: String, onSelected: (String) -> Unit) {
        val cal = Calendar.getInstance()
        DateUtils.parseIsoToDate(initialIso)?.let { cal.time = it }
        DatePickerDialog(
            context,
            { _, year, month, dayOfMonth ->
                val newCal = Calendar.getInstance().apply { set(year, month, dayOfMonth) }
                onSelected(DateUtils.formatDateToIso(newCal.time))
            },
            cal.get(Calendar.YEAR),
            cal.get(Calendar.MONTH),
            cal.get(Calendar.DAY_OF_MONTH)
        ).show()
    }

    Dialog(onDismissRequest = onDismiss) {
        Surface(
            shape = RoundedCornerShape(24.dp),
            color = MaterialTheme.colorScheme.surface,
            tonalElevation = 6.dp,
            modifier = Modifier.fillMaxWidth()
        ) {
            Column(
                modifier = Modifier
                    .padding(20.dp)
                    .verticalScroll(rememberScrollState())
            ) {
                // Header
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = if (initialRecord == null) "Add Breeding Record" else "Edit Breeding Record",
                        style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                    )
                    IconButton(onClick = onDismiss) {
                        Icon(Icons.Default.Close, contentDescription = "Close")
                    }
                }

                Spacer(modifier = Modifier.height(16.dp))

                errorMessage?.let { err ->
                    Text(text = err, color = MaterialTheme.colorScheme.error, style = MaterialTheme.typography.bodySmall)
                    Spacer(modifier = Modifier.height(8.dp))
                }

                // Animal Name Input
                Text("Animal Name *", style = MaterialTheme.typography.labelMedium)
                Spacer(modifier = Modifier.height(4.dp))
                OutlinedTextField(
                    value = animalName,
                    onValueChange = { animalName = it },
                    placeholder = { Text("e.g. Gauri, Laxmi") },
                    singleLine = true,
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("input_breeding_animal_name")
                )

                Spacer(modifier = Modifier.height(16.dp))

                // Category Selector (Cow / Buffalo)
                Text("Category", style = MaterialTheme.typography.labelMedium)
                Spacer(modifier = Modifier.height(4.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    FilterChip(
                        selected = category == "Cow",
                        onClick = {
                            category = "Cow"
                            expectedCalvingDate = Calculations.calculateExpectedCalvingDate(
                                breedingDate, "Cow", cowGestationDays, buffaloGestationDays
                            )
                        },
                        label = { Text("🐄 Cow") },
                        modifier = Modifier.testTag("chip_cat_cow")
                    )
                    FilterChip(
                        selected = category == "Buffalo",
                        onClick = {
                            category = "Buffalo"
                            expectedCalvingDate = Calculations.calculateExpectedCalvingDate(
                                breedingDate, "Buffalo", cowGestationDays, buffaloGestationDays
                            )
                        },
                        label = { Text("🐃 Buffalo") },
                        modifier = Modifier.testTag("chip_cat_buffalo")
                    )
                }

                Spacer(modifier = Modifier.height(16.dp))

                // Breeding Date Picker
                Text("Breeding Date *", style = MaterialTheme.typography.labelMedium)
                Spacer(modifier = Modifier.height(4.dp))
                OutlinedButton(
                    onClick = {
                        showDatePicker(breedingDate) {
                            breedingDate = it
                            expectedCalvingDate = Calculations.calculateExpectedCalvingDate(
                                it, category, cowGestationDays, buffaloGestationDays
                            )
                        }
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Default.CalendarMonth, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(DateUtils.formatIsoToDisplay(breedingDate))
                }

                Spacer(modifier = Modifier.height(16.dp))

                // Expected Calving Date (Auto calculated + editable)
                Text("Expected Calving Date", style = MaterialTheme.typography.labelMedium)
                Spacer(modifier = Modifier.height(4.dp))
                OutlinedButton(
                    onClick = { showDatePicker(expectedCalvingDate) { expectedCalvingDate = it } },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Default.CalendarMonth, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(DateUtils.formatIsoToDisplay(expectedCalvingDate))
                }

                Spacer(modifier = Modifier.height(16.dp))

                // Actual Calving Date (Optional)
                Text("Actual Calving Date (Optional)", style = MaterialTheme.typography.labelMedium)
                Spacer(modifier = Modifier.height(4.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    OutlinedButton(
                        onClick = {
                            showDatePicker(actualCalvingDate.ifEmpty { DateUtils.getTodayIso() }) {
                                actualCalvingDate = it
                                status = "Calved" // Auto set status to calved
                            }
                        },
                        modifier = Modifier.weight(1f)
                    ) {
                        Icon(Icons.Default.CalendarMonth, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(if (actualCalvingDate.isEmpty()) "Not Set" else DateUtils.formatIsoToDisplay(actualCalvingDate))
                    }
                    if (actualCalvingDate.isNotEmpty()) {
                        Spacer(modifier = Modifier.width(8.dp))
                        TextButton(onClick = { actualCalvingDate = "" }) {
                            Text("Clear")
                        }
                    }
                }

                Spacer(modifier = Modifier.height(16.dp))

                // Status Selector
                Text("Status", style = MaterialTheme.typography.labelMedium)
                Spacer(modifier = Modifier.height(4.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf("Active", "Calved", "Cancelled").forEach { st ->
                        FilterChip(
                            selected = status == st,
                            onClick = { status = st },
                            label = { Text(st) }
                        )
                    }
                }

                Spacer(modifier = Modifier.height(16.dp))

                // Notes Input
                Text("Notes", style = MaterialTheme.typography.labelMedium)
                Spacer(modifier = Modifier.height(4.dp))
                OutlinedTextField(
                    value = notes,
                    onValueChange = { notes = it },
                    placeholder = { Text("e.g. Vaccination completed, Good health") },
                    maxLines = 3,
                    modifier = Modifier.fillMaxWidth()
                )

                Spacer(modifier = Modifier.height(24.dp))

                // Save Action Button
                Button(
                    onClick = {
                        if (animalName.isBlank()) {
                            errorMessage = "Animal name is required."
                            return@Button
                        }
                        onSave(
                            initialRecord?.id,
                            animalName,
                            category,
                            breedingDate,
                            expectedCalvingDate,
                            actualCalvingDate,
                            status,
                            notes
                        )
                        onDismiss()
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .testTag("save_breeding_btn"),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Text("SAVE BREEDING RECORD", fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}
