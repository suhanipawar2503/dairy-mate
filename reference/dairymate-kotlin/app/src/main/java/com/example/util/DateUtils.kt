package com.example.util

import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.concurrent.TimeUnit

object DateUtils {
    private val isoFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)
    private val displayFormat = SimpleDateFormat("dd MMM yyyy", Locale.US)
    private val displayFormatWithDay = SimpleDateFormat("EEEE, dd MMM yyyy", Locale.US)
    private val monthYearFormat = SimpleDateFormat("MMMM yyyy", Locale.US)
    private val shortMonthFormat = SimpleDateFormat("MMM yyyy", Locale.US)

    fun getTodayIso(): String {
        return isoFormat.format(Date())
    }

    fun getTodayDisplay(): String {
        return displayFormat.format(Date())
    }

    fun getTodayWithDayDisplay(): String {
        return displayFormatWithDay.format(Date())
    }

    fun formatIsoToDisplay(isoDate: String): String {
        return try {
            val date = isoFormat.parse(isoDate) ?: return isoDate
            displayFormat.format(date)
        } catch (e: Exception) {
            isoDate
        }
    }

    fun parseIsoToDate(isoDate: String): Date? {
        return try {
            isoFormat.parse(isoDate)
        } catch (e: Exception) {
            null
        }
    }

    fun formatDateToIso(date: Date): String {
        return isoFormat.format(date)
    }

    fun getAdjacentIsoDate(isoDate: String, daysToAdd: Int): String {
        val date = parseIsoToDate(isoDate) ?: Date()
        val cal = Calendar.getInstance()
        cal.time = date
        cal.add(Calendar.DAY_OF_YEAR, daysToAdd)
        return isoFormat.format(cal.time)
    }

    fun addDaysToIso(isoDate: String, days: Int): String {
        val date = parseIsoToDate(isoDate) ?: Date()
        val cal = Calendar.getInstance()
        cal.time = date
        cal.add(Calendar.DAY_OF_YEAR, days)
        return isoFormat.format(cal.time)
    }

    fun getDaysDifferenceFromToday(targetIsoDate: String): Long {
        val targetDate = parseIsoToDate(targetIsoDate) ?: return 0
        val calTarget = Calendar.getInstance().apply {
            time = targetDate
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val calToday = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val diffInMillis = calTarget.timeInMillis - calToday.timeInMillis
        return TimeUnit.MILLISECONDS.toDays(diffInMillis)
    }

    fun isDateInPast(targetIsoDate: String): Boolean {
        return getDaysDifferenceFromToday(targetIsoDate) < 0
    }

    /**
     * Get start (Monday) and end (Sunday) ISO dates for a given date
     */
    fun getWeekRangeForDate(isoDate: String, weekStartsWithMonday: Boolean = true): Pair<String, String> {
        val date = parseIsoToDate(isoDate) ?: Date()
        val cal = Calendar.getInstance(Locale.US)
        cal.time = date
        cal.firstDayOfWeek = if (weekStartsWithMonday) Calendar.MONDAY else Calendar.SUNDAY

        val firstDay = if (weekStartsWithMonday) Calendar.MONDAY else Calendar.SUNDAY
        while (cal.get(Calendar.DAY_OF_WEEK) != firstDay) {
            cal.add(Calendar.DAY_OF_YEAR, -1)
        }
        val startDateStr = isoFormat.format(cal.time)

        cal.add(Calendar.DAY_OF_YEAR, 6)
        val endDateStr = isoFormat.format(cal.time)

        return Pair(startDateStr, endDateStr)
    }

    /**
     * Formats week range for display, e.g. "06 Aug - 12 Aug 2026"
     */
    fun formatWeekRangeDisplay(startIso: String, endIso: String): String {
        val startDate = parseIsoToDate(startIso) ?: return "$startIso - $endIso"
        val endDate = parseIsoToDate(endIso) ?: return "$startIso - $endIso"
        val fmtShort = SimpleDateFormat("dd MMM", Locale.US)
        val fmtYear = SimpleDateFormat("dd MMM yyyy", Locale.US)
        return "${fmtShort.format(startDate)} - ${fmtYear.format(endDate)}"
    }

    fun getCurrentMonthYearKey(): String {
        val cal = Calendar.getInstance()
        val fmt = SimpleDateFormat("yyyy-MM", Locale.US)
        return fmt.format(cal.time)
    }

    fun getMonthYearDisplayFromKey(monthKey: String): String {
        // monthKey in format "yyyy-MM"
        return try {
            val fmtIn = SimpleDateFormat("yyyy-MM", Locale.US)
            val date = fmtIn.parse(monthKey) ?: return monthKey
            monthYearFormat.format(date)
        } catch (e: Exception) {
            monthKey
        }
    }

    fun formatCurrency(amount: Double): String {
        val formatter = NumberFormat.getCurrencyInstance(Locale("en", "IN"))
        val formatted = formatter.format(amount)
        // Clean up symbol to uniform ₹
        return formatted.replace("₹", "₹").replace("INR", "₹").trim()
    }

    fun formatQuantity(liters: Double): String {
        return if (liters % 1.0 == 0.0) {
            String.format(Locale.US, "%.0f L", liters)
        } else {
            String.format(Locale.US, "%.1f L", liters)
        }
    }

    fun formatNumberWithCommas(amount: Double): String {
        val formatter = NumberFormat.getNumberInstance(Locale("en", "IN"))
        formatter.maximumFractionDigits = 2
        return formatter.format(amount)
    }
}
