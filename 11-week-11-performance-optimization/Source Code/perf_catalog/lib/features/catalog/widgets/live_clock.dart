import 'dart:async';

import 'package:flutter/material.dart';

/// Jam berjalan yang terisolasi: hanya widget ini yang rebuild tiap detik,
/// dan timer di-cancel di dispose() agar tidak bocor.
class LiveClock extends StatefulWidget {
  const LiveClock({super.key});

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String two(int v) => v.toString().padLeft(2, '0');
    return Text('${two(_now.hour)}:${two(_now.minute)}:${two(_now.second)}');
  }
}
