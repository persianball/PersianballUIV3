// bloc/verify_otp/verify_otp_bloc.dart
import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../../constant/urls.dart';

part 'verify_otp_event.dart';
part 'verify_otp_state.dart';

class VerifyOtpBloc extends Bloc<VerifyOtpEvent, VerifyOtpState> {
  static const String apiUrl = '${URLs.baseUrl}/v1/user/code/verify/';

  VerifyOtpBloc() : super(VerifyOtpInitial()) {
    on<OtpSubmitted>((event, emit) async {
      emit(VerifyOtpLoading());

      try {

        final body = {
          'code': event.code,
        };

        if (event.email != null) {
          body['email'] = event.email!;
        } else if (event.mobileNumber != null) {
          body['mobile_number'] = event.mobileNumber!;
        }

        final response = await http.post(
          Uri.parse(apiUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        );
        if (response.statusCode == 200 || response.statusCode == 201) {
          // توکنِ این پاسخ ذخیره نمی‌شود: اپ با توکنِ ورود کار می‌کند
          // (POST user/login/) و صفحه بعد از تأیید با آن وارد می‌شود.
          final data = jsonDecode(response.body);
          emit(VerifyOtpSuccess(
              data is Map<String, dynamic> ? data : const {}));
        } else {
          final error = jsonDecode(response.body);
          final message = error['message'] ?? 'کد وارد شده نامعتبر است';
          emit(VerifyOtpFailure(message));
        }
      } catch (e) {
        emit(VerifyOtpFailure('عدم دسترسی به سرور. لطفاً اینترنت خود را بررسی کنید.'));
      }
    });
  }
}