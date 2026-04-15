import 'package:flutter/material.dart';

void main() {
  runApp(const SmartHydrationApp());
}

class SmartHydrationApp extends StatelessWidget {
  const SmartHydrationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Hydration',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xffEEF7FF),
        fontFamily: 'Arial',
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

class _HomePageState extends State<HomePage> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [

            /// TOP WEBSITE SELLING BAR
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xff87CEFA),
                    Color(0xff5DBBFF),
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    "Official Store",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "www.smartbracelet.com",
                    style: TextStyle(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [

                    /// HEADER
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.blue,
                              width: 2,
                            ),
                            color: Colors.white,
                          ),
                          child: const Icon(
                            Icons.water_drop,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            "Smart Bracelet",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(Icons.notifications_none,
                            color: Colors.blue),
                      ],
                    ),

                    const SizedBox(height: 20),

                    /// MAIN CARD
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(28),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xff87CEFA),
                            Color(0xff4DA6FF),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 15,
                            offset: Offset(0, 8),
                          )
                        ],
                      ),
                      child: Column(
                        children: [

                          const Text(
                            "Hydration Performance",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 10),

                          const Text(
                            "87%",
                            style: TextStyle(
                              fontSize: 42,
                              color: Colors.white,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 6),

                          const Text(
                            "Excellent Hydration Status",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                          ),

                          const SizedBox(height: 18),

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment
                                    .spaceAround,
                            children: const [
                              InfoItem(
                                icon:
                                    Icons.bluetooth,
                                title:
                                    "Bluetooth",
                                value: "ON",
                              ),
                              InfoItem(
                                icon: Icons
                                    .battery_full,
                                title: "Battery",
                                value: "82%",
                              ),
                              InfoItem(
                                icon: Icons
                                    .thermostat,
                                title:
                                    "Temperature",
                                value:
                                    "36.7°C",
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          /// START BUTTON
                          SizedBox(
                            width: double.infinity,
                            child:
                                ElevatedButton(
                              style:
                                  ElevatedButton
                                      .styleFrom(
                                backgroundColor:
                                    Colors
                                        .white,
                                foregroundColor:
                                    Colors
                                        .blue,
                                padding:
                                    const EdgeInsets
                                        .symmetric(
                                  vertical:
                                      14,
                                ),
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(
                                          18),
                                ),
                              ),
                              onPressed:
                                  () {},
                              child:
                                  const Text(
                                "Start Analysis",
                                style:
                                    TextStyle(
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    Expanded(
                      child: GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 1,
                        children: const [
                          FeatureCard(
                            icon: Icons
                                .local_drink,
                            title:
                                "Water Intake",
                            subtitle:
                                "2.4L Today",
                          ),
                          FeatureCard(
                            icon: Icons
                                .directions_run,
                            title:
                                "Physical Activity",
                            subtitle:
                                "Moderate",
                          ),
                          FeatureCard(
                            icon:
                                Icons.auto_graph,
                            title:
                                "Analytics",
                            subtitle:
                                "Weekly Report",
                          ),
                          FeatureCard(
                            icon: Icons
                                .smart_toy,
                            title:
                                "AI Assistant",
                            subtitle:
                                "Smart Advice",
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar:
          BottomNavigationBar(
        currentIndex: currentIndex,
        selectedItemColor:
            Colors.blue,
        unselectedItemColor:
            Colors.grey,
        onTap: (v) {
          setState(() {
            currentIndex = v;
          });
        },
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: "Home"),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: "Stats"),
          BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: "Profile"),
          BottomNavigationBarItem(
              icon:
                  Icon(Icons.settings),
              label: "Settings"),
        ],
      ),
    );
  }
}

class InfoItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const InfoItem({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon,
            color: Colors.white),
        const SizedBox(height: 5),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
                24),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, 5),
          )
        ],
      ),
      child: Column(
        mainAxisAlignment:
            MainAxisAlignment
                .center,
        children: [
          Icon(icon,
              size: 36,
              color: Colors.blue),
          const SizedBox(
              height: 10),
          Text(
            title,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              fontWeight:
                  FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(
              height: 6),
          Text(
            subtitle,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              color:
                  Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}