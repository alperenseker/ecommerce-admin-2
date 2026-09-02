import 'package:flutter/material.dart';

import 'package:iconsax/iconsax.dart'; // <------------ import iconsax

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Example Iconsax',
      home: Scaffold(
        body: Center(
          child: Container(
            child: Icon(Iconsax.volume_slash), // <---- Use
          ),
        ),
      ),
    );
  }
}
