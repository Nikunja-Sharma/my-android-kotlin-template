package com.nikunja.myapplication

import android.os.Bundle
import android.widget.Toast
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import com.nikunja.myapplication.databinding.ActivityMainBinding
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.BufferedReader
import java.io.InputStreamReader

class MainActivity : AppCompatActivity() {
    
    private lateinit var binding: ActivityMainBinding
    private var dockerManager: DockerManager? = null
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        binding = ActivityMainBinding.inflate(layoutInflater)
        setContentView(binding.root)
        
        dockerManager = DockerManager(this)
        
        setupUI()
        checkDockerInstallation()
    }
    
    private fun setupUI() {
        binding.btnInstallDocker.setOnClickListener {
            installDocker()
        }
        
        binding.btnStartUbuntu.setOnClickListener {
            startUbuntuContainer()
        }
        
        binding.btnStopUbuntu.setOnClickListener {
            stopUbuntuContainer()
        }
        
        binding.btnOpenTerminal.setOnClickListener {
            openTerminal()
        }
        
        binding.btnExecuteCommand.setOnClickListener {
            val command = binding.etCommand.text.toString()
            if (command.isNotEmpty()) {
                executeCommand(command)
            }
        }
    }
    
    private fun checkDockerInstallation() {
        lifecycleScope.launch {
            val isInstalled = dockerManager?.isDockerInstalled() ?: false
            updateStatus(if (isInstalled) "Docker is installed" else "Docker not found")
            binding.btnInstallDocker.isEnabled = !isInstalled
            binding.btnStartUbuntu.isEnabled = isInstalled
        }
    }
    
    private fun installDocker() {
        lifecycleScope.launch {
            updateStatus("Installing Docker...")
            val result = dockerManager?.installDocker()
            if (result == true) {
                updateStatus("Docker installed successfully!")
                checkDockerInstallation()
            } else {
                updateStatus("Failed to install Docker. Check logs.")
            }
        }
    }
    
    private fun startUbuntuContainer() {
        lifecycleScope.launch {
            updateStatus("Starting Ubuntu container...")
            val result = dockerManager?.startUbuntuContainer()
            if (result == true) {
                updateStatus("Ubuntu container started!")
                binding.btnOpenTerminal.isEnabled = true
                binding.btnStopUbuntu.isEnabled = true
            } else {
                updateStatus("Failed to start container")
            }
        }
    }
    
    private fun stopUbuntuContainer() {
        lifecycleScope.launch {
            updateStatus("Stopping Ubuntu container...")
            val result = dockerManager?.stopUbuntuContainer()
            if (result == true) {
                updateStatus("Ubuntu container stopped")
                binding.btnOpenTerminal.isEnabled = false
                binding.btnStopUbuntu.isEnabled = false
            } else {
                updateStatus("Failed to stop container")
            }
        }
    }
    
    private fun openTerminal() {
        lifecycleScope.launch {
            val result = dockerManager?.attachToContainer()
            if (result != null) {
                binding.tvOutput.text = result
            }
        }
    }
    
    private fun executeCommand(command: String) {
        lifecycleScope.launch {
            updateStatus("Executing: $command")
            val result = dockerManager?.executeCommand(command)
            if (result != null) {
                binding.tvOutput.append("\n$ $command\n$result")
                binding.etCommand.text?.clear()
            }
        }
    }
    
    private fun updateStatus(message: String) {
        binding.tvStatus.text = message
        Toast.makeText(this, message, Toast.LENGTH_SHORT).show()
    }
}
