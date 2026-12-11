import 'dart:convert';
import 'dart:io';

/// Reads a saved TheMealDB response from test/fixtures.
Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
        as Map<String, dynamic>;
