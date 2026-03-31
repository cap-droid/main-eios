package com.example.myapplication

import android.content.Intent
import android.os.Bundle
import android.text.Editable
import android.text.TextWatcher
import android.util.Log
import android.widget.Button
import android.widget.EditText
import android.widget.TextView
import android.widget.Toast
import androidx.activity.enableEdgeToEdge
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.lifecycle.lifecycleScope
import com.google.android.material.textfield.TextInputLayout
import kotlinx.coroutines.launch

class LoginActivity : AppCompatActivity() {
    private lateinit var usernameInputLayout: TextInputLayout
    private lateinit var passwordInputLayout: TextInputLayout
    private lateinit var username: EditText
    private lateinit var password: EditText
    private lateinit var loginButton: Button
    private lateinit var errorText: TextView

    private lateinit var authController: Controller

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContentView(R.layout.activity_login)

        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main)) { v, insets ->
            val systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom)
            insets
        }
        username = findViewById(R.id.username)
        password = findViewById(R.id.password)
        usernameInputLayout = findViewById(R.id.usernameInputLayout)
        passwordInputLayout = findViewById(R.id.passwordInputLayout)
        loginButton = findViewById(R.id.loginButton)
        errorText = findViewById(R.id.errorText)

        setupTextWatchers()

        authController = Controller(this)

        loginButton.setOnClickListener {
            val usernameText = username.text.toString()
            val passwordText = password.text.toString()

            var hasError = false

            if (usernameText.isEmpty()) {
                usernameInputLayout.error = "Введите логин"
                hasError = true
            } else {
                usernameInputLayout.error = null
            }

            if (passwordText.isEmpty()) {
                passwordInputLayout.error = "Введите пароль"
                hasError = true
            } else {
                passwordInputLayout.error = null
            }

            if (hasError) return@setOnClickListener

            register(usernameText, passwordText)
        }
    }

    private fun register(username: String, password: String) {
        lifecycleScope.launch {
            when (val error = authController.authenticate(username, password)) {
                is Error.HttpError -> {
                    if (error.code == 400) {
                        runOnUiThread {
                            errorText.text = "Неверный логин или пароль"
                        }
                    } else {
                        runOnUiThread {
                            errorText.text = "Ошибка сервера: ${error.code}"
                        }
                    }
                }
                Error.NetworkError ->
                    Toast.makeText(this@LoginActivity, "Ошибка сети, проверьте подключение", Toast.LENGTH_SHORT).show()
                Error.UnknownError ->
                    Toast.makeText(this@LoginActivity, "Произошла неизвестная ошибка", Toast.LENGTH_SHORT).show()
                null -> openMainActivity()
                else -> {
                    Log.w("Register", "Unhandled error type: $error")
                }
            }
        }
    }

    private fun openMainActivity() {
        val intent = Intent(this, MainActivity::class.java)
        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        startActivity(intent)
    }

    private fun setupTextWatchers() {
        username.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}

            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                if (s.isNullOrEmpty()) {
                    usernameInputLayout.error = "Введите логин"
                } else {
                    usernameInputLayout.isErrorEnabled = false
                }
                errorText.text = null
            }

            override fun afterTextChanged(s: Editable?) {}
        })

        password.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}

            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                if (s.isNullOrEmpty()) {
                    passwordInputLayout.error = "Введите пароль"
                } else {
                    passwordInputLayout.isErrorEnabled = false
                }
                errorText.text = null
            }

            override fun afterTextChanged(s: Editable?) {}
        })
    }
}
