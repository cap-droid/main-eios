package com.example.myapplication

import android.os.Bundle
import android.util.Log
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.GridLayout
import android.widget.ImageButton
import android.widget.TextView
import android.widget.Toast
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import androidx.viewpager2.widget.ViewPager2
import com.example.myapplication.databinding.FragmentBlank1Binding
import kotlinx.coroutines.launch
import java.util.*

class BlankFragment1 : Fragment(), OnDateSelectedListener {

    private lateinit var weekViewPager: ViewPager2
    private lateinit var weekPagerAdapter: WeekPagerAdapter
    private lateinit var monthTextView: TextView
    private lateinit var yearTextView: TextView
    private lateinit var leftButton: ImageButton
    private lateinit var rightButton: ImageButton
    private lateinit var recyclerView: RecyclerView
    private lateinit var gridLayout: GridLayout

    private lateinit var controller: Controller
    private var dialogList: List<List<BaseDialog>> = emptyList()
    private lateinit var imageLoader: ImageLoader

    private var _binding: FragmentBlank1Binding? = null
    private val binding get() = _binding!!

    private val bounds = listOf(
        "08:00-09:30", "09:45-11:15", "11:35-13:05", "13:20-14:50", "15:00-16:30", "16:40-18:10", "18:15-19:45", "19:45-21:20"
    )

    override fun onCreateView(
        inflater: LayoutInflater,
        container: ViewGroup?,
        savedInstanceState: Bundle?
    ): View {
        _binding = FragmentBlank1Binding.inflate(inflater, container, false)
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        initializeViews()
        setupViewPager()
        setupButtons()

        controller = Controller(requireContext())
        imageLoader = ImageLoader(requireContext())

        val day = DayData(
            day = weekPagerAdapter.calendar.get(Calendar.DAY_OF_MONTH),
            month = weekPagerAdapter.calendar.get(Calendar.MONTH),
            year = weekPagerAdapter.calendar.get(Calendar.YEAR)
        )
        onDateSelected(day)
    }

    override fun onDateSelected(dayData: DayData) {
        lifecycleScope.launch {
            try {
                val date = "${dayData.year}-${(dayData.month + 1).toString().padStart(2, '0')}-${dayData.day.toString().padStart(2, '0')}"

                val timetableResponse = controller.getStudentTimeTable(date)
                Log.d("API Response", "Received timetable: $timetableResponse")

                if(timetableResponse != null) {
                    dialogList = mapTimetableResponseToDialog(timetableResponse)
                }

                updateGridLayoutWithButtons()
                updateRecyclerView(dialogList, 0)
            } catch (e: Exception) {
                Log.e("Error", "Error loading timetable", e)
                Toast.makeText(requireContext(), "Error loading timetable", Toast.LENGTH_SHORT).show()
            }
        }
    }

    private var selectedButton: Button? = null // Переменная для отслеживания выбранной кнопки

    private fun updateGridLayoutWithButtons() {
        gridLayout.removeAllViews()
        if (dialogList.size == 1) {
            gridLayout.isVisible = false
        } else {
            gridLayout.isVisible = true
            gridLayout.columnCount = dialogList.size

            for (i in dialogList.indices) {
                val buttonLabel = "Подгруппа ${(i + 1)}"
                val button = Button(requireContext()).apply {
                    layoutParams = GridLayout.LayoutParams().apply {
                        width = GridLayout.LayoutParams.WRAP_CONTENT
                        height = GridLayout.LayoutParams.WRAP_CONTENT
                        columnSpec = GridLayout.spec(GridLayout.UNDEFINED, 1f)
                        rowSpec = GridLayout.spec(GridLayout.UNDEFINED, 1f)
                    }
                    text = buttonLabel
                    textSize = 14f
                    setBackgroundResource(R.drawable.button_selector)
                    if(i == 0){
                        isSelected = true
                        selectedButton = this
                    }
                }

                button.setOnClickListener {
                    selectedButton?.isSelected = false
                    button.isSelected = true
                    updateRecyclerView(dialogList, i)
                    selectedButton = button
                }

                gridLayout.addView(button)
            }
        }
    }

    private fun updateRecyclerView(dialogList: List<List<BaseDialog>>, item: Int) {
        val dialogAdapter:DialogAdapter = if(dialogList.isEmpty()){
            DialogAdapter(emptyList(), imageLoader)
        }else {
            DialogAdapter(dialogList[item], imageLoader)

        }
        recyclerView.layoutManager = LinearLayoutManager(requireContext())
        recyclerView.adapter = dialogAdapter
    }

    private fun mapTimetableResponseToDialog(timetableResponses: List<TimetableResponse>?): List<List<BaseDialog>> {
        if (timetableResponses.isNullOrEmpty()) return emptyList()

        var subgroupCount = 0

        timetableResponses.forEach { timetableResponse ->
            timetableResponse.timeTable.lessons.forEach { lesson ->
                if (lesson.subgroupCount > subgroupCount) {
                    subgroupCount = lesson.subgroupCount
                }
            }
        }

        val subgroupTimetables = mutableListOf<List<BaseDialog>>()

        if (subgroupCount != 0) {
            for(i in 0 until subgroupCount) {
                val lessonsForThisPeriod = mutableListOf<BaseDialog>()

                timetableResponses.forEach { timetableResponse ->
                    timetableResponse.timeTable.lessons.forEach { lesson ->
                        lesson.disciplines.forEach { discipline ->
                            if (discipline.subgroupNumber == i + 1 || discipline.subgroupNumber == 0) {
                                if(lessonsForThisPeriod.isEmpty() && lesson.number != 1){
                                    val dialog = BaseDialog(
                                        sequenceNumber = 1,
                                        time = bounds[0]
                                    )
                                    lessonsForThisPeriod.add(dialog)
                                }
                                while(lessonsForThisPeriod.isNotEmpty() && lessonsForThisPeriod[lessonsForThisPeriod.size - 1].sequenceNumber != lesson.number - 1){
                                    val dialog = BaseDialog(
                                        sequenceNumber = lessonsForThisPeriod[lessonsForThisPeriod.size - 1].sequenceNumber + 1,
                                        time = bounds[lessonsForThisPeriod[lessonsForThisPeriod.size - 1].sequenceNumber - 1]
                                    )
                                    lessonsForThisPeriod.add(dialog)
                                }
                                val dialog = Dialog(
                                    subject = discipline.title,
                                    teacherName = transformString(discipline.teacher.fio),
                                    teacherPhotoUrl = discipline.teacher.photo.urlSmall,
                                    auditorium = "${discipline.auditorium.number} (к.${discipline.auditorium.campusTitle})",
                                    sequenceNumber = lesson.number,
                                    time = bounds[lesson.number - 1]
                                )
                                lessonsForThisPeriod.add(dialog)
                            }
                        }
                    }
                }
                subgroupTimetables.add(lessonsForThisPeriod)
            }
        } else {
            val generalTimetable = mutableListOf<BaseDialog>()
            timetableResponses.forEach { timetableResponse ->
                timetableResponse.timeTable.lessons.forEach { lesson ->
                    lesson.disciplines.forEach { discipline ->
                        if(generalTimetable.isEmpty() && lesson.number != 1){
                            val dialog = BaseDialog(
                                sequenceNumber = 1,
                                time = bounds[0]
                            )
                            generalTimetable.add(dialog)
                        }
                        while(generalTimetable.isNotEmpty() && generalTimetable[generalTimetable.size - 1].sequenceNumber != lesson.number - 1){
                            val dialog = BaseDialog(
                                sequenceNumber = generalTimetable[generalTimetable.size - 1].sequenceNumber + 1,
                                time = bounds[generalTimetable[generalTimetable.size - 1].sequenceNumber - 1]
                            )
                            generalTimetable.add(dialog)
                        }
                        val dialog = Dialog(
                            subject = discipline.title,
                            teacherName = transformString(discipline.teacher.fio),
                            teacherPhotoUrl = discipline.teacher.photo.urlSmall,
                            auditorium = "${discipline.auditorium.number} (к.${discipline.auditorium.campusTitle})",
                            sequenceNumber = lesson.number,
                            time = bounds[lesson.number - 1]
                        )
                        generalTimetable.add(dialog)
                    }
                }
            }
            subgroupTimetables.add(generalTimetable)
        }

        return subgroupTimetables
    }

    private fun transformString(input: String): String {
        val regex = Regex("(\\w+|\\s+|-)")
        return regex.findAll(input.lowercase())
            .joinToString("") { matchResult ->
                val segment = matchResult.value
                if (segment.trim().isEmpty() || segment == "-") segment else segment.replaceFirstChar { it.uppercase() }
            }
    }

    private fun initializeViews() {
        monthTextView = binding.month
        yearTextView = binding.year
        weekViewPager = binding.weekViewPager
        leftButton = binding.arrowLeft
        rightButton = binding.arrowRight
        recyclerView = binding.recyclerView
        gridLayout = binding.buttons
    }

    private fun setupViewPager() {
        weekPagerAdapter = WeekPagerAdapter(requireContext(), monthTextView, yearTextView, this)
        weekViewPager.adapter = weekPagerAdapter
        weekViewPager.setCurrentItem(Int.MAX_VALUE / 2, false)

        weekViewPager.registerOnPageChangeCallback(object : ViewPager2.OnPageChangeCallback() {
            private var pendingPosition: Int? = null

            override fun onPageSelected(position: Int) {
                super.onPageSelected(position)
                pendingPosition = position
            }

            override fun onPageScrollStateChanged(state: Int) {
                super.onPageScrollStateChanged(state)
                if (state == ViewPager2.SCROLL_STATE_IDLE && pendingPosition != null) {
                    updateMonthYearDisplay(pendingPosition!!)
                    pendingPosition = null
                }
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
        val day = DayData(
            day = week.get(Calendar.DAY_OF_MONTH),
            month = week.get(Calendar.MONTH),
            year = week.get(Calendar.YEAR)
        )
        onDateSelected(day)
    }

    private fun setupButtons() {
        leftButton.setOnClickListener {
            weekViewPager.setCurrentItem(weekViewPager.currentItem - 1, true)
        }

        rightButton.setOnClickListener {
            weekViewPager.setCurrentItem(weekViewPager.currentItem + 1, true)
        }
    }

    override fun onDestroyView() {
        super.onDestroyView()
        _binding = null
    }
}
