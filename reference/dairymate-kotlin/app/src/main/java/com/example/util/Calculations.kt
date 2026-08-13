package com.example.util

import com.example.data.model.MilkRecord
import com.example.data.model.WeeklyBill

object Calculations {

    data class DailyMilkSummary(
        val cowDay: Double,
        val cowNight: Double,
        val cowTotal: Double,
        val buffaloDay: Double,
        val buffaloNight: Double,
        val buffaloTotal: Double,
        val dayTotal: Double,
        val nightTotal: Double,
        val totalMilk: Double
    )

    fun calculateDailyTotal(
        cowDay: Double,
        cowNight: Double,
        buffaloDay: Double,
        buffaloNight: Double
    ): DailyMilkSummary {
        val cowTotal = cowDay + cowNight
        val buffaloTotal = buffaloDay + buffaloNight
        val dayTotal = cowDay + buffaloDay
        val nightTotal = cowNight + buffaloNight
        val totalMilk = cowTotal + buffaloTotal
        return DailyMilkSummary(
            cowDay = cowDay,
            cowNight = cowNight,
            cowTotal = cowTotal,
            buffaloDay = buffaloDay,
            buffaloNight = buffaloNight,
            buffaloTotal = buffaloTotal,
            dayTotal = dayTotal,
            nightTotal = nightTotal,
            totalMilk = totalMilk
        )
    }

    fun calculateWeeklyMilk(records: List<MilkRecord>): Double {
        return records.sumOf { it.totalMilk }
    }

    fun calculateMonthlyMilk(records: List<MilkRecord>): Double {
        return records.sumOf { it.totalMilk }
    }

    fun calculateWeeklyBill(
        records: List<MilkRecord>,
        cowRate: Double,
        buffaloRate: Double,
        startDate: String,
        endDate: String
    ): WeeklyBill {
        val cowQty = records.sumOf { it.cowTotal }
        val buffaloQty = records.sumOf { it.buffaloTotal }
        val cowAmount = cowQty * cowRate
        val buffaloAmount = buffaloQty * buffaloRate
        val totalAmount = cowAmount + buffaloAmount

        return WeeklyBill(
            startDate = startDate,
            endDate = endDate,
            cowQuantity = cowQty,
            buffaloQuantity = buffaloQty,
            cowRate = cowRate,
            buffaloRate = buffaloRate,
            cowAmount = cowAmount,
            buffaloAmount = buffaloAmount,
            totalAmount = totalAmount
        )
    }

    fun calculateExpectedCalvingDate(
        breedingDate: String,
        category: String,
        cowGestationDays: Int = 283,
        buffaloGestationDays: Int = 310
    ): String {
        val gestationDays = if (category.equals("Buffalo", ignoreCase = true)) {
            buffaloGestationDays
        } else {
            cowGestationDays
        }
        return DateUtils.addDaysToIso(breedingDate, gestationDays)
    }

    fun calculateAverageDailyMilk(totalMilk: Double, totalDays: Int): Double {
        if (totalDays <= 0) return 0.0
        return totalMilk / totalDays
    }
}
