import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// One CollegeModel of the CollegeModels collection (`${env}_CollegeModels/{id}`):
///   name (string), code (string, e.g. "RGI"), city (string), active (bool)
class CollegeModel extends Equatable {
  const CollegeModel({
    required this.id,
    required this.name,
    this.code = '',
    this.city = '',
    this.active = true,
  });

  final String id;
  final String name;

  /// Short code. Classes with `CollegeModel: "RGI"` are for the CollegeModel whose code is RGI.
  final String code;
  final String city;
  final bool active;

  static String _s(Object? v) => (v ?? '').toString().trim();

  factory CollegeModel.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return CollegeModel(
      id: doc.id,
      name: _s(d['name']),
      code: _s(d['code']),
      city: _s(d['city']),
      // missing field = active
      active: d['active'] != false,
    );
  }

  /// "Chennai · RGI" under the CollegeModel name in the list.
  String get subtitle => [city, code].where((e) => e.isNotEmpty).join(' · ');

  @override
  List<Object?> get props => [id, name, code, city, active];
}
