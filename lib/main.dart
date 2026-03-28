import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FastAPI MySQL OTP Login',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controllers to get text from fields
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _isOtpSent = false;
  bool _isLoading = false;

  // CONNECTION SETTINGS: 
  // Use '10.0.2.2' for Android Emulator 
  // Use '127.0.0.1' for iOS Simulator or Web
  final String _apiUrl = "http://127.0.0.1:8000"; 

  // Function to handle the first step of Login (MySQL check + Email API)
  Future<void> _handleLogin() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('$_apiUrl/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": _emailController.text,
          "password": _passwordController.text,
        }),
      );

      if (response.statusCode == 200) {
        setState(() => _isOtpSent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("OTP Sent! Check your email.")),
        );
      } else {
        final error = jsonDecode(response.body);
        _showError(error['detail'] ?? "Login failed");
      }
    } catch (e) {
      _showError("Could not connect to backend. Check if uvicorn is running.");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Function to handle OTP Verification
  Future<void> _handleVerify() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse('$_apiUrl/verify-otp'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": _emailController.text,
          "otp_code": _otpController.text,
        }),
      );

      if (response.statusCode == 200) {
        // Navigate to Welcome Page on Success
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => WelcomePage(email: _emailController.text)),
        );
      } else {
        _showError("Invalid OTP code");
      }
    } catch (e) {
      _showError("Connection error.");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("User Login")),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_isOtpSent) ...[
              const Text("Enter MySQL Credentials", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(controller: _emailController, decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _passwordController, obscureText: true, decoration: const InputDecoration(labelText: "Password", border: OutlineInputBorder())),
              const SizedBox(height: 20),
              _isLoading 
                ? const CircularProgressIndicator() 
                : ElevatedButton(onPressed: _handleLogin, child: const Text("LOGIN & SEND OTP")),
            ] else ...[
              const Text("Verify Your Identity", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text("Enter the 6-digit code sent to ${_emailController.text}"),
              const SizedBox(height: 20),
              TextField(controller: _otpController, decoration: const InputDecoration(labelText: "OTP Code", border: OutlineInputBorder())),
              const SizedBox(height: 20),
              _isLoading 
                ? const CircularProgressIndicator() 
                : ElevatedButton(onPressed: _handleVerify, child: const Text("VERIFY & LOG IN")),
              TextButton(onPressed: () => setState(() => _isOtpSent = false), child: const Text("Back to Login")),
            ],
          ],
        ),
      ),
    );
  }
}

// Welcome Page (Target for Step 5)
class WelcomePage extends StatelessWidget {
  final String email;
  const WelcomePage({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_user, size: 100, color: Colors.green),
            const SizedBox(height: 20),
            const Text("Login Successful!", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text("Welcome back,", style: TextStyle(fontSize: 18, color: Colors.grey[700])),
            Text(email, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: Colors.blue)),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginPage())),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text("LOGOUT", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}