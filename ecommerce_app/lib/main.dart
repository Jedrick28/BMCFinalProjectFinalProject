// Part 1: Imports
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart'; // 1. ADD THIS IMPORT
// 1. Import AuthWrapper
import 'package:ecommerce_app/screens/auth_wrapper.dart';

const Color kRichBlack = Color(0xFF1A1A1A); // Deep black for text
const Color kPrimaryBlue = Color(0xFF2563EB); // Professional blue (Amazon/Shopify style)
const Color kSecondaryBlue = Color(0xFF3B82F6); // Lighter blue for accents
const Color kBackgroundWhite = Color(0xFFFAFAFA); // Clean white background
const Color kCardWhite = Color(0xFFFFFFFF); // Pure white for cards
const Color kBorderGray = Color(0xFFE5E7EB); // Subtle border gray

// Part 2: The main() function
void main() async {
  // 1. Preserve the splash screen
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // 2. Initialize Firebase (from Module 1)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 3. Set web persistence (for web platform) - Run in parallel
  FirebaseAuth.instance.setPersistence(Persistence.LOCAL);

  // 4. FIX: Create CartProvider instance before runApp
  final cartProvider = CartProvider();

  // 5. FIX: Initialize auth listener before runApp
  cartProvider.initializeAuthListener();

  // 6. FIX: Use ChangeNotifierProvider.value instead of create
  runApp(
    ChangeNotifierProvider.value(
      value: cartProvider, // Use the instance we already created
      child: const MyApp(),
    ),
  );

  FlutterNativeSplash.remove();
}

// Part 3: The MyApp Widget
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'eCommerce App',
      
      // 1. --- THIS IS THE NEW, COMPLETE THEME ---
      theme: ThemeData(
        // 2. Set the main color scheme (Professional E-Commerce)
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimaryBlue, // Professional blue
          brightness: Brightness.light,
          primary: kPrimaryBlue,
          onPrimary: Colors.white,
          secondary: kSecondaryBlue,
          background: kBackgroundWhite, // Clean white background
          surface: kCardWhite, // White surface for cards
        ),
        useMaterial3: true,
        
        // 3. Set the background color for all screens (Professional E-Commerce)
        scaffoldBackgroundColor: kBackgroundWhite,
        
        // 4. --- (FIX) APPLY THE GOOGLE FONT ---
        // This applies "Lato" to all text in the app
        textTheme: GoogleFonts.latoTextTheme(),
        
        // 5. --- (FIX) GLOBAL BUTTON STYLE ---
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimaryBlue, // Professional blue
            foregroundColor: Colors.white, // Text color
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8), // Slightly less rounded for professional look
            ),
            elevation: 2, // Subtle shadow
          ),
        ),
        
        // 6. --- (FIX) GLOBAL TEXT FIELD STYLE ---
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: kBorderGray, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: kBorderGray, width: 1),
          ),
          labelStyle: TextStyle(color: kRichBlack.withOpacity(0.7)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: kPrimaryBlue, width: 2.0),
          ),
        ),
        
        // 7. --- (FIX) GLOBAL CARD STYLE ---
        cardTheme: CardThemeData(
          elevation: 2, // Professional shadow
          color: kCardWhite, // Pure white cards
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8), // Professional rounded corners
            side: const BorderSide(color: kBorderGray, width: 0.5), // Subtle border
          ),
          // 8. This ensures the images inside the card are rounded
          clipBehavior: Clip.antiAlias,
        ),
        
        // 9. --- (NEW) GLOBAL APPBAR STYLE ---
        appBarTheme: const AppBarTheme(
          backgroundColor: kCardWhite, // Clean white AppBar
          foregroundColor: kRichBlack, // Black icons and text
          elevation: 1, // Subtle shadow for depth
          centerTitle: true,
          surfaceTintColor: Colors.transparent, // Material 3 compatibility
        ),
      ),
      // --- END OF NEW THEME ---
      
      // 2. Change the home to AuthWrapper
      home: const AuthWrapper(),
    );
  }
}
