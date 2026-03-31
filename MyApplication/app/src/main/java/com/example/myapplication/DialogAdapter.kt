package com.example.myapplication


import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView

class DialogAdapter(private val dialogs: List<BaseDialog>, private val imageLoader: ImageLoader) :
    RecyclerView.Adapter<DialogAdapter.DialogViewHolder>() {

        private var placeholderPositions = mutableSetOf<Int>()

    class DialogViewHolder(itemView: View, viewType: Int) : RecyclerView.ViewHolder(itemView) {
        val sequenceNumberTextView: TextView = itemView.findViewById(R.id.sequenceNumberTextView)
        val avatarImageView: ImageView? = itemView.findViewByIdOrNull(R.id.avatarImageView, viewType != EMPTY_TYPE)
        val timeTextView: TextView = itemView.findViewById(R.id.timeTextView)
        val auditoriumTextView: TextView? = itemView.findViewByIdOrNull(R.id.auditoriumTextView, viewType != EMPTY_TYPE)
        val subjectTextView: TextView? = itemView.findViewByIdOrNull(R.id.subjectTextView, viewType != EMPTY_TYPE)
        val teacherNameTextView: TextView? = itemView.findViewByIdOrNull(R.id.teacherNameTextView, viewType != EMPTY_TYPE)

        private fun <T : View> View.findViewByIdOrNull(id: Int, condition: Boolean = true): T? {
            return if (condition) findViewById(id) else null
        }
    }

    companion object {
        const val EMPTY_TYPE = 0
        const val FULL_TYPE = 1
    }

    override fun getItemViewType(position: Int): Int {
        val dialog = dialogs[position]
        return if (dialog is Dialog) {
            FULL_TYPE
        } else {
            EMPTY_TYPE
        }
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): DialogViewHolder {
        val layoutId = when (viewType) {
            FULL_TYPE -> R.layout.dialog_item
            EMPTY_TYPE -> R.layout.empty_dialog_item
            else -> throw IllegalArgumentException("Unknown view type: $viewType")
        }

        val view = LayoutInflater.from(parent.context).inflate(layoutId, parent, false)
        return DialogViewHolder(view, viewType)
    }

    override fun onBindViewHolder(holder: DialogViewHolder, position: Int) {
        val dialog = dialogs[position]

        holder.sequenceNumberTextView.text = dialog.sequenceNumber.toString()
        holder.timeTextView.text = dialog.time

        if (dialog is Dialog) {
            holder.auditoriumTextView?.text = dialog.auditorium
            holder.subjectTextView?.text = dialog.subject
            holder.teacherNameTextView?.text = dialog.teacherName
            holder.avatarImageView?.let {
                imageLoader.loadImage(
                    imageUrl = dialog.teacherPhotoUrl,
                    imageView = it,
                    placeholder = R.drawable.baseline_person_24,
                    onPlaceholderSet = {
                        placeholderPositions.add(position)
                    },
                    onImageLoaded = {
                        if (placeholderPositions.contains(position)) {
                            placeholderPositions.remove(position)
                        }
                    }
                )
            }
        }
    }

    override fun getItemCount(): Int = dialogs.size
}
