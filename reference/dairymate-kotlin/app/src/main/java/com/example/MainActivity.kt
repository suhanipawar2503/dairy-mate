package com.example

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Scaffold
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.ui.navigation.DairyMateBottomNav
import com.example.ui.screens.bills.BillsScreen
import com.example.ui.screens.breeding.AddEditBreedingDialog
import com.example.ui.screens.breeding.BreedingScreen
import com.example.ui.screens.home.HomeScreen
import com.example.ui.screens.milk.MilkScreen
import com.example.ui.screens.settings.SettingsScreen
import com.example.ui.theme.DairyMateTheme
import com.example.ui.viewmodel.DairyViewModel
import com.example.ui.viewmodel.MainTab
import com.example.util.DateUtils

class MainActivity : ComponentActivity() {

    private val viewModel: DairyViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        setContent {
            val appSettings by viewModel.appSettings.collectAsStateWithLifecycle()

            DairyMateTheme(themeMode = appSettings.themeMode) {
                DairyMateAppContent(viewModel = viewModel)
            }
        }
    }
}

@Composable
fun DairyMateAppContent(viewModel: DairyViewModel) {
    val currentTab by viewModel.currentTab.collectAsStateWithLifecycle()
    val milkRecords by viewModel.allMilkRecords.collectAsStateWithLifecycle()
    val weeklyBills by viewModel.allWeeklyBills.collectAsStateWithLifecycle()
    val breedingRecords by viewModel.allBreedingRecords.collectAsStateWithLifecycle()
    val priceSettings by viewModel.milkPriceSettings.collectAsStateWithLifecycle()
    val appSettings by viewModel.appSettings.collectAsStateWithLifecycle()

    val showSettings by viewModel.showSettings.collectAsStateWithLifecycle()

    val selectedMilkDate by viewModel.selectedMilkDate.collectAsStateWithLifecycle()
    val cowDayInput by viewModel.cowDayInput.collectAsStateWithLifecycle()
    val cowNightInput by viewModel.cowNightInput.collectAsStateWithLifecycle()
    val buffaloDayInput by viewModel.buffaloDayInput.collectAsStateWithLifecycle()
    val buffaloNightInput by viewModel.buffaloNightInput.collectAsStateWithLifecycle()
    val milkFormMessage by viewModel.milkFormMessage.collectAsStateWithLifecycle()
    val milkFilter by viewModel.milkFilter.collectAsStateWithLifecycle()

    val breedingSearchQuery by viewModel.breedingSearchQuery.collectAsStateWithLifecycle()
    val breedingCategoryFilter by viewModel.breedingCategoryFilter.collectAsStateWithLifecycle()
    val breedingStatusFilter by viewModel.breedingStatusFilter.collectAsStateWithLifecycle()
    val breedingSort by viewModel.breedingSort.collectAsStateWithLifecycle()

    var showHomeAddBreedingDialog by remember { mutableStateOf(false) }

    if (showSettings) {
        SettingsScreen(
            priceSettings = priceSettings,
            appSettings = appSettings,
            onBack = { viewModel.toggleSettings(false) },
            onSaveMilkPrices = { cow, buff -> viewModel.updateMilkPrices(cow, buff) },
            onSaveAppSettings = { cowG, buffG, wStart, theme ->
                viewModel.updateAppSettings(cowG, buffG, wStart, theme)
            }
        )
    } else {
        Scaffold(
            modifier = Modifier.fillMaxSize(),
            bottomBar = {
                DairyMateBottomNav(
                    currentTab = currentTab,
                    onTabSelected = { viewModel.selectTab(it) }
                )
            }
        ) { innerPadding ->
            val screenModifier = Modifier.padding(innerPadding)

            when (currentTab) {
                MainTab.HOME -> {
                    val todayRecord = milkRecords.find { it.date == DateUtils.getTodayIso() }
                    val weeklyMilk = milkRecords.take(7).sumOf { it.totalMilk }
                    val weeklyBillEst = (milkRecords.take(7).sumOf { it.cowTotal } * priceSettings.cowRate) +
                            (milkRecords.take(7).sumOf { it.buffaloTotal } * priceSettings.buffaloRate)

                    val monthlyMilk = milkRecords.sumOf { it.totalMilk }
                    val monthlyAmount = (milkRecords.sumOf { it.cowTotal } * priceSettings.cowRate) +
                            (milkRecords.sumOf { it.buffaloTotal } * priceSettings.buffaloRate)

                    val upcomingCalving = breedingRecords
                        .filter { it.status == "Active" }
                        .minByOrNull { it.expectedCalvingDate }

                    HomeScreen(
                        todayMilkRecord = todayRecord,
                        weeklyMilkTotal = weeklyMilk,
                        weeklyBillEstimate = weeklyBillEst,
                        monthlyMilkTotal = monthlyMilk,
                        monthlyAmountTotal = monthlyAmount,
                        upcomingCalvingRecord = upcomingCalving,
                        onNavigateTab = { viewModel.selectTab(it) },
                        onOpenAddBreeding = { showHomeAddBreedingDialog = true },
                        onOpenSettings = { viewModel.toggleSettings(true) },
                        modifier = screenModifier
                    )
                }

                MainTab.MILK -> {
                    MilkScreen(
                        selectedDateIso = selectedMilkDate,
                        cowDayInput = cowDayInput,
                        cowNightInput = cowNightInput,
                        buffaloDayInput = buffaloDayInput,
                        buffaloNightInput = buffaloNightInput,
                        milkRecords = milkRecords,
                        activeFilter = milkFilter,
                        formMessage = milkFormMessage,
                        onDateSelected = { viewModel.setMilkDate(it) },
                        onInputsChanged = { cD, cN, bD, bN -> viewModel.setMilkInputs(cD, cN, bD, bN) },
                        onCopyPreviousDay = { viewModel.copyPreviousDayMilk() },
                        onSaveMilkRecord = { viewModel.saveCurrentMilkRecord() },
                        onDeleteMilkRecord = { viewModel.deleteMilkRecord(it) },
                        onFilterChanged = { viewModel.setMilkFilter(it) },
                        onClearMessage = { viewModel.clearMilkFormMessage() },
                        modifier = screenModifier
                    )
                }

                MainTab.BILLS -> {
                    BillsScreen(
                        milkRecords = milkRecords,
                        weeklyBills = weeklyBills,
                        priceSettings = priceSettings,
                        onGenerateWeeklyBill = { start, end -> viewModel.generateAndSaveWeeklyBill(start, end) },
                        onDeleteWeeklyBill = { viewModel.deleteWeeklyBill(it) },
                        modifier = screenModifier
                    )
                }

                MainTab.BREEDING -> {
                    BreedingScreen(
                        breedingRecords = breedingRecords,
                        searchQuery = breedingSearchQuery,
                        categoryFilter = breedingCategoryFilter,
                        statusFilter = breedingStatusFilter,
                        activeSort = breedingSort,
                        cowGestationDays = appSettings.cowGestationDays,
                        buffaloGestationDays = appSettings.buffaloGestationDays,
                        onSearchQueryChanged = { viewModel.setBreedingSearch(it) },
                        onCategoryFilterChanged = { viewModel.setBreedingCategoryFilter(it) },
                        onStatusFilterChanged = { viewModel.setBreedingStatusFilter(it) },
                        onSortChanged = { viewModel.setBreedingSort(it) },
                        onSaveBreeding = { id, name, cat, bDate, eDate, aDate, st, notes ->
                            viewModel.saveBreedingRecord(id, name, cat, bDate, eDate, aDate, st, notes)
                        },
                        onDeleteBreeding = { viewModel.deleteBreedingRecord(it) },
                        modifier = screenModifier
                    )
                }
            }
        }

        // Home Quick Action Add Breeding Dialog
        if (showHomeAddBreedingDialog) {
            AddEditBreedingDialog(
                initialRecord = null,
                cowGestationDays = appSettings.cowGestationDays,
                buffaloGestationDays = appSettings.buffaloGestationDays,
                onDismiss = { showHomeAddBreedingDialog = false },
                onSave = { id, name, cat, bDate, eDate, aDate, st, notes ->
                    viewModel.saveBreedingRecord(id, name, cat, bDate, eDate, aDate, st, notes)
                    viewModel.selectTab(MainTab.BREEDING)
                }
            )
        }
    }
}
