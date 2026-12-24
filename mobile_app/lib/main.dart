
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const Color navy = Color(0xFF17324D);
const Color teal = Color(0xFF148C86);
const Color pageBackground = Color(0xFFF5F8FA);

const String apiBaseUrl = 'http://10.0.2.2:8000';

void main() {
  runApp(const DdiCheckerApp());
}

class DdiCheckerApp extends StatelessWidget {
  const DdiCheckerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DDI Checker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: pageBackground,
        colorScheme: ColorScheme.fromSeed(seedColor: teal),
        appBarTheme: const AppBarTheme(
          backgroundColor: pageBackground,
          foregroundColor: navy,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE5EB)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE5EB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: teal, width: 1.5),
          ),
        ),
      ),
      home: const MainNavigation(),
    );
  }
}

// ============================================================
// MAIN NAVIGATION
// Correct order: Drug Checker, Chatbot, Doctor Finder.
// Each destination matches the page at the same index.
// ============================================================

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  final List<Widget> pages = const [
    DrugCheckerScreen(),
    ChatbotScreen(),
    DoctorFinderScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication),
            label: 'Drug Checker',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chatbot',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_hospital_outlined),
            selectedIcon: Icon(Icons.local_hospital),
            label: 'Doctor Finder',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DRUG INTERACTION CHECKER
// ============================================================

class DrugCheckerScreen extends StatefulWidget {
  const DrugCheckerScreen({super.key});

  @override
  State<DrugCheckerScreen> createState() => _DrugCheckerScreenState();
}

class _DrugCheckerScreenState extends State<DrugCheckerScreen> {
  final TextEditingController drug1Controller = TextEditingController();
  final TextEditingController drug2Controller = TextEditingController();

  bool isLoading = false;
  String severity = '';
  String description = '';
  String resultDrug1 = '';
  String resultDrug2 = '';
  String errorMessage = '';

  Color get severityColor {
    final value = severity.toLowerCase();

    if (value.contains('severe') || value.contains('major')) {
      return Colors.red.shade700;
    }
    if (value.contains('moderate')) {
      return Colors.orange.shade800;
    }
    if (value.contains('minor') || value.contains('low')) {
      return Colors.green.shade700;
    }
    if (value.contains('input required')) {
      return navy;
    }
    if (value.contains('error')) {
      return Colors.red.shade700;
    }
    return navy;
  }

  Future<void> checkInteractions() async {
    final drug1 = drug1Controller.text.trim();
    final drug2 = drug2Controller.text.trim();

    FocusScope.of(context).unfocus();

    if (drug1.isEmpty || drug2.isEmpty) {
      setState(() {
        severity = 'Input Required';
        description = 'Please enter both drug names.';
        resultDrug1 = '';
        resultDrug2 = '';
        errorMessage = '';
      });
      return;
    }

    setState(() {
      isLoading = true;
      severity = '';
      description = '';
      errorMessage = '';
      resultDrug1 = '';
      resultDrug2 = '';
    });

    try {
      final response = await http
          .post(
            Uri.parse('$apiBaseUrl/check-interactions'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode([drug1, drug2]),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final interactions = data['interactions'] as List<dynamic>?;

      if (data.containsKey('error')) {
        setState(() {
          severity = 'Error';
          description = data['error'].toString();
          resultDrug1 = drug1;
          resultDrug2 = drug2;
        });
      } else if (interactions == null || interactions.isEmpty) {
        setState(() {
          severity = 'Not found';
          description =
              'No matching interaction record was returned. '
              'This does not mean the combination is safe.';
          resultDrug1 = drug1;
          resultDrug2 = drug2;
        });
      } else {
        final result = interactions.first as Map<String, dynamic>;

        setState(() {
          severity = result['severity']?.toString() ?? 'Unknown';
          description = result['description']?.toString() ??
              'No description is available for this record.';
          resultDrug1 = result['drug1']?.toString() ?? drug1;
          resultDrug2 = result['drug2']?.toString() ?? drug2;
        });
      }
    } catch (e) {
      setState(() {
        severity = 'Error';
        description =
            'Could not connect to the checker. Confirm that the backend '
            'is running and try again.';
        errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    drug1Controller.dispose();
    drug2Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.health_and_safety_outlined, color: teal),
            SizedBox(width: 10),
            Text(
              'DDI Checker',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.medical_services_outlined,
                    color: Colors.white,
                    size: 34,
                  ),
                  SizedBox(height: 18),
                  Text(
                    'Check before you combine.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Explore potential drug–drug interactions '
                    'using the available interaction dataset.',
                    style: TextStyle(
                      color: Color(0xFFD9E6EF),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Text(
              'Check an interaction',
              style: TextStyle(
                color: navy,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Enter the names of two medicines.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: drug1Controller,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'First drug',
                hintText: 'e.g. Aspirin',
                prefixIcon: Icon(Icons.medication_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: drug2Controller,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Second drug',
                hintText: 'e.g. Warfarin',
                prefixIcon: Icon(Icons.medication_outlined),
              ),
              onSubmitted: (_) => checkInteractions(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: isLoading ? null : checkInteractions,
                style: FilledButton.styleFrom(
                  backgroundColor: teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: isLoading
                    ? const SizedBox(
                        height: 19,
                        width: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.search),
                label: Text(
                  isLoading ? 'Checking...' : 'Check interaction',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (severity.isNotEmpty) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE0E8ED)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RESULT',
                      style: TextStyle(
                        color: Colors.black54,
                        letterSpacing: 1.3,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (resultDrug1.isNotEmpty)
                      Text(
                        '$resultDrug1 + $resultDrug2',
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: severityColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        severity,
                        style: TextStyle(
                          color: severityColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(description, style: const TextStyle(height: 1.5)),
                    if (errorMessage.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Check the backend terminal for additional details.',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: navy),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This tool is for informational and educational '
                      'purposes only. Dataset results may be incomplete. '
                      'A missing record does not establish that a drug '
                      'combination is safe. Consult a qualified healthcare '
                      'professional before making medication decisions.',
                      style: TextStyle(
                        color: navy,
                        height: 1.5,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CHATBOT
// ============================================================

class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({
    required this.text,
    required this.isUser,
  });
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<ChatMessage> messages = [
    ChatMessage(
      text: 'Hello! I can explain how the DDI Checker works and what '
          'its severity labels mean. What would you like to know?',
      isUser: false,
    ),
  ];

  bool isSending = false;

  Future<void> sendMessage() async {
    final message = messageController.text.trim();

    if (message.isEmpty || isSending) return;

    setState(() {
      messages.add(ChatMessage(text: message, isUser: true));
      isSending = true;
    });

    messageController.clear();
    scrollToBottom();

    try {
      final response = await http
          .post(
            Uri.parse('$apiBaseUrl/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'message': message}),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}.');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final reply = data['reply']?.toString() ??
          'The server returned no response. Please try again.';

      if (!mounted) return;

      setState(() {
        messages.add(ChatMessage(text: reply, isUser: false));
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        messages.add(
          ChatMessage(
            text: 'I could not connect to the chatbot. Please confirm '
                'that the backend is running and try again.',
            isUser: false,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() => isSending = false);
        scrollToBottom();
      }
    }
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.support_agent, color: teal),
            SizedBox(width: 10),
            Text(
              'DDI Assistant',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.health_and_safety_outlined,
                    color: Colors.white,
                    size: 27,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'How can I help?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Ask about severity labels or how this checker '
                          'works. This assistant does not provide '
                          'personalised medical advice.',
                          style: TextStyle(
                            color: Color(0xFFD9E6EF),
                            height: 1.4,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];

                  return Align(
                    alignment: message.isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.82,
                      ),
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: message.isUser ? navy : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(
                            message.isUser ? 18 : 4,
                          ),
                          bottomRight: Radius.circular(
                            message.isUser ? 4 : 18,
                          ),
                        ),
                        border: message.isUser
                            ? null
                            : Border.all(color: const Color(0xFFE0E8ED)),
                      ),
                      child: Text(
                        message.text,
                        style: TextStyle(
                          color: message.isUser ? Colors.white : navy,
                          height: 1.5,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (isSending)
              const Padding(
                padding: EdgeInsets.fromLTRB(18, 0, 18, 8),
                child: Row(
                  children: [
                    SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: teal,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Assistant is replying...',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE0E8ED)),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Ask a question...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 50,
                    width: 50,
                    child: FilledButton(
                      onPressed: isSending ? null : sendMessage,
                      style: FilledButton.styleFrom(
                        backgroundColor: teal,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(Icons.send_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DOCTOR FINDER
// Opens Google Maps externally; does not independently verify
// healthcare listings or retrieve their contact details.
// ============================================================

class DoctorFinderScreen extends StatefulWidget {
  const DoctorFinderScreen({super.key});

  @override
  State<DoctorFinderScreen> createState() => _DoctorFinderScreenState();
}

class _DoctorFinderScreenState extends State<DoctorFinderScreen> {
  final TextEditingController locationController = TextEditingController();

  String selectedCategory = 'Doctors';
  bool isOpeningMaps = false;

  Future<void> searchOnMaps(String category) async {
    final location = locationController.text.trim();

    if (location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a city or area first.'),
        ),
      );
      return;
    }

    setState(() => isOpeningMaps = true);

    final query = '$category near $location';

    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': query,
      },
    );

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!mounted) return;

      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open Maps. Please try again.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to open Maps. Check your internet connection.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isOpeningMaps = false);
      }
    }
  }

  @override
  void dispose() {
    locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.local_hospital_outlined, color: teal),
            SizedBox(width: 10),
            Text(
              'Doctor Finder',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    color: Colors.white,
                    size: 34,
                  ),
                  SizedBox(height: 18),
                  Text(
                    'Find healthcare near you.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Search for doctors, clinics and hospitals '
                    'in a location you choose.',
                    style: TextStyle(
                      color: Color(0xFFD9E6EF),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            const Text(
              'Search location',
              style: TextStyle(
                color: navy,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter a city, neighbourhood or PIN code.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: locationController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'City or area',
                hintText: 'e.g. Indiranagar, Bengaluru',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              onSubmitted: (_) => searchOnMaps(selectedCategory),
            ),
            const SizedBox(height: 24),
            const Text(
              'What are you looking for?',
              style: TextStyle(
                color: navy,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _categoryChip(
                  label: 'Doctors',
                  icon: Icons.person_search_outlined,
                ),
                _categoryChip(
                  label: 'Clinics',
                  icon: Icons.medical_services_outlined,
                ),
                _categoryChip(
                  label: 'Hospitals',
                  icon: Icons.local_hospital_outlined,
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: isOpeningMaps
                    ? null
                    : () => searchOnMaps(selectedCategory),
                style: FilledButton.styleFrom(
                  backgroundColor: teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: isOpeningMaps
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.map_outlined),
                label: Text(
                  isOpeningMaps
                      ? 'Opening Maps...'
                      : 'Search on Google Maps',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: navy),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Google Maps may show addresses, contact numbers, '
                      'opening hours and directions when available. '
                      'Verify the listing and contact details before '
                      'relying on them. This app does not independently '
                      'verify healthcare providers.',
                      style: TextStyle(
                        color: navy,
                        height: 1.5,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryChip({
    required String label,
    required IconData icon,
  }) {
    final isSelected = selectedCategory == label;

    return ChoiceChip(
      selected: isSelected,
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 18,
        color: isSelected ? Colors.white : navy,
      ),
      label: Text(label),
      selectedColor: navy,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : navy,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: isSelected ? navy : const Color(0xFFDCE5EB),
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() => selectedCategory = label);
        }
      },
    );
  }
}
