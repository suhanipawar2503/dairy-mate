package com.example.ui.viewmodel

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.database.DairyMateDatabase
import com.example.data.model.AppSettings
import com.example.data.model.BreedingRecord
import com.example.data.model.MilkPriceSettings
import com.example.data.model.MilkRecord
import com.example.data.model.WeeklyBill
import com.example.data.repository.DairyRepository
import com.example.data.sample.SampleDataGenerator
import com.example.util.Calculations
import com.example.util.DateUtils
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.firstOrNull
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.util.UUID

enum class MainTab {
    HOME, MILK, BILLS, BREEDING
}

enum class MilkFilter {
    TODAY, THIS_WEEK, THIS_MONTH, CUSTOM, ALL
}

enum class BreedingSort {
    NEWEST_BREEDING, OLDEST_BREEDING, ANIMAL_NAME, EXPECTED_CALVING
}

class DairyViewModel(application: Application) : AndroidViewModel(application) {

    private val db = DairyMateDatabase.getDatabase(application)
    private val repository = DairyRepository(db)

    // Current tab navigation
    private val _currentTab = MutableStateFlow(MainTab.HOME)
    val currentTab: StateFlow<MainTab> = _currentTab.asStateFlow()

    // Milk Records Flow
    val allMilkRecords: StateFlow<List<MilkRecord>> = repository.allMilkRecords
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    // Weekly Bills Flow
    val allWeeklyBills: StateFlow<List<WeeklyBill>> = repository.allWeeklyBills
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    // Breeding Records Flow
    val allBreedingRecords: StateFlow<List<BreedingRecord>> = repository.allBreedingRecords
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())

    // Price Settings
    val milkPriceSettings: StateFlow<MilkPriceSettings> = repository.milkPriceSettings
        .combine(MutableStateFlow(SampleDataGenerator.defaultPriceSettings)) { dbPrices, default ->
            dbPrices ?: default
        }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), SampleDataGenerator.defaultPriceSettings)

    // App Settings
    val appSettings: StateFlow<AppSettings> = repository.appSettings
        .combine(MutableStateFlow(SampleDataGenerator.defaultAppSettings)) { dbSettings, default ->
            dbSettings ?: default
        }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), SampleDataGenerator.defaultAppSettings)

    // Milk Entry Form State
    private val _selectedMilkDate = MutableStateFlow(DateUtils.getTodayIso())
    val selectedMilkDate: StateFlow<String> = _selectedMilkDate.asStateFlow()

    private val _cowDayInput = MutableStateFlow("20.5")
    val cowDayInput: StateFlow<String> = _cowDayInput.asStateFlow()

    private val _cowNightInput = MutableStateFlow("18.5")
    val cowNightInput: StateFlow<String> = _cowNightInput.asStateFlow()

    private val _buffaloDayInput = MutableStateFlow("15.0")
    val buffaloDayInput: StateFlow<String> = _buffaloDayInput.asStateFlow()

    private val _buffaloNightInput = MutableStateFlow("14.0")
    val buffaloNightInput: StateFlow<String> = _buffaloNightInput.asStateFlow()

    private val _milkFormMessage = MutableStateFlow<String?>(null)
    val milkFormMessage: StateFlow<String?> = _milkFormMessage.asStateFlow()

    // Milk History Filter State
    private val _milkFilter = MutableStateFlow(MilkFilter.ALL)
    val milkFilter: StateFlow<MilkFilter> = _milkFilter.asStateFlow()

    private val _customStartDate = MutableStateFlow(DateUtils.getTodayIso())
    val customStartDate: StateFlow<String> = _customStartDate.asStateFlow()

    private val _customEndDate = MutableStateFlow(DateUtils.getTodayIso())
    val customEndDate: StateFlow<String> = _customEndDate.asStateFlow()

    // Breeding Filter & Search State
    private val _breedingSearchQuery = MutableStateFlow("")
    val breedingSearchQuery: StateFlow<String> = _breedingSearchQuery.asStateFlow()

    private val _breedingCategoryFilter = MutableStateFlow("All") // "All", "Cow", "Buffalo"
    val breedingCategoryFilter: StateFlow<String> = _breedingCategoryFilter.asStateFlow()

    private val _breedingStatusFilter = MutableStateFlow("All") // "All", "Active", "Calved"
    val breedingStatusFilter: StateFlow<String> = _breedingStatusFilter.asStateFlow()

    private val _breedingSort = MutableStateFlow(BreedingSort.NEWEST_BREEDING)
    val breedingSort: StateFlow<BreedingSort> = _breedingSort.asStateFlow()

    // Show Settings Screen / Dialog
    private val _showSettings = MutableStateFlow(false)
    val showSettings: StateFlow<Boolean> = _showSettings.asStateFlow()

    init {
        viewModelScope.launch {
            repository.initializeSampleDataIfNeeded()
            loadMilkForDate(_selectedMilkDate.value)
        }
    }

    fun selectTab(tab: MainTab) {
        _currentTab.value = tab
    }

    fun toggleSettings(show: Boolean) {
        _showSettings.value = show
    }

    // --- MILK FORM LOGIC ---
    fun setMilkDate(dateIso: String) {
        _selectedMilkDate.value = dateIso
        viewModelScope.launch {
            loadMilkForDate(dateIso)
        }
    }

    fun setMilkInputs(cowDay: String, cowNight: String, buffaloDay: String, buffaloNight: String) {
        _cowDayInput.value = cowDay
        _cowNightInput.value = cowNight
        _buffaloDayInput.value = buffaloDay
        _buffaloNightInput.value = buffaloNight
    }

    private suspend fun loadMilkForDate(dateIso: String) {
        val record = repository.getMilkRecordByDate(dateIso)
        if (record != null) {
            _cowDayInput.value = record.cowDay.toString()
            _cowNightInput.value = record.cowNight.toString()
            _buffaloDayInput.value = record.buffaloDay.toString()
            _buffaloNightInput.value = record.buffaloNight.toString()
        } else {
            // Keep current inputs or clear to 0
            _cowDayInput.value = "0"
            _cowNightInput.value = "0"
            _buffaloDayInput.value = "0"
            _buffaloNightInput.value = "0"
        }
    }

    fun copyPreviousDayMilk() {
        viewModelScope.launch {
            val prevIso = DateUtils.getAdjacentIsoDate(_selectedMilkDate.value, -1)
            val prevRecord = repository.getMilkRecordByDate(prevIso)
            if (prevRecord != null) {
                _cowDayInput.value = prevRecord.cowDay.toString()
                _cowNightInput.value = prevRecord.cowNight.toString()
                _buffaloDayInput.value = prevRecord.buffaloDay.toString()
                _buffaloNightInput.value = prevRecord.buffaloNight.toString()
                _milkFormMessage.value = "Copied quantities from $prevIso"
            } else {
                _milkFormMessage.value = "No record found for previous day ($prevIso)"
            }
        }
    }

    fun saveCurrentMilkRecord() {
        val cowD = _cowDayInput.value.toDoubleOrNull()
        val cowN = _cowNightInput.value.toDoubleOrNull()
        val buffD = _buffaloDayInput.value.toDoubleOrNull()
        val buffN = _buffaloNightInput.value.toDoubleOrNull()

        if (cowD == null || cowD < 0 ||
            cowN == null || cowN < 0 ||
            buffD == null || buffD < 0 ||
            buffN == null || buffN < 0) {
            _milkFormMessage.value = "Please enter valid non-negative numbers for all quantities."
            return
        }

        val dateIso = _selectedMilkDate.value
        viewModelScope.launch {
            val existing = repository.getMilkRecordByDate(dateIso)
            val record = MilkRecord(
                id = existing?.id ?: UUID.randomUUID().toString(),
                date = dateIso,
                cowDay = cowD,
                cowNight = cowN,
                buffaloDay = buffD,
                buffaloNight = buffN,
                updatedAt = System.currentTimeMillis()
            )
            repository.saveMilkRecord(record)
            _milkFormMessage.value = "Milk record saved for ${DateUtils.formatIsoToDisplay(dateIso)}"
        }
    }

    fun clearMilkFormMessage() {
        _milkFormMessage.value = null
    }

    fun deleteMilkRecord(id: String) {
        viewModelScope.launch {
            repository.deleteMilkRecord(id)
            _milkFormMessage.value = "Record deleted."
        }
    }

    fun setMilkFilter(filter: MilkFilter, customStart: String = "", customEnd: String = "") {
        _milkFilter.value = filter
        if (customStart.isNotEmpty()) _customStartDate.value = customStart
        if (customEnd.isNotEmpty()) _customEndDate.value = customEnd
    }

    // --- BREEDING LOGIC ---
    fun setBreedingSearch(query: String) {
        _breedingSearchQuery.value = query
    }

    fun setBreedingCategoryFilter(category: String) {
        _breedingCategoryFilter.value = category
    }

    fun setBreedingStatusFilter(status: String) {
        _breedingStatusFilter.value = status
    }

    fun setBreedingSort(sort: BreedingSort) {
        _breedingSort.value = sort
    }

    fun saveBreedingRecord(
        id: String?,
        animalName: String,
        category: String,
        breedingDate: String,
        expectedCalvingDate: String,
        actualCalvingDate: String?,
        status: String,
        notes: String
    ) {
        viewModelScope.launch {
            val record = BreedingRecord(
                id = id ?: UUID.randomUUID().toString(),
                animalName = animalName.trim(),
                category = category,
                breedingDate = breedingDate,
                expectedCalvingDate = expectedCalvingDate,
                actualCalvingDate = if (actualCalvingDate.isNull_or_empty()) null else actualCalvingDate,
                status = status,
                notes = notes.trim(),
                updatedAt = System.currentTimeMillis()
            )
            if (id != null) {
                repository.updateBreedingRecord(record)
            } else {
                repository.saveBreedingRecord(record)
            }
        }
    }

    fun deleteBreedingRecord(id: String) {
        viewModelScope.launch {
            repository.deleteBreedingRecord(id)
        }
    }

    // --- BILLS LOGIC ---
    fun generateAndSaveWeeklyBill(startDateIso: String, endDateIso: String) {
        viewModelScope.launch {
            val records = allMilkRecords.value
            val bill = repository.generateWeeklyBillForRange(startDateIso, endDateIso, records)
            repository.saveWeeklyBill(bill)
        }
    }

    fun deleteWeeklyBill(id: String) {
        viewModelScope.launch {
            repository.deleteWeeklyBill(id)
        }
    }

    // --- SETTINGS LOGIC ---
    fun updateMilkPrices(cowRate: Double, buffaloRate: Double) {
        viewModelScope.launch {
            repository.savePriceSettings(cowRate, buffaloRate)
        }
    }

    fun updateAppSettings(cowGestation: Int, buffaloGestation: Int, weekStart: String, theme: String) {
        viewModelScope.launch {
            repository.saveAppSettings(cowGestation, buffaloGestation, weekStart, theme)
        }
    }

    private fun String?.isNull_or_empty(): Boolean = this.isNullOrEmpty() || this.trim().isEmpty()
}
