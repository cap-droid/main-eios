package com.example.myapplication

import android.os.Bundle
import android.widget.ImageButton
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.viewpager2.widget.ViewPager2
import java.util.*

class MainActivity : AppCompatActivity() {

    private lateinit var weekViewPager: ViewPager2
    private lateinit var weekPagerAdapter: WeekPagerAdapter
    private lateinit var monthTextView: TextView
    private lateinit var yearTextView: TextView
    private lateinit var leftButton: ImageButton
    private lateinit var rightButton: ImageButton

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        initializeViews()
        setupViewPager()
        setupButtons()
    }

    private fun initializeViews() {
        monthTextView = findViewById(R.id.month)
        yearTextView = findViewById(R.id.year)
        weekViewPager = findViewById(R.id.weekViewPager)
        leftButton = findViewById(R.id.arrow_left)
        rightButton = findViewById(R.id.arrow_right)
    }

    private fun setupViewPager() {
        weekPagerAdapter = WeekPagerAdapter(this, monthTextView, yearTextView)
        weekViewPager.adapter = weekPagerAdapter
        weekViewPager.setCurrentItem(Int.MAX_VALUE / 2, false)

        weekViewPager.registerOnPageChangeCallback(object : ViewPager2.OnPageChangeCallback() {
            override fun onPageSelected(position: Int) {
                super.onPageSelected(position)
                updateMonthYearDisplay(position)
            }
        })
    }

    private fun updateMonthYearDisplay(position: Int) {
        val shift = position - Int.MAX_VALUE / 2
        val week = (weekPagerAdapter.calendar.clone() as Calendar)
        week.add(Calendar.WEEK_OF_YEAR, shift)
        week.set(Calendar.DAY_OF_WEEK, Calendar.MONDAY)
        week.add(Calendar.DAY_OF_MONTH, weekPagerAdapter.columnSelectedPosition)

        monthTextView.text = weekPagerAdapter.nameOfMonths[week.get(Calendar.MONTH)]
        yearTextView.text = week.get(Calendar.YEAR).toString()
    }

    private fun setupButtons() {
        leftButton.setOnClickListener {
            weekViewPager.setCurrentItem(weekViewPager.currentItem - 1, true)
        }

        rightButton.setOnClickListener {
            weekViewPager.setCurrentItem(weekViewPager.currentItem + 1, true)
        }
    }
}
