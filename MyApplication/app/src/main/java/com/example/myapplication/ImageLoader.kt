package com.example.myapplication

import android.content.Context
import android.graphics.Bitmap
import android.graphics.drawable.Drawable
import android.widget.ImageView
import com.bumptech.glide.Glide
import com.bumptech.glide.request.target.CustomTarget
import com.bumptech.glide.request.transition.Transition

class ImageLoader(private val context: Context) {

    private val imageCache = mutableMapOf<String, Bitmap>()

    fun loadImage(
        imageUrl: String,
        imageView: ImageView,
        placeholder: Int,
        onPlaceholderSet: (() -> Unit)? = null,
        onImageLoaded: (() -> Unit)? = null
    ) {
        imageView.setImageResource(placeholder)
        onPlaceholderSet?.invoke()

        imageCache[imageUrl]?.let {
            imageView.setImageBitmap(it)
            onImageLoaded?.invoke()
            return
        }

        Glide.with(context)
            .asBitmap()
            .load(imageUrl)
            .into(object : CustomTarget<Bitmap>() {
                override fun onResourceReady(resource: Bitmap, transition: Transition<in Bitmap>?) {
                    imageCache[imageUrl] = resource
                    imageView.setImageBitmap(resource)
                    onImageLoaded?.invoke()
                }

                override fun onLoadCleared(placeholder: Drawable?) {
                    imageView.setImageDrawable(placeholder)
                }
            })
    }
}
