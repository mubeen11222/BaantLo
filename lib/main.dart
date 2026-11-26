import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BaantLo',
      home: Scaffold(
        appBar: AppBar(
          title: const Text('BaantLo',
            style:TextStyle(
              color:Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            )
          
          ),
          centerTitle: true,
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          elevation: 4,
          actions: [ 
            Icon(Icons.search),
            Icon(Icons.notifications),
          ],
        ),
        body: const Center(
          child: Text(
            'Welcome to BaantLo!',
              style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              
            ),
          ),
        ),
        backgroundColor:Color.fromARGB(0, 239, 225, 183)
      ),
    );
  }
}
