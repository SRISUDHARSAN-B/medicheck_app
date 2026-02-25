import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

const String FLASK_SERVER_IP = 'http://127.0.0.1:5000';

void main() {
  runApp(const MedicheckApp());
}

class MedicheckApp extends StatelessWidget {
  const MedicheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medicheck AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.teal.shade700,
          foregroundColor: Colors.white,
          elevation: 4,
        ),
      ),
      home: const SymptomSelectorScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// Helper function to format symptom names (e.g., 'high_fever' -> 'High Fever')
String formatSymptom(String s) {
  return s.replaceAll('_', ' ').trim().toUpperCase();
}

class SymptomSelectorScreen extends StatefulWidget {
  const SymptomSelectorScreen({super.key});

  @override
  State<SymptomSelectorScreen> createState() => _SymptomSelectorScreenState();
}

class _SymptomSelectorScreenState extends State<SymptomSelectorScreen> {
  List<String> _availableSymptoms = [];
  final Set<String> _selectedSymptoms = {};
  String _predictionResult = 'Select symptoms and press Check.';
  String _confidence = '';
  bool _isLoadingSymptoms = true;
  bool _isLoadingPrediction = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchSymptoms();
  }

  // --- API Functions ---

  Future<void> _fetchSymptoms() async {
    setState(() {
      _isLoadingSymptoms = true;
      _errorMessage = '';
    });
    try {
      final url = Uri.parse('$FLASK_SERVER_IP/symptoms');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _availableSymptoms = data.cast<String>();
          _isLoadingSymptoms = false;
        });
      } else {
        setState(() {
          _errorMessage =
              'Failed to load symptoms: Server returned ${response.statusCode}';
          _isLoadingSymptoms = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage =
            'Connection Error: Could not reach Flask server at $FLASK_SERVER_IP';
        _isLoadingSymptoms = false;
      });
    }
  }

  Future<void> _getPrediction() async {
    if (_selectedSymptoms.isEmpty) {
      _showCustomSnackBar(context, 'Please select at least one symptom.');
      return;
    }

    setState(() {
      _isLoadingPrediction = true;
      _predictionResult = 'Checking...';
      _confidence = '';
    });

    try {
      final url = Uri.parse('$FLASK_SERVER_IP/predict');
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: json.encode({
              'selected_symptoms': _selectedSymptoms.toList(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _predictionResult = data['disease'] ?? 'Error fetching prediction.';
          _confidence = data['confidence'] ?? '';
        });
      } else {
        final errorData = json.decode(response.body);
        setState(() {
          _predictionResult =
              'Server Error: ${response.statusCode}. ${errorData['error'] ?? 'Unknown.'}';
          _confidence = '';
        });
      }
    } catch (e) {
      setState(() {
        _predictionResult = 'Connection failed. Check your IP/server status.';
        _confidence = '';
      });
    } finally {
      setState(() {
        _isLoadingPrediction = false;
      });
    }
  }

  // --- UI Logic ---

  void _toggleSymptom(String symptom) {
    setState(() {
      if (_selectedSymptoms.contains(symptom)) {
        _selectedSymptoms.remove(symptom);
      } else {
        _selectedSymptoms.add(symptom);
      }
      _predictionResult = 'Select symptoms and press Check.';
      _confidence = '';
    });
  }

  void _showCustomSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicheck AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchSymptoms,
            tooltip: 'Reload Symptoms',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPredictionCard(context),
            const SizedBox(height: 24),
            _buildSymptomsHeader(context),
            const SizedBox(height: 12),
            _buildSymptomList(),
            const SizedBox(height: 32),
            _buildCheckButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildPredictionCard(BuildContext context) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.teal.shade50, Colors.teal.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Potential Diagnosis:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.teal.shade800,
              ),
            ),
            const SizedBox(height: 8),
            _isLoadingPrediction
                ? const LinearProgressIndicator(color: Colors.teal)
                : Text(
                    _predictionResult,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color:
                          _predictionResult.contains('Error') ||
                              _predictionResult.contains('Select')
                          ? Colors.grey.shade600
                          : Colors.teal.shade900,
                    ),
                  ),
            if (_confidence.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Confidence: $_confidence',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.teal.shade700,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSymptomsHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Your Symptoms (${_selectedSymptoms.length})',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Symptoms available: ${_availableSymptoms.length}',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildSymptomList() {
    if (_isLoadingSymptoms) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Error: $_errorMessage',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: _availableSymptoms.map((symptom) {
        final isSelected = _selectedSymptoms.contains(symptom);
        return FilterChip(
          label: Text(
            formatSymptom(symptom),
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? Colors.white : Colors.teal.shade700,
            ),
          ),
          selected: isSelected,
          onSelected: (_) => _toggleSymptom(symptom),
          backgroundColor: Colors.teal.shade50,
          selectedColor: Colors.teal.shade400,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: isSelected ? Colors.teal.shade700 : Colors.teal.shade300,
              width: 1.5,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCheckButton() {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.teal.shade300.withOpacity(0.5),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
        borderRadius: BorderRadius.circular(12),
      ),
      child: ElevatedButton.icon(
        onPressed: _isLoadingSymptoms || _isLoadingPrediction
            ? null
            : _getPrediction,
        icon: _isLoadingPrediction
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons.check_circle_outline,
                size: 28,
                color: Colors.white,
              ),
        label: Text(
          _isLoadingPrediction ? 'Processing...' : 'Check My Health',
          style: const TextStyle(
            fontSize: 18,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.teal.shade700,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}
