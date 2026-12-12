import 'package:flutter/material.dart';
import '../../data/models.dart';

/// Handed to every studio tab so they can edit the same Project and persist it.
class StudioCtl {
  StudioCtl({
    required this.p,
    required this.changed,
    required this.refresh,
    required this.goTab,
    required this.pickDate,
  });
  final Project p;
  final void Function({bool notifs}) changed; // debounced autosave
  final VoidCallback refresh; // rebuild header + tabs
  final void Function(int) goTab;
  final Future<void> Function() pickDate;
}
