package com.example.myapplication

import android.content.Context
import android.graphics.Color
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.LayoutInflater
import android.view.ViewGroup
import android.widget.GridLayout
import android.widget.TextView
import android.widget.Toast
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.RecyclerView
import kotlinx.coroutines.launch
import java.util.*

class WeekPagerAdapter(
    private val context: Context,
    private val monthTextView: TextView,
    private val yearTextView: TextView
) : RecyclerView.Adapter<WeekPagerAdapter.WeekViewHolder>() {

    var calendar: Calendar = Calendar.getInstance()

    var columnSelectedPosition: Int = if (calendar.get(Calendar.DAY_OF_WEEK) == Calendar.SUNDAY) {
        6
    } else {
        calendar.get(Calendar.DAY_OF_WEEK) - 2
    }

    val nameOfMonths = listOf(
        "ЯНВАРЬ", "ФЕВРАЛЬ", "МАРТ", "АПРЕЛЬ", "МАЙ", "ИЮНЬ", "ИЮЛЬ", "АВГУСТ", "СЕНТЯБРЬ", "ОКТЯБРЬ", "НОЯБРЬ", "ДЕКАБРЬ"
    )

    init {
        monthTextView.text = nameOfMonths[calendar.get(Calendar.MONTH)]
        yearTextView.text = calendar.get(Calendar.YEAR).toString()
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): WeekViewHolder {
        val weekGridLayout = LayoutInflater.from(context).inflate(
            R.layout.week_view, parent, false
        ) as GridLayout
        return WeekViewHolder(weekGridLayout)
    }

    override fun onBindViewHolder(holder: WeekViewHolder, position: Int) {
        val days = mutableListOf<DayData>()
        val shift = position - Int.MAX_VALUE / 2

        val week = (calendar.clone() as Calendar)
        week.add(Calendar.WEEK_OF_YEAR, shift)
        week.set(Calendar.DAY_OF_WEEK, Calendar.MONDAY)

        for (i in 0 until 7) {
            val day = DayData(
                day = week.get(Calendar.DAY_OF_MONTH),
                month = week.get(Calendar.MONTH),
                year = week.get(Calendar.YEAR)
            )
            days.add(day)
            week.add(Calendar.DAY_OF_MONTH, 1)
        }

        holder.bindWeek(days)
    }

    override fun getItemCount(): Int = Int.MAX_VALUE

    inner class WeekViewHolder(private val weekGridLayout: GridLayout) :
        RecyclerView.ViewHolder(weekGridLayout) {

        fun bindWeek(days: List<DayData>) {
            weekGridLayout.removeAllViews()
            val displayMetrics = context.resources.displayMetrics
            val screenWidthPx = displayMetrics.widthPixels
            val screenWidthDp = screenWidthPx / displayMetrics.density
            val paddingStartDp = weekGridLayout.paddingStart / displayMetrics.density
            val paddingEndDp = weekGridLayout.paddingEnd / displayMetrics.density
            val totalPaddingDp = paddingStartDp + paddingEndDp
            val cellWidthDp = (screenWidthDp - totalPaddingDp) / 7

            days.forEachIndexed { columnIndex, dayData ->
                val dayTextView = TextView(context).apply {
                    text = dayData.day.toString()
                    layoutParams = GridLayout.LayoutParams().apply {
                        width = TypedValue.applyDimension(
                            TypedValue.COMPLEX_UNIT_DIP,
                            cellWidthDp,
                            displayMetrics
                        ).toInt()
                        height = width
                    }
                    textSize = 14f
                    gravity = Gravity.CENTER

                    setTextColor(Color.BLACK)
                }

                if (dayData.day == calendar.get(Calendar.DAY_OF_MONTH) &&
                    dayData.month == calendar.get(Calendar.MONTH) &&
                    dayData.year == calendar.get(Calendar.YEAR)
                ) {
                    dayTextView.setTextColor(Color.RED)
                }

                if (columnIndex == columnSelectedPosition) {
                    dayTextView.setBackgroundResource(R.drawable.circle_shape)
                }

                dayTextView.setOnClickListener {
                    columnSelectedPosition = columnIndex
                    monthTextView.text = nameOfMonths[dayData.month]
                    yearTextView.text = dayData.year.toString()
                    notifyDataSetChanged()
                }
                weekGridLayout.addView(dayTextView)
            }
        }
    }
}
