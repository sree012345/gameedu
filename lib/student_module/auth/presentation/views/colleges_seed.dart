import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_edu/core/config/server_config.dart';

class CollegesSeed extends StatefulWidget {
  const CollegesSeed({super.key});

  static const List<Map<String, Object>> _colleges = [
    {
      'id': 'rgi',
      'name': 'RGI Institute of Technology',
      'code': 'RGI',
      'city': 'Chennai',
    },
    {
      'id': 'srm',
      'name': 'SRM University',
      'code': 'SRM',
      'city': 'Chennai',
    },
    {
      'id': 'sit',
      'name': 'Sunrise Institute of Technology',
      'code': 'SIT',
      'city': 'Bengaluru',
    },
    {
      'id': 'anna',
      'name': 'Anna University',
      'code': 'AU',
      'city': 'Chennai',
    },
    {
      'id': 'loyola',
      'name': 'Loyola College',
      'code': 'LC',
      'city': 'Chennai',
    },
    {
      'id': 'vit',
      'name': 'VIT University',
      'code': 'VIT',
      'city': 'Vellore',
    },
    {
      'id': 'others',
      'name': 'Others',
      'code': 'OTHERS',
      'city': '',
    },
  ];

  static Future<void> run() async {
    if (!kDebugMode) return;

    if (ServerConfig.environment.name != 'dev') {
      throw StateError(
        'College seeding is allowed only in DEV.',
      );
    }

    final firestore = FirebaseFirestore.instance;

    final col = firestore.collection(
      ServerConfig.collegesCollection,
    );

    final batch = firestore.batch();

    for (final c in _colleges) {
      batch.set(col.doc(c['id']! as String), {
        'name': c['name'],
        'code': c['code'],
        'city': c['city'],
        'active': true,
      });
    }

    await batch.commit();

    debugPrint(
      '✅ [CollegesSeed] ${_colleges.length} colleges written',
    );
  }

  @override
  State<CollegesSeed> createState() => _CollegesSeedState();
}

class _CollegesSeedState extends State<CollegesSeed> {
  bool _isLoading = false;

  Future<void> _insertColleges() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      await CollegesSeed.run();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Colleges inserted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to insert colleges: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode ||
        ServerConfig.environment.name != 'dev') {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _insertColleges,
        icon: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.cloud_upload_outlined),
        label: Text(
          _isLoading
              ? 'Inserting Colleges...'
              : 'Insert Colleges',
        ),
      ),
    );
  }
}