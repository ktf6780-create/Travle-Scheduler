import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/trip_provider.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JapanTripMateApp());
}

class JapanTripMateApp extends StatelessWidget {
  const JapanTripMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    const indigoSeed = Color(0xFF3F51B5);

    return ChangeNotifierProvider(
      create: (_) => TripProvider()..init(),
      child: MaterialApp(
        title: 'Travle scheduler',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: indigoSeed,
            primary: const Color(0xFF3949AB),
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: const Color(0xFFF5F7FB),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF1A1D2E),
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
