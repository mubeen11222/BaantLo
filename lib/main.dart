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
          title: const Text(
            'BaantLo',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          centerTitle: true,
          backgroundColor: const Color.fromARGB(255, 6, 62, 34),
          foregroundColor: const Color.fromARGB(255, 250, 200, 118),
          elevation: 4,
          actions: [Icon(Icons.search), Icon(Icons.notifications)],
        ),
        body: Center(
          child: ListView(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(15, 15, 15, 2),
                child: Center(
                  child: Text(
                    "Welcome to BaantLo!",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: const Color.fromARGB(221, 7, 154, 56),
                    ),
                  ),
                ),
              ),
              Center(
                child: Text(
                  "Jo Paas hai Wo BaantLo",
                  style: TextStyle(
                    color: const Color.fromARGB(255, 59, 62, 65),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Card(
                child: ListTile(
                  leading: Image.asset(
                     "assets/headphones.jpg",
                  ),
                  title: Text(
                    "Headphones",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(221, 7, 154, 56),
                    ),
                  ),
                  subtitle: Text(
                    "Speakers so loud that your neighbours will cry at night.",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: Color.fromARGB(221, 71, 75, 72),
                    ),
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  leading: Image.asset(
                     "assets/dig.jpg",
                  ),
                  title: Text(
                    "Speakers",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(221, 7, 154, 56),
                    ),
                  ),
                  subtitle: Text(
                    "Speakers so loud that your neighbours will cry at night.",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: Color.fromARGB(221, 71, 75, 72),
                    ),
                  ),
                ),
              ),
                            Card(
                child: ListTile(
                  leading: Image.asset(
                     "assets/drill.jpeg",
                  ),
                  title: Text(
                    "Drilling Machine",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(221, 7, 154, 56),
                    ),
                  ),
                  subtitle: Text(
                    "commercial drilling machine.",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: Color.fromARGB(221, 71, 75, 72),
                    ),
                  ),
                ),
              ),
                            Card(
                child: ListTile(
                  leading: Image.asset(
                     "assets/ladder.jpeg",
                  ),
                  title: Text(
                    "12ft Ladder",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(221, 7, 154, 56),
                    ),
                  ),
                  subtitle: Text(
                    "Ladder for Rent , for home use only.",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: Color.fromARGB(221, 71, 75, 72),
                    ),
                  ),
                ),
              ),
                            Card(
                child: ListTile(
                  leading: Image.asset(
                     "assets/citycar.jpeg",
                  ),
                  title: Text(
                    "Honda City For Rent",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(221, 7, 154, 56),
                    ),
                  ),
                  subtitle: Text(
                    "2020 Model Honda City in good condition available for rent per day.",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: Color.fromARGB(221, 71, 75, 72),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        backgroundColor: Color.fromARGB(255, 255, 246, 218),
      ),
    );
  }
}
