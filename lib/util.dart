import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class C {
  static const peacock = Color(0xFF005F73);
  static const green = Color(0xFF006A4E);
  static const red = Color(0xFFD32F2F);
  static const amber = Color(0xFFB45309);
  static const text = Color(0xFF111827);
  static const slate = Color(0xFF4B5563);
  static const border = Color(0xFFE5E7EB);
  static const canvas = Color(0xFFF4F7F6);
}

const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const cats = ['Study', 'Bills', 'Personal', 'Content', 'Errands', 'Other'];
const recurs = ['One-time', 'Daily', 'Weekly', 'Monthly'];
const noteTypes = {'taught': 'Topic Taught', 'next': 'Next Class Plan', 'exam': 'Exam Reminder'};

int _n = 0;
String uid() => '${DateTime.now().microsecondsSinceEpoch}${_n++}';
String ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
DateTime pd(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String fmt(DateTime d) => DateFormat('dd MMM yyyy').format(d);
String fmtS(String s) => fmt(pd(s));
String mkey(DateTime d) => DateFormat('yyyy-MM').format(d);
String mlabel(String k) => DateFormat('MMM yyyy').format(pd('$k-01'));
final _nf = NumberFormat.decimalPattern('en_IN')..maximumFractionDigits = 2;
String rupee(num n) => '₹${_nf.format(n)}';
String hm(DateTime d) => DateFormat('HH:mm').format(d);
String t12(String s) {
  final p = s.split(':');
  return DateFormat('h:mm a').format(DateTime(2000, 1, 1, int.parse(p[0]), int.parse(p[1])));
}

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
