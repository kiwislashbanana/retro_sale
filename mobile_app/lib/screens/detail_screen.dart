import 'package:flutter/material.dart';
import '../models/item.dart';

class DetailScreen extends StatelessWidget {
  final Item item;

  DetailScreen({required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: Column(
        children: [
          Image.network(item.image),
          Text(item.title, style: TextStyle(fontSize: 20)),
          Text("\$${item.price}"),
          Text("Store: ${item.store}"),
          ElevatedButton(onPressed: () {}, child: Text("Add to Cart")),
        ],
      ),
    );
  }
}
