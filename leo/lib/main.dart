import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  runApp(const DetectorApp());
}

class DetectorApp extends StatelessWidget {
  const DetectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Detector de Movimiento',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF050D1E),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00D4FF),
          secondary: Color(0xFF45D6FF),
        ),
        textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
      ),
      home: const SensorPage(),
    );
  }
}

class FilteredAccelerometerData {
  final double x;
  final double y;
  final double z;

  const FilteredAccelerometerData({
    required this.x,
    required this.y,
    required this.z,
  });

  bool get isMoving => x.abs() > 0.5 || y.abs() > 0.5 || z.abs() > 0.5;
}

class LowPassFilter {
  final double alpha;
  double _last = 0;

  LowPassFilter({this.alpha = 0.1});

  double filter(double input) {
    _last += alpha * (input - _last);
    return _last;
  }
}

class SensorPage extends StatefulWidget {
  const SensorPage({super.key});

  @override
  State<SensorPage> createState() => _SensorPageState();
}

class _SensorPageState extends State<SensorPage> {
  final _filterX = LowPassFilter();
  final _filterY = LowPassFilter();
  final _filterZ = LowPassFilter();

  late final Stream<FilteredAccelerometerData> _filteredSensorStream =
      accelerometerEventStream().map((event) {
        return FilteredAccelerometerData(
          x: _filterX.filter(event.x),
          y: _filterY.filter(event.y),
          z: _filterZ.filter(event.z),
        );
      });

  Stream<CompassEvent?> get _compassStream =>
      FlutterCompass.events ?? const Stream.empty();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                const Header(),
                const SizedBox(height: 16),
                StreamBuilder<FilteredAccelerometerData>(
                  stream: _filteredSensorStream,
                  builder: (context, snapshot) {
                    final data =
                        snapshot.data ??
                        const FilteredAccelerometerData(x: 0, y: 0, z: 0);
                    return SensorCard(x: data.x, y: data.y, z: data.z);
                  },
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: Center(
                    child: StreamBuilder<CompassEvent?>(
                      stream: _compassStream,
                      builder: (context, snapshot) {
                        return CompassDial(direction: snapshot.data?.heading);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                StreamBuilder<FilteredAccelerometerData>(
                  stream: _filteredSensorStream,
                  builder: (context, snapshot) {
                    final data =
                        snapshot.data ??
                        const FilteredAccelerometerData(x: 0, y: 0, z: 0);
                    return StatusFooter(isMoving: data.isMoving);
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF040D1A), Color(0xFF08121E), Color(0xFF0A1B2D)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: child,
    );
  }
}

class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Detector de Movimiento',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Monitorea acelerómetro y brújula en tiempo real.',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class SensorCard extends StatelessWidget {
  final double x;
  final double y;
  final double z;

  const SensorCard({
    required this.x,
    required this.y,
    required this.z,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            SensorValue(label: 'X', value: x),
            SensorValue(label: 'Y', value: y),
            SensorValue(label: 'Z', value: z),
          ],
        ),
      ),
    );
  }
}

class SensorValue extends StatelessWidget {
  final String label;
  final double value;

  const SensorValue({required this.label, required this.value, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54)),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 300),
          builder: (context, val, child) {
            return Text(
              val.toStringAsFixed(2),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            );
          },
        ),
      ],
    );
  }
}

class CompassDial extends StatelessWidget {
  final double? direction;

  const CompassDial({required this.direction, super.key});

  @override
  Widget build(BuildContext context) {
    final angle = ((direction ?? 0) * pi / 180) * -1;

    return GlassCard(
      child: SizedBox(
        width: 320,
        height: 320,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const CircleAvatar(radius: 140, backgroundColor: Colors.black12),
            AnimatedRotation(
              turns: angle / (2 * pi),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              child: const Icon(
                Icons.navigation,
                size: 90,
                color: Colors.cyanAccent,
              ),
            ),
            Positioned(
              bottom: 24,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  direction == null ? '---' : '${direction!.toStringAsFixed(0)}°',
                  key: ValueKey(direction?.toStringAsFixed(0)),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusFooter extends StatelessWidget {
  final bool isMoving;

  const StatusFooter({required this.isMoving, super.key});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: isMoving ? 1.15 : 1.0,
              duration: const Duration(milliseconds: 300),
              child: Icon(
                Icons.radar,
                color: isMoving ? Colors.cyanAccent : Colors.white70,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              isMoving ? 'Movimiento detectado' : 'Sin movimiento',
              style: TextStyle(
                fontSize: 16,
                color: isMoving ? Colors.cyanAccent : Colors.white70,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;

  const GlassCard({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }
}
