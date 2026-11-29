import 'package:bbtml_new/blocs/login/login_bloc.dart';
import 'package:bbtml_new/screens/tabs_page.dart';
import 'package:bbtml_new/theme/app_colors_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../blocs/login/login_event.dart';
import '../common/api_status.dart';
import '../common/common_state.dart';
import '../widgets/common_snackbar.dart';

class OTPPage extends StatefulWidget {
  const OTPPage({super.key, required this.mobile, required this.countryCode});
  final int mobile;
  final int countryCode;
  @override
  State<OTPPage> createState() => _OTPPageState();
}

class _OTPPageState extends State<OTPPage> {
  final PinInputController _controller = PinInputController();
  final LoginBloc _verifyOtpBloc = LoginBloc();
  bool isLoading = false;
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final radius = screenSize.height * 0.08;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 25, vertical: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Hero(
              tag: 'logo',
              child: Image.asset(
                isDarkTheme
                    ? "assets/images/belbird_logo_dark.png"
                    : "assets/images/belbird_logo.png",
                height: radius,
                fit: BoxFit.fill,
              ),
            ),
            SizedBox(height: screenSize.height * 0.15),
            Text("Verify OTP",
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).appColors.textSecondary)),
            SizedBox(height: screenWidth * 0.1),
            Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const int pinLength = 6;
                  const double spacing = 8;
                  const double horizontalPadding = 16;

                  final availableWidth =
                      constraints.maxWidth - horizontalPadding * 2;

                  final cellWidth =
                      (availableWidth - (spacing * (pinLength - 1))) /
                          pinLength;

                  final double responsiveCellWidth =
                      cellWidth.clamp(36.0, 56.0);

                  return Form(
                    key: _formKey,
                    child: MaterialPinFormField(
                      length: pinLength,
                      pinController: _controller,
                      autoFocus: true,
                      enablePaste: false,
                      theme: MaterialPinTheme(
                        textStyle: Theme.of(context).textTheme.titleLarge,
                        shape: MaterialPinShape.outlined,
                        cellSize: Size(responsiveCellWidth, 60),
                        borderRadius: BorderRadius.circular(8),
                        focusedFillColor:
                            Theme.of(context).appColors.background,
                        filledFillColor: Theme.of(context).appColors.background,
                        fillColor: Theme.of(context).appColors.background,
                        errorBorderColor: Theme.of(context).appColors.redButton,
                        focusedBorderColor: Theme.of(context).appColors.primary,
                        borderColor: Theme.of(context).appColors.textSecondary,
                        borderWidth: 2,
                        hintCharacter: '-',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'OTP is required';
                        }

                        if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
                          return 'Enter a valid 6-digit OTP';
                        }

                        return null;
                      },
                      onChanged: (value) => debugPrint('Changed: $value'),
                      onCompleted: (pin) => debugPrint('PIN: $pin'),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              height: screenWidth * 0.04,
            ),
            SizedBox(
                width: double.infinity,
                child: BlocListener<LoginBloc, CommonState>(
                  bloc: _verifyOtpBloc,
                  listener: (context, state) {
                    ApiStatus apiResponse = state.apiStatus;
                    if (apiResponse is ApiResponse) {
                      setState(() {
                        isLoading = false;
                      });
                      final responseData = apiResponse.response;
                      debugPrint("Response data====>$responseData");
                      if (responseData != null &&
                          responseData["status"] == "success") {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const TabsPage()),
                          (route) => false,
                        );
                      }
                    } else if (apiResponse is ApiLoadingState) {
                      setState(() {
                        isLoading = true;
                      });
                    } else if (apiResponse is ApiFailureState) {
                      setState(() {
                        isLoading = false;
                      });
                      final exception = apiResponse.exception.toString();
                      debugPrint(exception);
                      String errorMessage =
                          'Something went wrong! Please try again';
                      final messageMatch =
                          RegExp(r'message:\s*([^}]+)').firstMatch(exception);
                      if (messageMatch != null) {
                        errorMessage =
                            messageMatch.group(1)?.trim() ?? errorMessage;
                      }
                      showSnackBar(context, errorMessage);
                    }
                  },
                  child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          _verifyOtpBloc.add(VerifyOtpEvent(
                              mobile: widget.mobile,
                              countryCode: widget.countryCode,
                              otp: int.parse(_controller.text)));
                        }
                      },
                      child: const Text("Verify")),
                )),
            SizedBox(
              height: screenWidth * 0.04,
            ),
            Center(
                child: TextButton(
                    onPressed: () {}, child: const Text("Resend OTP"))),
          ],
        ),
      ),
    );
  }
}
