import 'package:dio/dio.dart';
import 'package:sankalp/core/services/app_services.dart';

class FamilyRepository {
  FamilyRepository._();

  static Map<String, dynamic> _toMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    throw Exception('Invalid server response.');
  }

  static Exception _handleError(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is DioException) {
      final responseData = error.response?.data;

      if (responseData is Map) {
        final message = responseData['message']?.toString();

        if (message != null && message.isNotEmpty) {
          return Exception(message);
        }

        final errors = responseData['errors'];

        if (errors is Map) {
          for (final value in errors.values) {
            if (value is List && value.isNotEmpty) {
              return Exception(value.first.toString());
            }
          }
        }
      }

      return Exception(fallback);
    }

    return Exception(
      error.toString().replaceFirst('Exception: ', ''),
    );
  }

  static Map<String, dynamic> _responseData(dynamic response) {
    final body = _toMap(response);

    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Request failed.',
      );
    }

    final data = body['data'];

    if (data is! Map) {
      throw Exception('Invalid response data.');
    }

    return Map<String, dynamic>.from(data);
  }

  /// Fetch the currently logged-in user's family.
  /// Returns null when the user has no active family.
  static Future<Map<String, dynamic>?> fetchFamily() async {
    try {
      final response = await AppServices.api.dio.get('/family');

      return _responseData(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }

      throw _handleError(
        e,
        fallback: 'Unable to load Family Sankalp.',
      );
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to load Family Sankalp.',
      );
    }
  }

  /// Create a new family.
  static Future<Map<String, dynamic>> createFamily({
    required String familyName,
    required int sankalpId,
    int targetCount = 100000,
    String? displayName,
  }) async {
    try {
      final response = await AppServices.api.dio.post(
        '/family',
        data: {
          'family_name': familyName,
          'target_count': targetCount,
          'sankalp_id': sankalpId,
          if (displayName != null && displayName.trim().isNotEmpty)
            'display_name': displayName.trim(),
        },
      );

      return _responseData(response.data);
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to create family.',
      );
    }
  }

  /// Fetch invitations belonging to the owner's family.
  static Future<Map<String, dynamic>> fetchInvitations() async {
    try {
      final response = await AppServices.api.dio.get(
        '/family/invitations',
      );

      return _responseData(response.data);
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to load family invitations.',
      );
    }
  }

  /// Send an invitation using email or phone.
  static Future<Map<String, dynamic>> sendInvitation({
    String? email,
    String? phone,
    String? relationship,
  }) async {
    try {
      final response = await AppServices.api.dio.post(
        '/family/invitations',
        data: {
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (relationship != null && relationship.trim().isNotEmpty)
            'relationship': relationship.trim(),
        },
      );

      return _responseData(response.data);
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to send family invitation.',
      );
    }
  }

  /// Accept an invitation using its one-time token.
  static Future<Map<String, dynamic>> acceptInvitation({
    required String token,
    required int sankalpId,
    String? displayName,
  }) async {
    try {
      final response = await AppServices.api.dio.post(
        '/family/invitations/accept',
        data: {
          'token': token,
          'sankalp_id': sankalpId,
          if (displayName != null && displayName.trim().isNotEmpty)
            'display_name': displayName.trim(),
        },
      );

      return _responseData(response.data);
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to accept family invitation.',
      );
    }
  }

  /// Decline an invitation.
  static Future<void> declineInvitation({
    required String token,
  }) async {
    try {
      final response = await AppServices.api.dio.post(
        '/family/invitations/decline',
        data: {'token': token},
      );

      final body = _toMap(response.data);

      if (body['success'] != true) {
        throw Exception(
          body['message']?.toString() ?? 'Unable to decline invitation.',
        );
      }
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to decline family invitation.',
      );
    }
  }

  /// Cancel a pending invitation.
  static Future<void> cancelInvitation(int invitationId) async {
    try {
      final response = await AppServices.api.dio.post(
        '/family/invitations/$invitationId/cancel',
      );

      final body = _toMap(response.data);

      if (body['success'] != true) {
        throw Exception(
          body['message']?.toString() ?? 'Unable to cancel invitation.',
        );
      }
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to cancel family invitation.',
      );
    }
  }

  /// Remove a member from the family.
  static Future<void> removeMember(int memberId) async {
    try {
      final response = await AppServices.api.dio.delete(
        '/family/members/$memberId',
      );

      final body = _toMap(response.data);

      if (body['success'] != true) {
        throw Exception(
          body['message']?.toString() ?? 'Unable to remove family member.',
        );
      }
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to remove family member.',
      );
    }
  }

  /// Leave the current family.
  static Future<void> leaveFamily() async {
    try {
      final response = await AppServices.api.dio.post(
        '/family/leave',
      );

      final body = _toMap(response.data);

      if (body['success'] != true) {
        throw Exception(
          body['message']?.toString() ?? 'Unable to leave family.',
        );
      }
    } catch (e) {
      throw _handleError(
        e,
        fallback: 'Unable to leave family.',
      );
    }
  }
}
