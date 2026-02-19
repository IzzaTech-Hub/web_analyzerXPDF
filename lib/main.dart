import 'dart:io';
import 'package:flutter/material.dart';
import 'package:compdfkit_flutter/compdfkit.dart';
import 'package:compdfkit_flutter/configuration/cpdf_configuration.dart';
import 'package:compdfkit_flutter/configuration/cpdf_options.dart';
import 'package:compdfkit_flutter/util/cpdf_file_util.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/ai_chat_screen.dart';
import 'screens/splash_screen.dart';
import 'services/pdf_text_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI PDF Editor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: const Color(0xFFC61B1B),
          primary: const Color(0xFFC61B1B),
          surface: const Color(0xFF0F0F0F), // Deep Dark Background
          secondary: const Color(0xFF6CF06E),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0F0F0F),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFD32F2F),
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFC61B1B),
            foregroundColor: Colors.white,
            elevation: 8,
            shadowColor: const Color(0xFFC61B1B).withOpacity(0.5),
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initSDK();
  }

  Future<void> _initSDK() async {
    try {
      // Extract the license asset to device storage
      File licenseFile = await CPDFFileUtil.extractAsset(
        'assets/pdfs/licenseD5100535-6383-7355-B575-27FF0DFDFA97.xml',
      );

      // Initialize ComPDFKit with the extracted path
      ComPDFKit.initWithPath(licenseFile.path);

      setState(() {
        _isInitialized = true;
      });
      print("ComPDFKit initialized successfully with license file.");
    } catch (e) {
      print("Failed to initialize ComPDFKit: $e");
    }
  }

  void _pickAndOpenPDF() async {
    if (!_isInitialized) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("SDK not initialized yet.")));
      return;
    }

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.single.path != null) {
        String filePath = result.files.single.path!;

        // Open the document using ComPDFKit
        ComPDFKit.openDocument(
          filePath,
          password: '',
          configuration: CPDFConfiguration(
            toolbarConfig: CPDFToolbarConfig(
              toolbarRightItems: [
                CPDFToolbarAction.thumbnail,
                CPDFToolbarAction.search,
                CPDFToolbarAction.menu,
              ],
              availableMenus: [
                CPDFToolbarAction.viewSettings,
                CPDFToolbarAction.documentEditor,
                CPDFToolbarAction.flattened,
                CPDFToolbarAction.save,
                CPDFToolbarAction.share,
              ],
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error picking file: $e")));
    }
  }

  void _pickAndChatWithAI() async {
    if (!_isInitialized) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("SDK not initialized yet.")));
      return;
    }

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.single.path != null) {
        String filePath = result.files.single.path!;
        String fileName = result.files.single.name;

        // Show loading dialog
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Color(0xFF6CF06E)),
                    SizedBox(height: 20),
                    Text("Extracting text for AI..."),
                  ],
                ),
              ),
            ),
          ),
        );

        // Extract text
        String text = await PdfTextService.extractAllText(filePath);

        // Hide loading dialog
        if (!mounted) return;
        Navigator.pop(context);

        if (text.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Could not extract text from this PDF."),
            ),
          );
          return;
        }

        // Navigate to Chat Screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                AiChatScreen(pdfText: text, fileName: fileName),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Ensure loading is closed
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("AI PDF Editor")),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(25),
                  child: Image.asset(
                    'assets/images/ico.png',
                    height: 100,
                    width: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.picture_as_pdf,
                        size: 80,
                        color: Color(0xFFC61B1B),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 50),
                ElevatedButton.icon(
                  onPressed: _pickAndOpenPDF,
                  icon: const Icon(Icons.file_open),
                  label: const Text("Open PDF"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 20,
                    ),
                    backgroundColor: const Color(0xFFD32F2F),
                    foregroundColor: Colors.white,
                    elevation: 10,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _pickAndChatWithAI,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text("AI Assistant"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 50,
                      vertical: 20,
                    ),
                    backgroundColor: const Color(0xFF2A2A2A), // Dark Gray
                    foregroundColor: const Color(0xFF6CF06E), // Neon Green
                    elevation: 10,
                    side: const BorderSide(color: Color(0xFF6CF06E), width: 1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
