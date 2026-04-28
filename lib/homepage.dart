import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firestore.dart';
import 'database_helper.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final titleController = TextEditingController();
  final contentController = TextEditingController();
  final labelController = TextEditingController();
  final priceController = TextEditingController();
  final contactController = TextEditingController();
  final searchController = TextEditingController();
  final searchFocusNode = FocusNode();

  final FirestoreService firestoreService = FirestoreService();
  final DatabaseHelper dbHelper = DatabaseHelper();

  File? _pickedImage;
  final ImagePicker _picker = ImagePicker();
  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    _initNotifications();
  }

  void _initNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
    await _notificationsPlugin.initialize(initializationSettings);
    await _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }

  Future<void> _showNotification(String title) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails('swap_channel', 'Study-Swap Alerts', importance: Importance.max, priority: Priority.high);
    await _notificationsPlugin.show(0, 'Success!', 'Item "$title" is live.', const NotificationDetails(android: androidDetails));
  }

  // Consistent Contact Popup for Main Page
  void _showContactPopup(String contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Seller Contact"),
        content: SelectableText(contact.isNotEmpty ? contact : "No contact info provided."),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close"))],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image != null) setState(() => _pickedImage = File(image.path));
  }

  void logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, 'login');
  }

  void openItemBox({String? docId, String? title, String? content, String? label, String? imagePath, String? price, String? contact}) {
    titleController.text = title ?? '';
    contentController.text = content ?? '';
    labelController.text = label ?? '';
    priceController.text = price ?? '';
    contactController.text = contact ?? '';
    _pickedImage = (imagePath != null && imagePath.isNotEmpty && File(imagePath).existsSync()) ? File(imagePath) : null;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(docId == null ? "List New Item" : "Edit Item"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleController, decoration: const InputDecoration(hintText: "Item Name")),
                TextField(controller: priceController, decoration: const InputDecoration(hintText: "Price", prefixText: "IDR ")),
                TextField(controller: contactController, decoration: const InputDecoration(hintText: "WhatsApp/Email")),
                TextField(controller: labelController, decoration: const InputDecoration(hintText: "Category")),
                TextField(controller: contentController, decoration: const InputDecoration(hintText: "Description"), maxLines: 3),
                const SizedBox(height: 10),
                _pickedImage != null ? Image.file(_pickedImage!, height: 100) : const Icon(Icons.image, size: 50),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(icon: const Icon(Icons.camera_alt), onPressed: () async { await _pickImage(ImageSource.camera); setDialogState(() {}); }),
                    IconButton(icon: const Icon(Icons.photo_library), onPressed: () async { await _pickImage(ImageSource.gallery); setDialogState(() {}); }),
                  ],
                )
              ],
            ),
          ),
          actions: [
            MaterialButton(
              onPressed: () async {
                String path = _pickedImage?.path ?? imagePath ?? "";
                if (docId == null) {
                  await firestoreService.addItem(titleController.text, contentController.text, labelController.text, path, priceController.text, contactController.text);
                  _showNotification(titleController.text);
                } else {
                  await firestoreService.updateItem(docId, titleController.text, contentController.text, labelController.text, path, priceController.text, contactController.text);
                }
                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: Text(docId == null ? "Post" : "Update"),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String currentUserEmail = FirebaseAuth.instance.currentUser?.email ?? "";

    return Scaffold(
      appBar: AppBar(
        title: TextField(controller: searchController, focusNode: searchFocusNode, decoration: const InputDecoration(hintText: "Search items...", border: InputBorder.none), onChanged: (val) => setState(() => searchQuery = val.toLowerCase())),
        actions: [
          if (searchQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                searchController.clear();
                setState(() => searchQuery = "");
                searchFocusNode.unfocus();
              },
            ),
          IconButton(icon: const Icon(Icons.bookmarks), onPressed: () => Navigator.pushNamed(context, 'watchlist')),
          IconButton(onPressed: logout, icon: const Icon(Icons.logout))
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => openItemBox(), child: const Icon(Icons.add)),

      body: GestureDetector(
        behavior: HitTestBehavior.opaque, // detects taps on empty spaces
        onTap: () {
          // Hide the keyboard
          searchFocusNode.unfocus();
        },

        child: StreamBuilder<QuerySnapshot>(
        stream: firestoreService.getItems(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var filteredDocs = snapshot.data!.docs.where((doc) {
            var data = doc.data() as Map<String, dynamic>;
            return (data['title'] ?? "").toString().toLowerCase().contains(searchQuery) || (data['label'] ?? "").toString().toLowerCase().contains(searchQuery);
          }).toList();

          return GridView.builder(
            itemCount: filteredDocs.length,
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.52),
            itemBuilder: (context, index) {
              var doc = filteredDocs[index];
              var data = doc.data() as Map<String, dynamic>;
              String path = data['imagePath'] ?? "";
              String title = data['title'] ?? "";
              String content = data['content'] ?? "";
              String label = data['label'] ?? "";
              String price = data['price'] ?? "0";
              String contact = data['contactInfo'] ?? "";
              String owner = data['userId'] ?? "";

              return Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () { if (path.isNotEmpty) showDialog(context: context, builder: (_) => Dialog(child: Image.file(File(path)))); },
                      child: (path.isNotEmpty && File(path).existsSync())
                          ? Image.file(File(path), height: 100, width: double.infinity, fit: BoxFit.cover)
                          : Container(height: 100, width: double.infinity, color: Colors.grey[200], child: const Icon(Icons.image)),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(label, style: const TextStyle(color: Colors.blue, fontSize: 11)),
                            const SizedBox(height: 4),
                            Text("IDR $price", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 4),
                            Flexible(child: Text(content, style: const TextStyle(fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                    ),
                    if (owner != currentUserEmail)
                      Center(child: TextButton(onPressed: () => _showContactPopup(contact), child: const Text("Contact Seller", style: TextStyle(fontSize: 12)))),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(icon: const Icon(Icons.bookmark_add, size: 20, color: Colors.green), onPressed: () async {
                          // PASSING ALL FIELDS TO SQLITE
                          await dbHelper.addToWatchlist({'id': doc.id, 'title': title, 'content': content, 'label': label, 'price': price, 'contactInfo': contact, 'imagePath': path, 'userId': currentUserEmail});
                                                    // Trigger a specific notification for the watchlist
                          await _notificationsPlugin.show(
                            1,
                            'Bookmarked!',
                            '$title has been saved to your local watchlist.',
                            const NotificationDetails(
                              android: AndroidNotificationDetails('swap_channel', 'Study-Swap Alerts'),
                            ),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to Watchlist')));
                        }),
                        if (owner == currentUserEmail) ...[
                          IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () => openItemBox(docId: doc.id, title: title, content: content, label: label, imagePath: path, price: price, contact: contact)),
                          IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.red), onPressed: () => firestoreService.deleteItem(doc.id)),
                        ]
                      ],
                    )
                  ],
                ),
              );
            },
          );
        },
        ),
      ),
    );
  }
}