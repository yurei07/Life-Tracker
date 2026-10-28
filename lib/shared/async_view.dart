import 'package:flutter/material.dart';

Widget loadingOrError(Object? error) {
  if (error != null) {
    return Center(child: Text('$error'));
  }
  return const Center(child: CircularProgressIndicator());
}
