import 'dart:async';
import 'dart:ui';
// ignore: unused_import
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyDqFkxkwoo_ZmCaMdyKWeMDSpKeeAW_-hw",
      appId: "1:306682932604:web:470e3fd272ffa3920208f9",
      messagingSenderId: "306682932604",
      projectId: "driver-safety-app-8e2d4",
      databaseURL: "https://driver-safety-app-8e2d4-default-rtdb.asia-southeast1.firebasedatabase.app",
      storageBucket: "driver-safety-app-8e2d4.appspot.com",
    ),
  );
  runApp(const DriverSafetyApp());
}

class DriverSafetyApp extends StatelessWidget {
  const DriverSafetyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Driver Safety System',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F2027),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  // Movement & State
  double roadOffset = 0;
  bool driverActive = true;
  double speed = 60;
  double carLateralOffset = 0; 

  Timer? animationTimer;
  Timer? decelerationTimer;
  late AnimationController flashController;

  // Traffic Positions
  double trafficLeftOffset = -300;
  double trafficRightOffset = -700;

  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("driver");

  @override
  void initState() {
    super.initState();
    flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    startAnimation(); 
    listenToFirebase(); 
  }

  void listenToFirebase() {
    _dbRef.child("active").onValue.listen((event) {
      if (event.snapshot.value != null) {
        bool isActive = event.snapshot.value as bool;
        if (isActive && !driverActive) {
          driverActiveAgain();
        } else if (!isActive && driverActive) {
          driverInactive();
        }
      }
    });
  }

  void startAnimation() {
    animationTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      setState(() {
        if (speed > 0) {
          roadOffset += speed * 0.2;
          if (roadOffset > 160) roadOffset = 0;
        }

        double trafficVelocity = speed * 0.15; 
        trafficLeftOffset += trafficVelocity; 
        trafficRightOffset += trafficVelocity * 1.1;

        if (driverActive) {
          if (trafficLeftOffset > MediaQuery.of(context).size.height + 100) trafficLeftOffset = -400; 
          if (trafficRightOffset > MediaQuery.of(context).size.height + 100) trafficRightOffset = -600;
        } else {
          if (trafficLeftOffset > 200) trafficLeftOffset = 200;
          if (trafficRightOffset > 150) trafficRightOffset = 150;
        }
      });
    });
  }

  void driverInactive() {
    setState(() { driverActive = false; });
    flashController.repeat(reverse: true);

    decelerationTimer?.cancel();
    decelerationTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      setState(() {
        if (speed > 0) {
          speed -= 2.5;
        } else {
          speed = 0;
          // Stop the wobble once speed is zero
          flashController.stop(); 
        }

        if (carLateralOffset < 160) {
          carLateralOffset += 5.0; 
        }

        if (speed == 0 && carLateralOffset >= 160) {
          timer.cancel();
          showInactiveAlert();
        }
      });
    });
  }

  void driverActiveAgain() {
    decelerationTimer?.cancel();
    flashController.stop();
    setState(() {
      driverActive = true;
      speed = 60;
      carLateralOffset = 0; 
    });
  }

  void showInactiveAlert() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.black87,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.redAccent)),
        title: const Text("⚠ EMERGENCY STOP", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
        content: const Text("Drowsiness detected. Vehicle has stopped safely."),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context), 
            child: const Text("OK", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    animationTimer?.cancel();
    decelerationTimer?.cancel();
    flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: flashController,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: driverActive
                    ? [const Color(0xFF0F2027), const Color(0xFF2C5364)]
                    : [
                        Color.lerp(Colors.black, Colors.red.shade900, flashController.value)!,
                        Colors.black,
                      ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Text("DRIVER SAFETY SYSTEM", 
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 2)),

                  _buildDashboard(),

                  Expanded(
                    child: Stack(
                      children: [
                        _buildRoadEnvironment(),

                        // Car with conditional wobble logic
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 100),
                          bottom: 70,
                          left: (MediaQuery.of(context).size.width / 2 - 50) + carLateralOffset,
                          child: Transform.rotate(
                            // UPDATED: Wobble only if active is false AND speed is still > 0
                            angle: (!driverActive && speed > 0) 
                                ? (flashController.value * 0.06) - 0.03 
                                : 0,
                            child: Opacity(
                              opacity: driverActive ? 1.0 : (0.7 + (flashController.value * 0.3)),
                              child: Image.asset('assets/car.png', width: 100),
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
        },
      ),
    );
  }

  Widget _buildDashboard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatColumn("SPEED", "${speed.toInt()}", "KM/H"),
              Container(width: 1, height: 40, color: Colors.white12),
              _buildStatColumn(
                "SYSTEM", 
                driverActive ? "READY" : "ALARM", 
                driverActive ? "ACTIVE" : "SAFELY PARKED",
                color: driverActive ? Colors.greenAccent : Colors.redAccent
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoadEnvironment() {
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(child: Image.asset('assets/road.png', fit: BoxFit.cover)),
          ...List.generate(6, (index) => buildRoadLine(roadOffset + (index * 160) - 160)),

          AnimatedPositioned(
            duration: const Duration(milliseconds: 100),
            top: trafficLeftOffset, left: 60, 
            child: Image.asset('assets/traffic1.png', width: 75)
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 100),
            top: trafficRightOffset, right: 60, 
            child: Image.asset('assets/traffic2.png', width: 75)
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, String unit, {Color color = Colors.white}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white54, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
        Text(unit, style: TextStyle(fontSize: 10, color: color.withOpacity(0.7))),
      ],
    );
  }

  Widget buildRoadLine(double topPosition) {
    return Positioned(
      top: topPosition, 
      left: MediaQuery.of(context).size.width / 2 - 4,
      child: Container(
        width: 8, height: 60, 
        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(5))
      ),
    );
  }
}