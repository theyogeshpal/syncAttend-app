import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://syncattend.onrender.com/api';

  // ─── AUTH ─────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> login({required String mobile, required String password, required String deviceId}) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'mobile': mobile, 'password': password, 'deviceId': deviceId}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'data': data} : {'success': false, 'message': data['message'] ?? 'Login failed'};
    } catch (e) { return {'success': false, 'message': 'Cannot connect: $e'}; }
  }

  static Future<Map<String, dynamic>> onboardStudent({required String name, required String mobile, required String branch, required String year, required String session}) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/auth/onboard'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'name': name, 'mobile': mobile, 'branch': branch, 'year': year, 'session': session}));
      final data = jsonDecode(res.body);
      return res.statusCode == 201 ? {'success': true, 'data': data} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<Map<String, dynamic>> changePassword({required String userId, required String oldPassword, required String newPassword}) async {
    try {
      final res = await http.put(Uri.parse('$baseUrl/auth/change-password'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'userId': userId, 'oldPassword': oldPassword, 'newPassword': newPassword}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  // ─── BATCH ────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> createBatch({required String name, required String teacherId, required List<String> studentIds}) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/attendance/batch/create'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'name': name, 'teacherId': teacherId, 'studentIds': studentIds}));
      final data = jsonDecode(res.body);
      return res.statusCode == 201 ? {'success': true, 'data': data} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<Map<String, dynamic>> addStudentsToBatch(String batchId, List<String> studentIds) async {
    try {
      final res = await http.put(Uri.parse('$baseUrl/attendance/batch/$batchId/add-students'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'studentIds': studentIds}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error'}; }
  }

  static Future<Map<String, dynamic>> removeStudentFromBatch(String batchId, String studentId) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/attendance/batch/$batchId/student/$studentId'));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error'}; }
  }

  static Future<Map<String, dynamic>> editBatch(String batchId, String name) async {
    try {
      final res = await http.put(Uri.parse('$baseUrl/attendance/batch/$batchId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'name': name}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<List<dynamic>> getTeacherBatches(String teacherId) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/attendance/batch/teacher/$teacherId'));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (_) {}
    return [];
  }

  static Future<List<dynamic>> getStudentBatches(String studentId) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/attendance/batch/student/$studentId'));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (_) {}
    return [];
  }

  static Future<List<dynamic>> getStudentsByFilter({required String branch, required String year, required String session}) async {
    try {
      final uri = Uri.parse('$baseUrl/attendance/batch/students/filter')
          .replace(queryParameters: {'branch': branch, 'year': year, 'session': session});
      final res = await http.get(uri);
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (_) {}
    return [];
  }

  static Future<List<dynamic>> getAllStudents() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/attendance/batch/students/all'));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> deleteBatch(String batchId) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/attendance/batch/$batchId'));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }



  static Future<Map<String, dynamic>> updateStudentProfile(String studentId, {String? name, String? branch, String? year, String? session, String? mobile, String? enrollmentNumber, String? gender, String? dob}) async {
    try {
      final body = <String, String>{};
      if (name != null) body['name'] = name;
      if (branch != null) body['branch'] = branch;
      if (year != null) body['year'] = year;
      if (session != null) body['session'] = session;
      if (mobile != null) body['mobile'] = mobile;
      if (enrollmentNumber != null) body['enrollmentNumber'] = enrollmentNumber;
      if (gender != null) body['gender'] = gender;
      if (dob != null) body['dob'] = dob;
      final res = await http.put(Uri.parse('$baseUrl/attendance/student/$studentId/profile'),
          headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'data': data} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<Map<String, dynamic>> updateTeacherProfile(String teacherId, {String? name, String? mobile, String? branch}) async {
    try {
      final body = <String, String>{};
      if (name != null) body['name'] = name;
      if (mobile != null) body['mobile'] = mobile;
      if (branch != null) body['branch'] = branch;
      final res = await http.put(Uri.parse('$baseUrl/auth/teacher/$teacherId/profile'),
          headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'data': data} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<Map<String, dynamic>> resetStudentDevice(String studentId) async {
    try {
      final res = await http.put(Uri.parse('$baseUrl/auth/reset-device/$studentId'));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  // ─── ATTENDANCE ───────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> startSession({required String batchId, required double latitude, required double longitude}) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/attendance/start-session'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'batchId': batchId, 'latitude': latitude, 'longitude': longitude}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<Map<String, dynamic>> endSession(String batchId) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/attendance/end-session'),
          headers: {'Content-Type': 'application/json'}, body: jsonEncode({'batchId': batchId}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<Map<String, dynamic>> getAttendanceByBatch(String batchId, {String? date}) async {
    try {
      final uri = Uri.parse('$baseUrl/attendance/records/$batchId')
          .replace(queryParameters: date != null ? {'date': date} : null);
      final res = await http.get(uri);
      if (res.statusCode == 200) return {'success': true, 'data': jsonDecode(res.body)};
    } catch (_) {}
    return {'success': false, 'data': null};
  }

  static Future<Map<String, dynamic>> getMonthlyAttendance(String batchId, {int? month, int? year}) async {
    try {
      final now = DateTime.now();
      final uri = Uri.parse('$baseUrl/attendance/monthly/$batchId').replace(queryParameters: {
        'month': '${month ?? now.month}', 'year': '${year ?? now.year}'
      });
      final res = await http.get(uri);
      if (res.statusCode == 200) return {'success': true, 'data': jsonDecode(res.body)};
    } catch (_) {}
    return {'success': false, 'data': null};
  }

  static Future<Map<String, dynamic>> getStudentBatchStats(String studentId, String batchId) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/attendance/stats/$studentId/$batchId'));
      if (res.statusCode == 200) return {'success': true, 'data': jsonDecode(res.body)};
    } catch (_) {}
    return {'success': false, 'data': null};
  }

  static Future<List<dynamic>> getStudentAttendanceHistory(String studentId) async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/attendance/student/$studentId'));
      if (res.statusCode == 200) return jsonDecode(res.body);
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> markAttendance({required String studentId, required String batchId, required double latitude, required double longitude}) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/attendance/mark-present'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'studentId': studentId, 'batchId': batchId, 'studentLat': latitude, 'studentLng': longitude}));
      final data = jsonDecode(res.body);
      return res.statusCode == 201 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }
  // ─── ADMIN & PROFILE ────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> uploadProfilePic(String userId, String base64Image) async {
    try {
      final res = await http.put(Uri.parse('$baseUrl/auth/profile-pic/$userId'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'base64Image': base64Image}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'data': data} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  static Future<List<dynamic>> getTeachers() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/admin/teachers'));
      return res.statusCode == 200 ? jsonDecode(res.body) : [];
    } catch (e) { return []; }
  }

  static Future<Map<String, dynamic>> deleteTeacher(String id) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/admin/teacher/$id'));
      return res.statusCode == 200 ? {'success': true} : {'success': false};
    } catch (e) { return {'success': false, 'message': 'Error: $e'}; }
  }

  static Future<Map<String, dynamic>> deleteStudent(String id) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/admin/student/$id'));
      return res.statusCode == 200 ? {'success': true} : {'success': false};
    } catch (e) { return {'success': false, 'message': 'Error: $e'}; }
  }

  static Future<List<dynamic>> getAllBatches() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/admin/batches'));
      return res.statusCode == 200 ? jsonDecode(res.body) : [];
    } catch (e) { return []; }
  }

  static Future<Map<String, dynamic>> registerTeacher({required String name, required String mobile, required String password}) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/auth/register-teacher'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'name': name, 'mobile': mobile, 'password': password}));
      final data = jsonDecode(res.body);
      return res.statusCode == 201 ? {'success': true, 'message': data['message']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error: $e'}; }
  }

  // Settings
  static Future<Map<String, dynamic>> getSettings() async {
    try {
      final res = await http.get(Uri.parse('$baseUrl/settings'));
      return res.statusCode == 200 ? jsonDecode(res.body) : {'branches': [], 'sessions': []};
    } catch (e) { return {'branches': [], 'sessions': []}; }
  }

  static Future<Map<String, dynamic>> addSettingValue(String key, String value) async {
    try {
      final res = await http.post(Uri.parse('$baseUrl/settings'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'key': key, 'value': value}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'values': data['values']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error'}; }
  }

  static Future<Map<String, dynamic>> removeSettingValue(String key, String value) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/settings'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'key': key, 'value': value}));
      final data = jsonDecode(res.body);
      return res.statusCode == 200 ? {'success': true, 'values': data['values']} : {'success': false, 'message': data['message'] ?? 'Failed'};
    } catch (e) { return {'success': false, 'message': 'Network error'}; }
  }
}
