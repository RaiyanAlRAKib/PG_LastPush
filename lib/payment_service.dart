import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentException implements Exception {
  final String message;
  PaymentException(this.message);
  @override
  String toString() => message;
}

/// pending = the gateway has not reported a payment yet (keep waiting).
enum PaymentOutcome { success, failed, cancelled, pending }

class PaymentResult {
  final PaymentOutcome outcome;
  final String? message;
  const PaymentResult(this.outcome, [this.message]);
}

class PaymentStart {
  final bool isFree;
  final String? paymentId;
  final String? gatewayUrl;
  final String? callbackUrl;

  const PaymentStart({
    required this.isFree,
    this.paymentId,
    this.gatewayUrl,
    this.callbackUrl,
  });
}

/// Talks to the "shurjopay-payment" Supabase Edge Function.
/// The gateway login lives only on the server, never in the app.
class PaymentService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<PaymentStart> startPayment(String courseId) async {
    final data = await _invoke({'action': 'create', 'courseId': courseId});
    if (data['free'] == true) return const PaymentStart(isFree: true);
    return PaymentStart(
      isFree: false,
      paymentId: data['paymentId'] as String,
      gatewayUrl: data['gatewayUrl'] as String,
      callbackUrl: data['callbackUrl'] as String,
    );
  }

  Future<PaymentResult> confirmPayment(String paymentId) async {
    final data = await _invoke({'action': 'execute', 'paymentId': paymentId});
    final status = data['status'];
    final message = data['message'] as String?;
    if (status == 'completed') {
      return const PaymentResult(PaymentOutcome.success);
    }
    if (status == 'pending') {
      return PaymentResult(
        PaymentOutcome.pending,
        message ?? 'We have not received your payment yet.',
      );
    }
    return PaymentResult(
      PaymentOutcome.failed,
      message ?? 'Payment was not completed.',
    );
  }

  Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    try {
      final res = await _client.functions
          .invoke('shurjopay-payment', body: body)
          .timeout(const Duration(seconds: 25));
      final data = res.data;
      if (data is Map<String, dynamic>) return data;
      throw PaymentException('Unexpected response from payment service.');
    } on FunctionException catch (e) {
      final details = e.details;
      final message = (details is Map && details['error'] is String)
          ? details['error'] as String
          : 'Payment service error (${e.status}).';
      throw PaymentException(message);
    } on PaymentException {
      rethrow;
    } catch (_) {
      throw PaymentException(
        'The payment service did not respond. Please check your connection and try again.',
      );
    }
  }
}