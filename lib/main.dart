import 'package:flutter/material.dart';
import 'home.dart';

void main() => runApp(MaterialApp(
      title: 'NuxzzDev Editor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF0A84FF), brightness: Brightness.dark),
      home: const Home(),
    ));
