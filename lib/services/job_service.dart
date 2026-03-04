import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/job.dart';

class JobService {
  Future<List<Job>> getJobs({
    String? search,
    String? tag,
    int page = 1,
    int limit = 50,
  }) async {
    try {
      final uri = Uri.parse(ApiConfig.jobsEndpoint).replace(
        queryParameters: {
          if (search != null && search.isNotEmpty) 'search': search,
          if (tag != null && tag != 'All') 'tags': tag,
          'page': page.toString(),
          'limit': limit.toString(),
        },
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final List<dynamic> jobsJson = data['data'];
          return jobsJson.map((json) => Job.fromJson(json)).toList();
        }
      }
      return [];
    } catch (e) {
      print('Error fetching jobs: $e');
      return [];
    }
  }

  Future<Job?> getJobById(String id) async {
    try {
      final uri = Uri.parse(ApiConfig.jobByIdEndpoint(id));
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return Job.fromJson(data['data']);
        }
      }
      return null;
    } catch (e) {
      print('Error fetching job: $e');
      return null;
    }
  }
}
