import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/basket_provider.dart';
import 'providers/session_provider.dart';
import 'screens/home_screen.dart';
import 'services/garmin_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final garmin = GarminService();
  await garmin.initialize();
  runApp(PuttTrackerApp(garminService: garmin));
}

class PuttTrackerApp extends StatelessWidget {
  final GarminService garminService;
  const PuttTrackerApp({super.key, required this.garminService});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BasketProvider()..load()),
        ChangeNotifierProvider(
          create: (_) => SessionProvider(garminService: garminService)..load(),
        ),
      ],
      child: MaterialApp(
        title: 'Putt Tracker',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2E7D32),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
