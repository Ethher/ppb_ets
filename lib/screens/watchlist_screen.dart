import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../database_helper.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});
  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  final DatabaseHelper dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _watchlist = [];

  @override
  void initState() {
    super.initState();
    _refreshWatchlist();
  }

  void _refreshWatchlist() async {
    // Filter by current user email
    String email = FirebaseAuth.instance.currentUser?.email ?? "";
    final data = await dbHelper.getWatchlist(email);
    setState(() => _watchlist = data);
  }

  void _deleteItem(String id) async {
    await dbHelper.removeFromWatchlist(id);
    _refreshWatchlist();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Local Watchlist')),
      body: _watchlist.isEmpty
          ? const Center(child: Text('No items bookmarked.'))
          : ListView.builder(
        itemCount: _watchlist.length,
        itemBuilder: (context, index) {
          final item = _watchlist[index];
          String path = item['imagePath'] ?? "";

          return ListTile(
            leading: (path.isNotEmpty && File(path).existsSync())
                ? Image.file(File(path), width: 50, height: 50, fit: BoxFit.cover)
                : const Icon(Icons.image),
            title: Text(item['title'] ?? "No Title"),
            subtitle: Text("IDR ${item['price'] ?? '0'}"),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(item['title'] ?? ""),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (path.isNotEmpty && File(path).existsSync())
                          GestureDetector(
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (_) => Dialog(child: Image.file(File(path))),
                              );
                            },
                            child: Image.file(File(path), height: 150, fit: BoxFit.contain),
                          ),
                        const SizedBox(height: 10),
                        Text("Price: IDR ${item['price'] ?? '0'}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                        Text("Category: ${item['label'] ?? ''}"),
                        const SizedBox(height: 10),
                        const Text("Details:", style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(item['content'] ?? ""),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () {
                      showDialog(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text("Seller Contact"),
                          content: SelectableText(item['contactInfo'] ?? "No contact provided"),
                          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text("OK"))],
                        ),
                      );
                    }, child: const Text("Contact Seller")),
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
                  ],
                ),
              );
            },
            trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _deleteItem(item['id'])),
          );
        },
      ),
    );
  }
}