import 'package:flutter/material.dart';

class Reminder {
  final int? id;
  final String title;
  final String description;
  final DateTime dateTime;
  final String category;
  final int color;
  final bool isActive;

  Reminder({
    this.id,
    required this.title,
    required this.description,
    required this.dateTime,
    required this.category,
    required this.color,
    this.isActive = true,
  });

  // Converter para Map (para SQLite)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dateTime': dateTime.toIso8601String(),
      'category': category,
      'color': color,
      'isActive': isActive ? 1 : 0,
    };
  }

  // Criar do Map
  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as int?,
      title: map['title'] as String,
      description: map['description'] as String,
      dateTime: DateTime.parse(map['dateTime'] as String),
      category: map['category'] as String,
      color: map['color'] as int,
      isActive: map['isActive'] == 1,
    );
  }

  // Copiar com modificações
  Reminder copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? dateTime,
    String? category,
    int? color,
    bool? isActive,
  }) {
    return Reminder(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      category: category ?? this.category,
      color: color ?? this.color,
      isActive: isActive ?? this.isActive,
    );
  }

  // Obter cor como Color
  Color getColor() {
    return Color(color);
  }
}