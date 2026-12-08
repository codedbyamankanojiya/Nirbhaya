import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nirbhaya/features/contacts/domain/contact_model.dart';
import 'package:nirbhaya/features/auth/domain/user_model.dart';
import 'package:nirbhaya/features/incidents/domain/incident_model.dart';

class FirebaseSyncService {
  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  String get _currentUserId {
    if (!_isFirebaseReady) return 'guest_device_user';
    try {
      return _auth.currentUser?.uid ?? 'guest_device_user';
    } catch (_) {
      return 'guest_device_user';
    }
  }

  /// Dispatches an active SOS distress signal to Cloud Firestore without
  /// blocking offline execution (returns client-generated ID immediately).
  Future<String?> recordSosAlert({
    required double? latitude,
    required double? longitude,
    required String description,
  }) async {
    if (!_isFirebaseReady) return null;
    try {
      final docRef = _firestore.collection('sos_alerts').doc();
      // Fire-and-forget Firestore write so offline mode buffers locally
      // without ever blocking emergency SOS activation.
      docRef.set({
        'id': docRef.id,
        'userId': _currentUserId,
        'status': 'ACTIVE',
        'latitude': latitude,
        'longitude': longitude,
        'description': description,
        'timestamp': FieldValue.serverTimestamp(),
      }).catchError((e) {
        debugPrint('Firestore SOS dispatch buffered/fallback: $e');
      });
      return docRef.id;
    } catch (e) {
      debugPrint('Firestore SOS dispatch fallback: $e');
      return null;
    }
  }

  /// Updates an existing SOS alert coordinates once live GPS lock refines
  Future<void> updateSosLocation(String sosId, double latitude, double longitude) async {
    try {
      if (sosId.isEmpty || sosId.startsWith('local_')) return;
      _firestore.collection('sos_alerts').doc(sosId).update({
        'latitude': latitude,
        'longitude': longitude,
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      }).catchError((e) {
        debugPrint('Firestore update location fallback: $e');
      });
    } catch (_) {}
  }

  /// Updates the status of an existing SOS incident (e.g. CANCELLED, RESOLVED, FALSE_ALARM)
  Future<void> updateSosStatus(String sosId, String status) async {
    try {
      if (sosId.isEmpty || sosId.startsWith('local_')) return;
      _firestore.collection('sos_alerts').doc(sosId).update({
        'status': status,
        'resolvedAt': FieldValue.serverTimestamp(),
      }).catchError((e) {
        debugPrint('Firestore update status fallback: $e');
      });
    } catch (e) {
      debugPrint('Firestore update status fallback: $e');
    }
  }

  /// Syncs user emergency contacts to Cloud Firestore
  Future<void> syncEmergencyContacts(List<EmergencyContact> contacts) async {
    if (!_isFirebaseReady) return;
    try {
      final batch = _firestore.batch();
      final contactsCollection = _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('contacts');

      for (final contact in contacts) {
        final docRef = contactsCollection.doc(contact.id.toString());
        batch.set(docRef, {
          'id': contact.id,
          'name': contact.name,
          'phone': contact.phone,
          'email': contact.email,
          'relation': contact.relation,
          'priority': contact.priority,
          'isPrimary': contact.isPrimary,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      batch.commit().catchError((e) {
        debugPrint('Firestore sync contacts buffered/fallback: $e');
      });
    } catch (e) {
      debugPrint('Firestore sync contacts fallback: $e');
    }
  }

  /// Syncs user profile and medical card details to Cloud Firestore
  Future<void> syncProfile(ProfileModel profile) async {
    if (!_isFirebaseReady) return;
    try {
      _firestore.collection('users').doc(_currentUserId).set({
        'id': profile.id,
        'name': profile.name,
        'email': profile.emergencyEmail,
        'phone': profile.emergencyPhone,
        'address': profile.address,
        'dob': profile.dob,
        'gender': profile.gender,
        'bloodGroup': profile.bloodGroup,
        'allergies': profile.allergies,
        'conditions': profile.conditions,
        'primaryPhysician': profile.primaryPhysician,
        'medicalNotes': profile.medicalNotes,
        'govtId': profile.govtId,
        'emergencyCode': profile.emergencyCode,
        'vehicleNumber': profile.vehicleNumber,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).catchError((e) {
        debugPrint('Firestore sync profile buffered/fallback: $e');
      });
    } catch (e) {
      debugPrint('Firestore sync profile fallback: $e');
    }
  }

  /// Loads user profile from Cloud Firestore
  Future<ProfileModel?> fetchProfile(String uid) async {
    if (!_isFirebaseReady) return null;
    try {
      final snap = await _firestore
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 4));
      if (snap.exists && snap.data() != null) {
        final data = snap.data()!;
        return ProfileModel(
          id: data['id'] as String? ?? 'profile_$uid',
          userId: uid,
          name: data['name'] as String? ?? '',
          dob: data['dob'] as String?,
          gender: data['gender'] as String?,
          bloodGroup: data['bloodGroup'] as String?,
          emergencyEmail: data['email'] as String?,
          emergencyPhone: data['phone'] as String?,
          address: data['address'] as String?,
          allergies: data['allergies'] as String?,
          conditions: data['conditions'] as String?,
          primaryPhysician: data['primaryPhysician'] as String?,
          medicalNotes: data['medicalNotes'] as String?,
          govtId: data['govtId'] as String?,
          emergencyCode: data['emergencyCode'] as String?,
          vehicleNumber: data['vehicleNumber'] as String?,
        );
      }
    } catch (e) {
      debugPrint('Firestore fetch profile fallback: $e');
    }
    return null;
  }

  /// Syncs an incident report to Cloud Firestore
  Future<void> syncIncident(Incident incident) async {
    if (!_isFirebaseReady) return;
    try {
      _firestore.collection('incidents').doc(incident.id).set(
        incident.toJson(),
        SetOptions(merge: true),
      ).catchError((e) {
        debugPrint('Firestore sync incident buffered/fallback: $e');
      });
    } catch (e) {
      debugPrint('Firestore sync incident fallback: $e');
    }
  }
}
