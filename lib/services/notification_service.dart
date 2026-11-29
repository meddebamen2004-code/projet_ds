import 'package:flutter/material.dart';

/// Notifications affichées DANS l'application (petit message en bas de l'écran).
/// Plus tard, on pourra la remplacer par flutter_local_notifications pour
/// envoyer de vraies notifications même quand l'application est fermée.
class NotificationService {
  static void show(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}