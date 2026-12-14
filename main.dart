
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(RoboticArmApp());
}

const Color navy = Color(0xFF101827);
const Color panel = Color(0xFF1B293B);
const Color teal = Color(0xFF20C7B5);

// عنوان سيرفر Python على المحاكي
const String serverAddress = 'http://192.168.1.9:5000';

class Mission {
  String object;
  String mode;
  String status;
  String date;

  Mission(this.object, this.mode, this.status, this.date);
}

class RoboticArmApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Robotic Arm',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: navy,
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          brightness: Brightness.dark,
        ),
      ),
      home: MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  @override
  State<MainScreen> createState() {
    return MainScreenState();
  }
}

class MainScreenState extends State<MainScreen> {
  int currentPage = 0;

  String selectedMode = 'Laser Mode';
  String selectedObject = 'Bottle';

  TextEditingController customController = TextEditingController();

  String missionStatus = 'No active mission';
  String currentTarget = 'None';

  // حالة الاتصال بسيرفر اللابتوب
  bool isConnected = false;
  bool isLoading = false;

  List<Mission> history = [];

  List<String> objects = [
    'Bottle',
    'Box',
    'Desk',
    'Person (detection only)',
    'Custom Object',
  ];

  void changePage(int page) {
    setState(() {
      currentPage = page;
    });
  }

  // إرسال طلب بدء المهمة إلى Python
  Future<void> startMission() async {
    String target = selectedObject;

    if (selectedObject == 'Custom Object') {
      target = customController.text.trim();

      if (target.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please enter object name')),
        );
        return;
      }
    }

    if (selectedObject == 'Person (detection only)') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Person detection only. Laser pointing is not allowed.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
      missionStatus = 'Sending request to laptop...';
      currentTarget = target;
    });

    try {
      final response = await http
          .post(
            Uri.parse('$serverAddress/start'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'object': target,
              'mode': selectedMode,
            }),
          )
          .timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          isConnected = true;
          missionStatus = data['message'] ?? 'Request received by laptop';

          history.insert(
            0,
            Mission(
              target,
              selectedMode,
              'Received by laptop',
              DateTime.now().toString(),
            ),
          );

          currentPage = 2;
        });
      } else {
        setState(() {
          isConnected = false;
          missionStatus = 'Laptop returned an error';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server error: ${response.statusCode}')),
        );
      }
    } catch (e) {
      setState(() {
        isConnected = false;
        missionStatus = 'Could not connect to laptop';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection failed. Check Python server and Wi-Fi.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // إرسال طلب الإيقاف إلى Python
  Future<void> stopMission() async {
    setState(() {
      isLoading = true;
      missionStatus = 'Sending stop request...';
    });

    try {
      final response = await http
          .post(
            Uri.parse('$serverAddress/stop'),
          )
          .timeout(Duration(seconds: 5));

      if (response.statusCode == 200) {
        setState(() {
          missionStatus = 'Stop request received by laptop';

          if (history.isNotEmpty) {
            history[0].status = 'Stop request sent';
          }
        });
      } else {
        setState(() {
          missionStatus = 'Laptop returned an error';
        });
      }
    } catch (e) {
      setState(() {
        missionStatus = 'Could not send stop request';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: currentPage == 0
            ? homePage()
            : currentPage == 1
                ? newMissionPage()
                : currentPage == 2
                    ? monitorPage()
                    : historyPage(),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentPage,
        backgroundColor: panel,
        selectedItemColor: teal,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: changePage,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle),
            label: 'Mission',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'Monitor',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
        ],
      ),
    );
  }

  // HOME PAGE
  Widget homePage() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 20),
          Text(
            'ROBOTIC ARM',
            style: TextStyle(
              color: teal,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Dashboard',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 25),
          Card(
            color: panel,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Laptop Server',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 15),
                  Text(
                    isConnected ? 'Connected' : 'Not Connected',
                    style: TextStyle(color: teal),
                  ),
                  SizedBox(height: 8),
                  Text('Connection to Python server on laptop.'),
                ],
              ),
            ),
          ),
          SizedBox(height: 20),
          Text(
            'System Overview',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          Card(
            color: panel,
            child: ListTile(
              title: Text('Total Missions'),
              trailing: Text(
                '${history.length}',
                style: TextStyle(
                  color: teal,
                  fontSize: 20,
                ),
              ),
            ),
          ),
          Card(
            color: panel,
            child: ListTile(
              title: Text('Laptop Connection'),
              trailing: Text(
                isConnected ? 'Online' : 'Offline',
                style: TextStyle(color: teal),
              ),
            ),
          ),
          SizedBox(height: 20),
          Text(
            'Latest Mission',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          if (history.isEmpty)
            Card(
              color: panel,
              child: ListTile(
                title: Text('No missions yet'),
              ),
            )
          else
            Card(
              color: panel,
              child: ListTile(
                title: Text(history[0].object),
                subtitle: Text(history[0].status),
              ),
            ),
          SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                changePage(1);
              },
              child: Text('Create New Mission'),
            ),
          ),
        ],
      ),
    );
  }

  // NEW MISSION PAGE
  Widget newMissionPage() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 20),
          Text(
            'New Mission',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 25),
          Text(
            'Select Mode',
            style: TextStyle(fontSize: 18),
          ),
          SizedBox(height: 10),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButton<String>(
              value: selectedMode,
              isExpanded: true,
              dropdownColor: panel,
              underline: SizedBox(),
              items: [
                DropdownMenuItem(
                  value: 'Laser Mode',
                  child: Text('Laser Mode'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedMode = value;
                  });
                }
              },
            ),
          ),
          SizedBox(height: 25),
          Text(
            'Select Target Object',
            style: TextStyle(fontSize: 18),
          ),
          SizedBox(height: 10),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButton<String>(
              value: selectedObject,
              isExpanded: true,
              dropdownColor: panel,
              underline: SizedBox(),
              items: objects.map((object) {
                return DropdownMenuItem(
                  value: object,
                  child: Text(object),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedObject = value;
                  });
                }
              },
            ),
          ),
          if (selectedObject == 'Custom Object') ...[
            SizedBox(height: 15),
            TextField(
              controller: customController,
              decoration: InputDecoration(
                hintText: 'Enter object name',
                filled: true,
                fillColor: panel,
                border: OutlineInputBorder(),
              ),
            ),
          ],
          SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : startMission,
              child: Text(
                isLoading ? 'Sending...' : 'Start Mission',
              ),
            ),
          ),
          SizedBox(height: 15),
          Text(
            'Request will be sent to the laptop using Wi-Fi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // LIVE MONITOR PAGE
  Widget monitorPage() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 20),
          Text(
            'Live Monitor',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 25),
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.videocam_off,
                  size: 50,
                  color: Colors.grey,
                ),
                SizedBox(height: 10),
                Text('Camera Preview Unavailable'),
              ],
            ),
          ),
          SizedBox(height: 25),
          Text(
            'Mission Information',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Card(
            color: panel,
            child: ListTile(
              title: Text('Target Object'),
              subtitle: Text(currentTarget),
            ),
          ),
          Card(
            color: panel,
            child: ListTile(
              title: Text('Selected Mode'),
              subtitle: Text(selectedMode),
            ),
          ),
          Card(
            color: panel,
            child: ListTile(
              title: Text('Mission Status'),
              subtitle: Text(missionStatus),
            ),
          ),
          Card(
            color: panel,
            child: ListTile(
              title: Text('Laptop Connection'),
              subtitle: Text(
                isConnected ? 'Connected' : 'Disconnected',
              ),
            ),
          ),
          SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : stopMission,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: Text('Stop Mission'),
            ),
          ),
          SizedBox(height: 10),
          Text(
            'This sends a request to the laptop. It is not a hardware emergency stop.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // HISTORY PAGE
  Widget historyPage() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 20),
          Text(
            'Mission History',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 20),
          if (history.isEmpty)
            Card(
              color: panel,
              child: ListTile(
                title: Text('No missions yet'),
              ),
            ),
          for (int i = 0; i < history.length; i++)
            Card(
              color: panel,
              margin: EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(history[i].object),
                subtitle: Text(
                  'Mode: ${history[i].mode}\n'
                  'Result: ${history[i].status}\n'
                  'Date: ${history[i].date}',
                ),
                isThreeLine: true,
              ),
            ),
        ],
      ),
    );
  }
}
