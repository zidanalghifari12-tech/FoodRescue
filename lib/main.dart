import 'package:flutter/material.dart';
import 'package:foodrescue/app.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  RepositoryRegistry.instance.configureCleanAppRuntime();
  CartManager().configureEmptyRuntime();
  runApp(const FoodRescueApp());
}
