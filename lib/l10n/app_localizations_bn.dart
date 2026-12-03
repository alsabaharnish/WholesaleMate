// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appName => 'WholesaleMate';

  @override
  String get appearanceDark => 'ডার্ক';

  @override
  String get appearanceLight => 'লাইট';

  @override
  String get appearanceSystem => 'ফোনের মতো';

  @override
  String get appearanceTitle => 'থিম';

  @override
  String get auditAuthActionFailed =>
      'কাজটি হয়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String auditAuthAlreadyChanged(String name) {
    return '$name আগেই পরিবর্তন করা হয়েছে, হয়তো অন্য কোনো ফোন থেকে। তালিকায় এর বর্তমান অবস্থা দেখানো আছে।';
  }

  @override
  String get auditAuthChangeQueued =>
      'সার্ভার থেকে এখনও সাড়া আসেনি। পরিবর্তনটি এই ফোনে রাখা আছে, সংযোগ ফিরলে শেষ হবে। আবার চেষ্টা করার আগে তালিকাটি দেখে নিন।';

  @override
  String get auditAuthClearFilters => 'খোঁজ ও ফিল্টার মুছুন';

  @override
  String get auditAuthLateRefused =>
      'আগের একটি পরিবর্তন সার্ভার গ্রহণ করেনি। তালিকাটি দেখে আবার চেষ্টা করুন।';

  @override
  String auditAuthReactivateStoreNamed(String store) {
    return '$store আবার চালু করুন';
  }

  @override
  String get auditAuthRequestsUnavailable =>
      'স্টোরের আবেদনগুলো লোড করা যায়নি, তাই কিছু আবেদন অপেক্ষায় থাকতে পারে।';

  @override
  String get auditAuthSaving => 'সংরক্ষণ হচ্ছে…';

  @override
  String get auditAuthSending => 'পাঠানো হচ্ছে…';

  @override
  String get auditAuthSendingReset => 'রিসেট ইমেইল পাঠানো হচ্ছে…';

  @override
  String get auditAuthStillConnecting =>
      'এখনও সংযোগ হচ্ছে… ইন্টারনেট সংযোগ দেখে নিন। লোড হলেই আপনার অ্যাকাউন্ট খুলবে, অথবা সাইন আউট করে পরে চেষ্টা করতে পারেন।';

  @override
  String auditAuthSuspendStoreNamed(String store) {
    return '$store স্থগিত করুন';
  }

  @override
  String get audithomeSearchEntriesHint =>
      'দোকান, বিবরণ, মাধ্যম বা টাকার অঙ্ক দিয়ে খুঁজুন';

  @override
  String audithomeStoreSwitcherTooltip(String store) {
    return 'স্টোর বদলান (দেখানো হচ্ছে $store)';
  }

  @override
  String get authAccountCreatedVerify =>
      'অ্যাকাউন্ট তৈরি হয়েছে। আমাদের পাঠানো ইমেইলটি যাচাই করুন, তারপর চালিয়ে যেতে এখানে ফিরে আসুন।';

  @override
  String get authAccountEmail => 'অ্যাকাউন্টের ইমেইল';

  @override
  String get authAccountNotice => 'অ্যাকাউন্ট বিজ্ঞপ্তি';

  @override
  String get authActivationNote =>
      'ইমেইল যাচাইয়ের পর আপনার ব্যবসার তথ্য দিন। Impact Sol আপনার প্রথম স্টোরের অনুরোধ অনুমোদন করলে গ্রাহক, বিক্রি ও বাকির হিসাব চালু হবে।';

  @override
  String authAlreadyVerified(String action) {
    return 'এই ইমেইল ঠিকানা আগেই যাচাই করা হয়েছে, তাই নতুন ইমেইল পাঠানো হয়নি। চালিয়ে যেতে “$action” চাপুন।';
  }

  @override
  String get authApprovalInProgress => 'অনুমোদন চলছে';

  @override
  String get authApprovalRefreshes =>
      'অনুমোদনের অবস্থা নিজে থেকেই হালনাগাদ হয়। এই স্ক্রিন খোলা রেখে দিতে পারেন।';

  @override
  String get authBusinessDetailsBody =>
      'এই তথ্য আপনার অ্যাকাউন্টের সঙ্গে Impact Sol দেখতে পাবে। এরপর আপনার প্রথম স্টোরের অনুরোধ করুন; অনুমোদন পেলেই গ্রাহক ও বিক্রির হিসাব চালু হবে।';

  @override
  String get authBusinessDetailsEyebrow => 'ইমেইল যাচাই হয়েছে';

  @override
  String get authBusinessDetailsTitle => 'আপনার ব্যবসার তথ্য দিন';

  @override
  String get authBusinessName => 'ব্যবসার নাম';

  @override
  String get authBusinessPhone => 'মোবাইল নম্বর';

  @override
  String get authCheckingVerification => 'যাচাই পরীক্ষা করা হচ্ছে…';

  @override
  String get authCompleteInvitation => 'অ্যাকাউন্ট তৈরি করুন';

  @override
  String get authConfirmPassword => 'পাসওয়ার্ড আবার লিখুন';

  @override
  String get authCopy => 'কপি';

  @override
  String get authCreateAccount => 'অ্যাকাউন্ট তৈরি করুন';

  @override
  String get authCreateLoginBody =>
      'আপনার ইমেইল ও নিজের পছন্দের একটি পাসওয়ার্ড দিয়ে সাইন আপ করুন। কোনো কন্ট্রোলার আমন্ত্রণ জানালে আমন্ত্রিত ইমেইলটিই ব্যবহার করুন।';

  @override
  String get authCreateLoginTitle => 'আপনার হোলসেলার অ্যাকাউন্ট তৈরি করুন';

  @override
  String get authCreatePassword => 'পাসওয়ার্ড তৈরি করুন';

  @override
  String get authCreateWorkspace => 'আমার ওয়ার্কস্পেস তৈরি করুন';

  @override
  String get authCreatingAccount => 'অ্যাকাউন্ট তৈরি হচ্ছে…';

  @override
  String get authCreatingAccountSemantics =>
      'অ্যাকাউন্ট তৈরি হচ্ছে। একটু অপেক্ষা করুন।';

  @override
  String get authCreatingWorkspace => 'আপনার ওয়ার্কস্পেস তৈরি হচ্ছে…';

  @override
  String authEmailDeveloper(String name, String email) {
    return '$email ঠিকানায় $name-কে ইমেইল করুন';
  }

  @override
  String authEmailLabel(String email) {
    return 'ইমেইল: $email';
  }

  @override
  String get authEnterAccountEmail => 'অ্যাকাউন্টের ইমেইল লিখুন।';

  @override
  String get authEnterBusinessName => 'আপনার ব্যবসার নাম লিখুন।';

  @override
  String get authEnterInvitedEmail => 'আপনার ইমেইল লিখুন।';

  @override
  String get authEnterPassword => 'আপনার পাসওয়ার্ড লিখুন।';

  @override
  String get authEnterUsername => 'আপনার ইউজারনেম বা ইমেইল লিখুন।';

  @override
  String get authEnterValidEmail => 'সঠিক ইমেইল লিখুন।';

  @override
  String get authEnterValidEmailAddress => 'সঠিক ইমেইল ঠিকানা লিখুন।';

  @override
  String get authEnterYourName => 'আপনার নাম লিখুন।';

  @override
  String get authFeatureDues => 'WhatsApp রিমাইন্ডারসহ বাকির হিসাব';

  @override
  String get authFeatureLedgers => 'চলতি ব্যালান্সসহ গ্রাহকের খাতা';

  @override
  String get authFeatureTotals => 'প্রতিদিনের বিক্রি ও আদায়ের মোট হিসাব';

  @override
  String get authForgotPassword => 'পাসওয়ার্ড ভুলে গেছেন?';

  @override
  String get authHideConfirmation => 'আবার লেখা পাসওয়ার্ড লুকান';

  @override
  String get authHidePassword => 'পাসওয়ার্ড লুকান';

  @override
  String get authIncompleteMessage =>
      'আপনার অ্যাকাউন্ট চালু আছে, কিন্তু এর ব্যবসার কাজের জায়গা এখনো যুক্ত হয়নি। সেটআপ শেষ করতে আপনার কন্ট্রোলারকে বলুন।';

  @override
  String get authIncompleteTitle => 'ব্যবসার প্রোফাইল অসম্পূর্ণ';

  @override
  String get authInvitationOnly => 'সাইন আপ ফ্রি';

  @override
  String get authInvitedByController => 'WholesaleMate-এ নতুন?';

  @override
  String get authInvitedEmail => 'ইমেইল';

  @override
  String get authMarketingBody =>
      'যেকোনো ডিভাইস থেকে প্রতিটি খুচরা দোকান, বাকিতে বিক্রি, আদায় ও পাওনা বাকির হিসাব রাখুন।';

  @override
  String get authMarketingHeadline =>
      'আপনার পাইকারি ব্যবসা,\nপরিষ্কারভাবে পরিচালনা করুন।';

  @override
  String get authMarketingTag => 'পাইকারি ব্যবসা, এখন সহজ';

  @override
  String get authPassword => 'পাসওয়ার্ড';

  @override
  String authPasswordStrength(String label) {
    return 'পাসওয়ার্ডের শক্তি: $label';
  }

  @override
  String get authPasswordTooShort => 'কমপক্ষে ৮ অক্ষর ব্যবহার করুন।';

  @override
  String get authPasswordsDoNotMatch => 'পাসওয়ার্ড দুটি মেলেনি।';

  @override
  String get authPendingMessage =>
      'আপনার নিবন্ধন সম্পন্ন হয়েছে। খাতা খোলার আগে আপনার কন্ট্রোলারকে অ্যাকাউন্টটি চালু করতে হবে।';

  @override
  String get authPendingTitle => 'কন্ট্রোলারের অনুমোদনের অপেক্ষায়';

  @override
  String get authPreparingWorkspace => 'আপনার কাজের জায়গা প্রস্তুত হচ্ছে';

  @override
  String get authProductOf => 'তৈরি করেছে';

  @override
  String get authProfileErrorMessage =>
      'আপনার WholesaleMate অ্যাক্সেস প্রোফাইল নিরাপদে লোড করা যায়নি। ইন্টারনেট সংযোগ দেখে নিন, তারপর সাইন আউট করে আবার চেষ্টা করুন।';

  @override
  String get authProfileErrorTitle => 'অ্যাকাউন্টের অ্যাক্সেস যাচাই করা যায়নি';

  @override
  String authRegistrationErrorSemantics(String message) {
    return 'নিবন্ধনে সমস্যা: $message';
  }

  @override
  String get authRegistrationFailed =>
      'নিবন্ধন সম্পন্ন করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get authResendVerification => 'যাচাইকরণ ইমেইল আবার পাঠান';

  @override
  String get authResetBody =>
      'Firebase অ্যাকাউন্টের ইমেইলে একটি নিরাপদ রিসেট লিংক পাঠায়। অল্প সময় পর লিংকটির মেয়াদ শেষ হয়ে যায়।';

  @override
  String get authResetFailed => 'রিসেট ইমেইল পাঠানো যায়নি। আবার চেষ্টা করুন।';

  @override
  String authResetSent(String email) {
    return '$email দিয়ে কোনো অ্যাকাউন্ট থাকলে শিগগিরই একটি রিসেট লিংক আসবে। ইনবক্স ও স্প্যাম ফোল্ডার দেখুন।';
  }

  @override
  String get authResetTitle => 'পাসওয়ার্ড রিসেট করুন';

  @override
  String get authReturnToSignIn => 'সাইন ইনে ফিরে যান';

  @override
  String get authSecureWorkspace => 'সুরক্ষিত কাজের জায়গা';

  @override
  String get authSecuredByFirebase => 'Firebase Authentication দিয়ে সুরক্ষিত';

  @override
  String get authSendResetEmail => 'রিসেট ইমেইল পাঠান';

  @override
  String get authSendingVerification => 'যাচাইকরণ ইমেইল পাঠানো হচ্ছে…';

  @override
  String get authSessionErrorMessage =>
      'WholesaleMate আপনার সাইন ইনের অবস্থা নিরাপদে যাচাই করতে পারেনি। সাইন আউট করে আবার সাইন ইন করার চেষ্টা করুন।';

  @override
  String get authSessionErrorTitle => 'আপনার সেশন যাচাই করা যায়নি';

  @override
  String get authShowConfirmation => 'আবার লেখা পাসওয়ার্ড দেখান';

  @override
  String get authShowPassword => 'পাসওয়ার্ড দেখান';

  @override
  String get authSignIn => 'সাইন ইন';

  @override
  String authSignInErrorSemantics(String message) {
    return 'সাইন ইনে সমস্যা: $message';
  }

  @override
  String get authSignInFailed => 'সাইন ইন করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get authSignInSubtitle =>
      'আপনার কন্ট্রোলার বা হোলসেলার অ্যাকাউন্টের সাইন-ইন তথ্য দিন।';

  @override
  String get authSignOutConnectionFailed =>
      'আপনাকে সাইন আউট করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get authSignOutFailed => 'সাইন আউট করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String authSignedInAs(String email) {
    return '$email দিয়ে সাইন ইন করা আছে';
  }

  @override
  String get authSigningInSemantics => 'সাইন ইন হচ্ছে। একটু অপেক্ষা করুন।';

  @override
  String get authSigningOut => 'সাইন আউট হচ্ছে…';

  @override
  String get authSplashSemantics =>
      'WholesaleMate। আপনার কাজের জায়গা প্রস্তুত হচ্ছে।';

  @override
  String get authStarting => 'চালু হচ্ছে…';

  @override
  String get authStartupFailedBody =>
      'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন। সমস্যা থেকে গেলে সাপোর্টে যোগাযোগ করুন।';

  @override
  String get authStartupFailedTitle => 'WholesaleMate চালু করা যায়নি';

  @override
  String get authStrengthGood => 'ভালো';

  @override
  String get authStrengthStrong => 'শক্তিশালী';

  @override
  String get authStrengthWeak => 'দুর্বল';

  @override
  String get authSuspendedMessage =>
      'আপনার কন্ট্রোলার এই অ্যাকাউন্টের অ্যাক্সেস সাময়িকভাবে বন্ধ রেখেছেন। অ্যাকাউন্টটি পর্যালোচনা করে অ্যাক্সেস ফিরিয়ে দিতে তাঁর সাথে যোগাযোগ করুন।';

  @override
  String get authSuspendedTitle => 'অ্যাকাউন্ট স্থগিত';

  @override
  String authTitleAndMessage(String title, String message) {
    return '$title। $message';
  }

  @override
  String get authUseDifferentAccount => 'অন্য অ্যাকাউন্ট ব্যবহার করুন';

  @override
  String get authUsernameOrEmail => 'ইউজারনেম বা ইমেইল';

  @override
  String get authVerificationResendFailed =>
      'যাচাইকরণ ইমেইল আবার পাঠানো যায়নি। আবার চেষ্টা করুন।';

  @override
  String get authVerificationResent =>
      'নতুন একটি যাচাইকরণ ইমেইল পাঠানো হয়েছে।';

  @override
  String get authVerifiedCompleting =>
      'ইমেইল যাচাই হয়েছে। আপনার অ্যাকাউন্ট তৈরি হচ্ছে…';

  @override
  String get authVerifiedFinishRegistration => 'যাচাই করেছি — চালিয়ে যান';

  @override
  String get authVerifiedMyEmail => 'আমার ইমেইল যাচাই করেছি';

  @override
  String get authVerifiedRefreshing =>
      'ইমেইল যাচাই হয়েছে। আপনার অ্যাক্সেস হালনাগাদ করা হচ্ছে…';

  @override
  String authVerifyBody(String email) {
    return 'Firebase আপনার $email ঠিকানায় একটি যাচাইকরণ লিংক পাঠিয়েছে। লিংকটি খুলুন, তারপর চালিয়ে যেতে এখানে ফিরে আসুন।';
  }

  @override
  String get authVerifyBodyNoEmail =>
      'Firebase আপনার ইমেইল ঠিকানায় একটি যাচাইকরণ লিংক পাঠিয়েছে। লিংকটি খুলুন, তারপর আমন্ত্রণ নিরাপদে সম্পন্ন করতে এখানে ফিরে আসুন।';

  @override
  String get authVerifyCheckFailed =>
      'যাচাই হয়েছে কিনা দেখা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get authVerifyTitle => 'আপনার ইমেইল যাচাই করুন';

  @override
  String get authYourName => 'আপনার নাম';

  @override
  String get calcAdd => 'যোগ';

  @override
  String get calcBackspace => 'শেষ অঙ্ক মুছুন';

  @override
  String get calcClear => 'মুছুন';

  @override
  String get calcClearCalculation => 'হিসাব মুছুন';

  @override
  String get calcCopyResult => 'ফলাফল কপি করুন';

  @override
  String get calcCurrentAmount => 'বর্তমান পরিমাণ';

  @override
  String get calcDecimalPoint => 'দশমিক বিন্দু';

  @override
  String get calcDivide => 'ভাগ';

  @override
  String get calcDivideByZero => 'শূন্য দিয়ে ভাগ করা যায় না';

  @override
  String get calcEquals => 'ফলাফল বের করুন';

  @override
  String get calcError => 'হিসাবে ভুল';

  @override
  String get calcHistoryEmptyMessage =>
      'এই সেশনে শেষ করা হিসাবগুলো এখানে থাকবে।';

  @override
  String get calcHistoryEmptyTitle => 'এখনো কোনো হিসাব নেই';

  @override
  String calcHistorySavedCount(String count) {
    return 'এই সেশনে $countটি সংরক্ষিত';
  }

  @override
  String get calcHistorySessionOnly => 'শুধু এই সেশনের জন্য সংরক্ষিত';

  @override
  String get calcHistoryTitle => 'সাম্প্রতিক হিসাব';

  @override
  String get calcMultiply => 'গুণ';

  @override
  String get calcPercent => 'শতাংশ';

  @override
  String calcResultCopied(String amount) {
    return '$amount কপি হয়েছে। পরিমাণের ঘরে পেস্ট করুন।';
  }

  @override
  String get calcSubtitle => 'খাতা ছেড়ে না গিয়েই দ্রুত যোগফল';

  @override
  String get calcSubtract => 'বিয়োগ';

  @override
  String get calcTapToReuse => 'আবার ব্যবহার করতে কোনো ফলাফলে ট্যাপ করুন';

  @override
  String get calcTitle => 'হিসাবের ক্যালকুলেটর';

  @override
  String get calcToggleSign => 'ধনাত্মক বা ঋণাত্মক করুন';

  @override
  String get calcTooLarge => 'ফলাফল অনেক বড়';

  @override
  String calcUseHistory(String expression, String result) {
    return '$expression আবার ব্যবহার করুন, ফলাফল $result';
  }

  @override
  String get commonAdvance => 'অগ্রিম';

  @override
  String get commonCancel => 'বাতিল';

  @override
  String get commonClose => 'বন্ধ করুন';

  @override
  String get commonCollected => 'আদায়';

  @override
  String get commonDue => 'বাকি';

  @override
  String get commonEdit => 'সম্পাদনা';

  @override
  String get commonOff => 'বন্ধ';

  @override
  String get commonOn => 'চালু';

  @override
  String get commonPayment => 'জমা';

  @override
  String get commonPayments => 'জমা';

  @override
  String get commonSale => 'বিক্রি';

  @override
  String get commonSales => 'বিক্রি';

  @override
  String get commonSettled => 'পরিশোধিত';

  @override
  String get commonSignOut => 'সাইন আউট';

  @override
  String get commonToday => 'আজ';

  @override
  String get commonTryAgain => 'আবার চেষ্টা করুন';

  @override
  String get commonYesterday => 'গতকাল';

  @override
  String controllerAccountCountPill(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countStringটি অ্যাকাউন্ট',
    );
    return '$_temp0';
  }

  @override
  String controllerAccountsMatch(int shown, int total) {
    final intl.NumberFormat shownNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String shownString = shownNumberFormat.format(shown);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalStringটির মধ্যে $shownStringটি অ্যাকাউন্ট মিলেছে।';
  }

  @override
  String get controllerAccountsSubtitle =>
      'সব হোলসেলার অ্যাকাউন্ট খুঁজুন, দেখুন ও পরিচালনা করুন।';

  @override
  String get controllerActivate => 'সক্রিয় করুন';

  @override
  String get controllerActivateAccount => 'অ্যাকাউন্ট সক্রিয় করুন';

  @override
  String controllerActivateWholesalerMessage(String name) {
    return '$name সঙ্গে সঙ্গে তাদের ড্যাশবোর্ড ও ব্যবসার তথ্য আবার ব্যবহার করতে পারবে।';
  }

  @override
  String get controllerActivateWholesalerTitle => 'হোলসেলার সক্রিয় করবেন?';

  @override
  String get controllerActiveAccounts => 'সক্রিয় অ্যাকাউন্ট';

  @override
  String controllerActiveOfTotal(int active, int total) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalStringটির মধ্যে $activeStringটি সক্রিয়';
  }

  @override
  String get controllerAllReviewed => 'সব অ্যাকাউন্ট দেখা হয়েছে';

  @override
  String get controllerAppLock => 'অ্যাপ লক';

  @override
  String get controllerApproveStore => 'স্টোর অনুমোদন করুন';

  @override
  String get controllerApproveStoreMessage =>
      'স্টোরটি সঙ্গে সঙ্গে চালু হবে, আর হোলসেলার এর নিজস্ব খাতায় বিক্রি, জমা ও গ্রাহক লিখতে পারবেন।';

  @override
  String controllerApproveStoreTitle(String store) {
    return '$store অনুমোদন করবেন?';
  }

  @override
  String controllerAwaitingApprovalPill(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি অনুমোদনের অপেক্ষায়';
  }

  @override
  String get controllerBusinessName => 'ব্যবসার নাম';

  @override
  String get controllerCancelInvite => 'আমন্ত্রণ বাতিল করুন';

  @override
  String controllerCancelInviteMessage(String email) {
    return '$email আর নিবন্ধন করতে পারবে না। পরে একই ইমেইলে নতুন আমন্ত্রণ তৈরি করতে পারবেন।';
  }

  @override
  String get controllerCancelInviteTitle => 'আমন্ত্রণ বাতিল করবেন?';

  @override
  String get controllerCombinedDue => 'সব মিলিয়ে মোট বাকি';

  @override
  String get controllerCombinedDueTap => 'সব স্টোরের হিসাব করতে ট্যাপ করুন';

  @override
  String get controllerCreateInvite => 'আমন্ত্রণ তৈরি করুন';

  @override
  String controllerCustomersAcrossStores(int customers, int stores) {
    final intl.NumberFormat customersNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String customersString = customersNumberFormat.format(customers);
    final intl.NumberFormat storesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String storesString = storesNumberFormat.format(stores);

    return '$storesStringটি স্টোরে $customersString জন সক্রিয় খুচরা গ্রাহক';
  }

  @override
  String get controllerEditDialogTitle => 'হোলসেলারের প্রোফাইল সম্পাদনা';

  @override
  String get controllerEditProfile => 'প্রোফাইল সম্পাদনা';

  @override
  String get controllerEmail => 'ইমেইল';

  @override
  String get controllerEmailLockedHelper =>
      'ফ্রি প্ল্যানে সাইন-ইন ইমেইল বদলানো যায় না।';

  @override
  String controllerFieldRequired(String field) {
    return '$field দিতে হবে।';
  }

  @override
  String controllerFieldTooLong(String field, int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    return '$field সর্বোচ্চ $maxString অক্ষরের হতে পারবে।';
  }

  @override
  String get controllerFiguresFailed => 'হিসাব আনা যায়নি।';

  @override
  String get controllerFiguresLoad => 'গ্রাহক, বিক্রি ও বাকি দেখুন';

  @override
  String get controllerFiguresLoading => 'হিসাব করা হচ্ছে…';

  @override
  String get controllerFiguresRefresh => 'হিসাব হালনাগাদ করুন';

  @override
  String get controllerFilterAll => 'সব';

  @override
  String get controllerHeroSubtitle =>
      'এক জায়গা থেকে প্রবেশ অনুমোদন করুন, খাতার সর্বশেষ অবস্থা দেখুন এবং সব হোলসেলার পরিচালনা করুন।';

  @override
  String get controllerHeroTitle => 'সিস্টেম কন্ট্রোলার';

  @override
  String controllerInactiveCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি নিষ্ক্রিয়';
  }

  @override
  String get controllerInvalidEmail => 'সঠিক ইমেইল ঠিকানা লিখুন।';

  @override
  String get controllerInviteCancelled => 'আমন্ত্রণ বাতিল হয়েছে।';

  @override
  String controllerInviteCreated(String email) {
    return '$email-এর জন্য আমন্ত্রণ তৈরি হয়েছে। তাঁকে অ্যাপ খুলে \"হোলসেলার আমন্ত্রণ সম্পন্ন করুন\" বেছে নিতে বলুন, তারপর সেই ইমেইলটি যাচাই করতে বলুন।';
  }

  @override
  String get controllerInviteDialogTitle => 'হোলসেলারকে আমন্ত্রণ জানান';

  @override
  String get controllerInviteTip =>
      'অস্থায়ী পাসওয়ার্ডের দরকার নেই। হোলসেলার এই ইমেইল দিয়ে নিজের পাসওয়ার্ড তৈরি করবেন, তারপর আপনার অনুমোদনের অপেক্ষা করবেন।';

  @override
  String get controllerInviteWholesaler => 'হোলসেলারকে আমন্ত্রণ';

  @override
  String controllerInvitedOn(String date) {
    return 'আমন্ত্রিত $date • নিবন্ধনের অপেক্ষায়';
  }

  @override
  String controllerJoinedOn(String date) {
    return 'যোগ দিয়েছেন $date';
  }

  @override
  String get controllerKeepInvite => 'আমন্ত্রণ রাখুন';

  @override
  String get controllerKeepPending => 'অপেক্ষমাণ রাখুন';

  @override
  String get controllerLoginEmail => 'সাইন-ইন ইমেইল';

  @override
  String get controllerLoginEmailHelper =>
      'হোলসেলারকে ঠিক এই ইমেইল ঠিকানা দিয়েই নিবন্ধন করতে হবে।';

  @override
  String controllerManageBusiness(String name) {
    return '$name পরিচালনা করুন';
  }

  @override
  String get controllerMetricDue => 'মোট বাকি';

  @override
  String get controllerMetricRetailCustomers => 'খুচরা গ্রাহক';

  @override
  String get controllerMetricSales => 'মোট বিক্রি';

  @override
  String get controllerMetricStores => 'স্টোর';

  @override
  String get controllerMetricTransactions => 'লেনদেন';

  @override
  String get controllerNoAccountsMessage =>
      'ইমেইলে একজন হোলসেলারকে আমন্ত্রণ জানান। তিনি নিজের পাসওয়ার্ড তৈরি করে ইমেইল যাচাই করবেন, তারপর আপনি এখানে অ্যাকাউন্টটি সক্রিয় করবেন।';

  @override
  String get controllerNoAccountsTitle => 'এখনো কোনো হোলসেলার অ্যাকাউন্ট নেই';

  @override
  String get controllerNoMatchesMessage =>
      'অন্য কিছু লিখে খুঁজুন বা অন্য স্ট্যাটাস বেছে নিন।';

  @override
  String get controllerNoMatchesTitle => 'মিলে যাওয়া কোনো অ্যাকাউন্ট নেই';

  @override
  String get controllerNoStoreYet => 'এখনো কোনো স্টোর নেই।';

  @override
  String get controllerNotRegisteredYet => 'এখনো নিবন্ধিত হয়নি';

  @override
  String controllerNowActive(String name) {
    return '$name এখন সক্রিয়।';
  }

  @override
  String controllerNowSuspended(String name) {
    return '$name এখন স্থগিত।';
  }

  @override
  String get controllerOwnerName => 'মালিকের নাম';

  @override
  String controllerPersonInCharge(String name) {
    return 'দায়িত্বপ্রাপ্ত: $name';
  }

  @override
  String get controllerPhoneLength =>
      '7 থেকে 32 অক্ষরের মধ্যে ফোন নম্বর লিখুন।';

  @override
  String get controllerPhoneNumber => 'ফোন নম্বর';

  @override
  String controllerProfileUpdated(String name) {
    return '$name আপডেট হয়েছে।';
  }

  @override
  String get controllerReactivate => 'আবার সক্রিয় করুন';

  @override
  String controllerReactivateStoreMessage(String store) {
    return '$store আবার বিক্রি ও জমা লিখতে পারবে।';
  }

  @override
  String get controllerReactivateStoreTitle => 'স্টোর আবার সক্রিয় করবেন?';

  @override
  String get controllerReasonHint => 'একই স্টোর আগে থেকেই আছে';

  @override
  String get controllerReasonLabel => 'কারণ (ঐচ্ছিক)';

  @override
  String get controllerRegisteredWholesalers => 'নিবন্ধিত হোলসেলার';

  @override
  String get controllerReject => 'প্রত্যাখ্যান করুন';

  @override
  String get controllerRejectMessage =>
      'হোলসেলারের আগের স্টোরগুলো থাকবে। তিনি তথ্য ঠিক করে আবার আবেদন করতে পারবেন।';

  @override
  String get controllerRejectRequest => 'অনুরোধ প্রত্যাখ্যান করুন';

  @override
  String controllerRejectTitle(String store) {
    return '$store প্রত্যাখ্যান করবেন?';
  }

  @override
  String controllerRequestedBy(String name) {
    return 'অনুরোধ করেছেন: $name';
  }

  @override
  String get controllerResetConfirm => 'রিসেট ইমেইল পাঠান';

  @override
  String controllerResetMessage(String email) {
    return 'Firebase $email ঠিকানায় একটি নিরাপদ রিসেট লিংক পাঠাবে। নতুন পাসওয়ার্ড আপনি দেখতে বা ঠিক করে দিতে পারবেন না।';
  }

  @override
  String controllerResetSent(String email) {
    return '$email ঠিকানায় পাসওয়ার্ড রিসেট ইমেইল পাঠানো হয়েছে।';
  }

  @override
  String get controllerResetTitle => 'পাসওয়ার্ড রিসেট ইমেইল পাঠাবেন?';

  @override
  String get controllerSaveChanges => 'পরিবর্তন সংরক্ষণ করুন';

  @override
  String get controllerSearchLong => 'ব্যবসা, মালিক, ইমেইল বা ফোন দিয়ে খুঁজুন';

  @override
  String get controllerSearchShort => 'হোলসেলার খুঁজুন';

  @override
  String get controllerSendFirstInvite => 'প্রথম আমন্ত্রণ পাঠান';

  @override
  String get controllerSendPasswordReset => 'পাসওয়ার্ড রিসেট পাঠান';

  @override
  String get controllerSignOutFailed =>
      'সাইন আউট করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get controllerSignOutMessage =>
      'আবার সাইন ইন করতে আপনার কন্ট্রোলার সাইন-ইন তথ্য লাগবে।';

  @override
  String get controllerSignOutTitle => 'কন্ট্রোল সেন্টার থেকে সাইন আউট করবেন?';

  @override
  String get controllerStatusActive => 'সক্রিয়';

  @override
  String get controllerStatusPending => 'অপেক্ষমাণ';

  @override
  String get controllerStatusSuspended => 'স্থগিত';

  @override
  String controllerStoreOpened(String store) {
    return '$store এখন চালু।';
  }

  @override
  String controllerStoreRejected(String store) {
    return '$store প্রত্যাখ্যান করা হয়েছে।';
  }

  @override
  String get controllerStoreRequestsSubtitle =>
      'যেসব হোলসেলার আরেকটি স্টোর খোলার অপেক্ষায় আছেন।';

  @override
  String get controllerStoreRequestsTitle => 'স্টোরের অনুরোধ';

  @override
  String get controllerStoresHeading => 'স্টোরসমূহ';

  @override
  String get controllerSuspend => 'স্থগিত করুন';

  @override
  String get controllerSuspendAccount => 'অ্যাকাউন্ট স্থগিত করুন';

  @override
  String get controllerSuspendStore => 'স্টোর স্থগিত করুন';

  @override
  String controllerSuspendStoreMessage(String store) {
    return '$store শুধু দেখা যাবে। এর খাতা ও বাকি হোলসেলার দেখতে পাবেন, কিন্তু নতুন কিছু লেখা যাবে না। তাঁর অন্য স্টোরগুলোতে কোনো প্রভাব পড়বে না।';
  }

  @override
  String get controllerSuspendStoreTitle => 'স্টোর স্থগিত করবেন?';

  @override
  String controllerSuspendWholesalerMessage(String name) {
    return 'আপনি অ্যাকাউন্টটি আবার সক্রিয় না করা পর্যন্ত $name ব্যবসার কোনো তথ্য দেখতে পারবে না। কিছুই মুছে যাবে না।';
  }

  @override
  String get controllerSuspendWholesalerTitle => 'হোলসেলার স্থগিত করবেন?';

  @override
  String get controllerTitle => 'কন্ট্রোল সেন্টার';

  @override
  String get controllerUnknownWholesaler => 'অজানা হোলসেলার';

  @override
  String controllerWaitingActivation(String name) {
    return '$name সক্রিয় হওয়ার অপেক্ষায় আছে।';
  }

  @override
  String controllerWaitingApproval(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি অনুমোদনের অপেক্ষায়';
  }

  @override
  String get controllerWaitingInvitations => 'অপেক্ষমাণ আমন্ত্রণ';

  @override
  String get controllerWaitingInvitationsSubtitle =>
      'যেসব নিবন্ধন লিংক এখনো সম্পন্ন হয়নি।';

  @override
  String get controllerWaitingRegistration => 'নিবন্ধনের অপেক্ষায়';

  @override
  String get controllerWholesalerAccounts => 'হোলসেলার অ্যাকাউন্ট';

  @override
  String get controllerWorkspacePill => 'কন্ট্রোলার ওয়ার্কস্পেস';

  @override
  String designAgeBandSemantics(String band, String amount, String customers) {
    return '$band: $customers-এর কাছে $amount';
  }

  @override
  String get designAgeOver90 => '৯০ দিনের বেশি';

  @override
  String get designAgeUndated => 'কাগজের খাতা থেকে';

  @override
  String get designAgeUpTo30 => '০–৩০ দিন';

  @override
  String get designAgeUpTo60 => '৩১–৬০ দিন';

  @override
  String get designAgeUpTo90 => '৬১–৯০ দিন';

  @override
  String designAgeingBarSemantics(String summary) {
    return 'বাকির বয়স: $summary';
  }

  @override
  String get designAgeingSubtitle =>
      'প্রত্যেক গ্রাহক শেষ কবে টাকা দিয়েছেন। ভাগে চাপ দিলে তাঁদের তালিকা দেখাবে।';

  @override
  String get designAgeingTitle => 'বাকির বয়স';

  @override
  String get designAllTimeSubtitle => 'এই ভিউয়ের সব এন্ট্রি';

  @override
  String get designAllTimeTitle => 'খাতা খোলার পর থেকে';

  @override
  String designDueScope(String scope) {
    return 'মোট বাকি · $scope';
  }

  @override
  String designEntriesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি এন্ট্রি';
  }

  @override
  String get designOpenReports => 'রিপোর্ট';

  @override
  String get designQuickActions => 'দ্রুত কাজ';

  @override
  String get designRemind => 'তাগাদা';

  @override
  String get designSeeDues => 'কার কাছে বাকি দেখুন';

  @override
  String designWeekSemantics(String sales, String collected) {
    return 'গত ৭ দিন: বিক্রি $sales, আদায় $collected';
  }

  @override
  String get designWeekSubtitle => 'দিনভিত্তিক বিক্রি ও আদায়';

  @override
  String get dialogAddCustomer => 'গ্রাহক যোগ করুন';

  @override
  String get dialogAddCustomerSubtitle =>
      'শুধু * চিহ্নিত ঘরগুলো পূরণ করা আবশ্যক।';

  @override
  String get dialogAddPayment => 'জমা যোগ করুন';

  @override
  String get dialogAddSale => 'বিক্রি যোগ করুন';

  @override
  String dialogAdvanceAmount(String amount) {
    return 'অগ্রিম $amount';
  }

  @override
  String get dialogAdvancePaid => 'অগ্রিম দেওয়া আছে';

  @override
  String get dialogAmount => 'পরিমাণ';

  @override
  String get dialogAmountAboveZero => 'শূন্যের বেশি পরিমাণ দিন।';

  @override
  String get dialogAmountTooLarge => 'পরিমাণটি অনেক বেশি মনে হচ্ছে।';

  @override
  String get dialogBangladeshMobileLength =>
      'বাংলাদেশি মোবাইল নম্বরে ১১টি অঙ্ক থাকে, যেমন ০১৭১২৩৪৫৬৭৮।';

  @override
  String get dialogBkashNumber => 'bKash নম্বর';

  @override
  String get dialogBusinessLocation => 'ব্যবসার ঠিকানা';

  @override
  String get dialogCall => 'কল করুন';

  @override
  String get dialogCallCustomer => 'গ্রাহককে কল করুন';

  @override
  String get dialogChangeEntryDate => 'লেনদেনের তারিখ বদলান';

  @override
  String get dialogChooseStore => 'অন্তত একটি স্টোর বেছে নিন।';

  @override
  String get dialogChooseStoreForCustomer =>
      'এই গ্রাহকের জন্য অন্তত একটি স্টোর বেছে নিন।';

  @override
  String get dialogCloseDialog => 'ডায়ালগ বন্ধ করুন';

  @override
  String dialogCurrentDue(String amount) {
    return 'বর্তমান বাকি $amount';
  }

  @override
  String get dialogCustomerActions => 'গ্রাহকের অপশন';

  @override
  String get dialogCustomerDetailsSection => 'দোকানের তথ্য';

  @override
  String get dialogCustomerDetailsSubtitle =>
      'গ্রাহকের পরিচয়, ঠিকানা ও প্রধান যোগাযোগ।';

  @override
  String get dialogCustomerOrShop => 'গ্রাহক / দোকান';

  @override
  String get dialogDescription => 'বিবরণ';

  @override
  String get dialogDescriptionAndDate => 'বিবরণ ও তারিখ';

  @override
  String get dialogDescriptionAndDateSubtitle =>
      'পরিষ্কার বিবরণ দিন এবং কবে হয়েছে তা মিলিয়ে নিন।';

  @override
  String get dialogDifferentBkashNumber => 'অন্য bKash নম্বর';

  @override
  String get dialogDifferentWhatsappNumber => 'অন্য WhatsApp নম্বর';

  @override
  String get dialogDiscardChanges => 'বাদ দিন';

  @override
  String get dialogDiscardChangesMessage => 'এই ফর্মে যা লিখেছেন তা মুছে যাবে।';

  @override
  String get dialogDiscardChangesTitle => 'পরিবর্তন বাদ দেবেন?';

  @override
  String dialogDueAmount(String amount) {
    return 'বাকি $amount';
  }

  @override
  String get dialogEditCustomer => 'গ্রাহক সম্পাদনা';

  @override
  String get dialogEditCustomerSubtitle =>
      'গ্রাহকের তথ্য হালনাগাদ করুন। খাতার ইতিহাস অপরিবর্তিত থাকবে।';

  @override
  String get dialogEditEntry => 'লেনদেন সম্পাদনা';

  @override
  String dialogEditEntrySubtitle(String store) {
    return '$store-এর এই লেনদেনটি ঠিক করুন। মোট হিসাব ও ব্যালেন্স নিজে থেকেই হালনাগাদ হবে।';
  }

  @override
  String get dialogEditPayment => 'জমা সম্পাদনা';

  @override
  String get dialogEditSale => 'বিক্রি সম্পাদনা';

  @override
  String get dialogEntryActions => 'লেনদেনের অপশন';

  @override
  String get dialogEntryDate => 'লেনদেনের তারিখ';

  @override
  String dialogEntryDateSemantics(String date, String day) {
    return 'লেনদেনের তারিখ, $date, $day। তারিখ বদলান।';
  }

  @override
  String get dialogEntryDetails => 'লেনদেনের তথ্য';

  @override
  String get dialogEntryDetailsSubtitle =>
      'লেনদেনের ধরন, গ্রাহক ও পরিমাণ বেছে নিন।';

  @override
  String get dialogEntryType => 'লেনদেনের ধরন';

  @override
  String dialogFieldRequired(String field) {
    return '$field আবশ্যক।';
  }

  @override
  String dialogFieldTooLong(String field, int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    return '$field $maxString অক্ষরের মধ্যে হতে হবে।';
  }

  @override
  String get dialogFixHighlightedFields => 'চিহ্নিত ঘরগুলো ঠিক করুন।';

  @override
  String get dialogFullySettled => 'সম্পূর্ণ পরিশোধিত';

  @override
  String dialogInactiveCustomer(String name) {
    return '$name (নিষ্ক্রিয়)';
  }

  @override
  String get dialogInvalidAmount => 'সঠিক পরিমাণ দিন।';

  @override
  String get dialogInvalidMobileNumber => 'সঠিক মোবাইল নম্বর দিন।';

  @override
  String get dialogKeepEditing => 'লিখতে থাকুন';

  @override
  String get dialogLedgerReadOnly =>
      'এই খাতায় এখন নতুন লেনদেন যোগ করা যাবে না।';

  @override
  String get dialogLegacyPaymentMethodHelper =>
      'অন্যটি বেছে না নিলে আগে সংরক্ষিত মাধ্যমটিই থাকবে।';

  @override
  String get dialogMobile => 'মোবাইল';

  @override
  String get dialogMobileNumber => 'মোবাইল নম্বর';

  @override
  String get dialogMobileNumberHint =>
      '০১৭১২৩৪৫৬৭৮-এর মতো একটি মোবাইল নম্বর দিন।';

  @override
  String get dialogNidOptional =>
      'জাতীয় পরিচয়পত্র নম্বর বা অন্য পরিচয় (ঐচ্ছিক)';

  @override
  String get dialogNoTransactionsMessage =>
      'এই দোকানের বিক্রি ও জমা চলতি ব্যালেন্সসহ এখানে দেখা যাবে।';

  @override
  String get dialogNoTransactionsTitle => 'এখনো কোনো লেনদেন নেই';

  @override
  String get dialogNotesOptional => 'অতিরিক্ত নোট (ঐচ্ছিক)';

  @override
  String get dialogNumberTooLong => 'নম্বরটি অনেক বড়।';

  @override
  String get dialogOpeningDue => 'আগের বাকি';

  @override
  String dialogOpeningDueAt(String store) {
    return '$store-এ আগের বাকি';
  }

  @override
  String dialogOpeningDueEditHelper(String store) {
    return 'এটি বদলালে শুধু $store-এর ব্যালেন্স বদলাবে।';
  }

  @override
  String dialogOpeningDueNewHelper(String store) {
    return 'WholesaleMate ব্যবহারের আগের বাকি। শুধু $store-এর জন্য প্রযোজ্য।';
  }

  @override
  String dialogOpeningDueSuspendedHelper(String store) {
    return '$store স্থগিত, তাই এই ব্যালেন্স বদলানো যাবে না।';
  }

  @override
  String get dialogOtherInformation => 'অন্যান্য তথ্য';

  @override
  String get dialogOtherInformationSubtitle =>
      'আগের বাকি ও ঐচ্ছিক পরিচয়ের তথ্য।';

  @override
  String get dialogOutstandingDue => 'মোট বাকি';

  @override
  String get dialogOwnerName => 'মালিকের নাম';

  @override
  String get dialogPayFullDue => 'পুরো বাকি আদায়';

  @override
  String get dialogPaymentContacts => 'জমার নম্বর';

  @override
  String get dialogPaymentContactsSubtitle =>
      'জমা ও তাগাদার জন্য ঐচ্ছিক নম্বর।';

  @override
  String get dialogPaymentMethod => 'জমার মাধ্যম';

  @override
  String get dialogPaymentMethodBankTransfer => 'ব্যাংক ট্রান্সফার';

  @override
  String get dialogPaymentMethodCash => 'নগদ';

  @override
  String get dialogPaymentMethodCheque => 'চেক';

  @override
  String get dialogPaymentMethodOther => 'অন্যান্য';

  @override
  String get dialogPaymentReceived => 'জমা পাওয়া গেছে';

  @override
  String get dialogPersonInCharge => 'দায়িত্বপ্রাপ্ত ব্যক্তি';

  @override
  String get dialogPhoneTooManyDigits =>
      'অঙ্ক বেশি হয়ে গেছে। নম্বরটি আবার দেখে নিন।';

  @override
  String dialogPickStoreMessage(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'এই গ্রাহক আপনার $countStringটি স্টোর থেকে কেনেন। প্রতিটি স্টোরের খাতা আলাদা।';
  }

  @override
  String get dialogProductDescription => 'পণ্যের বিবরণ';

  @override
  String get dialogProductDescriptionHint => 'উদাহরণ: RFL মগ × ২০';

  @override
  String get dialogQuickAdd => 'দ্রুত যোগ';

  @override
  String get dialogRecordPayment => 'জমা লিখুন';

  @override
  String dialogRecordPaymentSubtitle(String store) {
    return '$store-এর ব্যালেন্স থেকে এই পরিমাণ কমবে।';
  }

  @override
  String get dialogRecordPaymentTitle => 'নতুন জমা';

  @override
  String get dialogRecordSale => 'বিক্রি লিখুন';

  @override
  String dialogRecordSaleSubtitle(String store) {
    return '$store-এর ব্যালেন্সে এই পরিমাণ যোগ হবে।';
  }

  @override
  String get dialogRecordSaleTitle => 'নতুন বিক্রি';

  @override
  String get dialogSaleDefaultDescription => 'মাল বিক্রি';

  @override
  String get dialogSameAsPrimaryNumber => 'প্রধান মোবাইল নম্বরই';

  @override
  String get dialogSaveChanges => 'পরিবর্তন সংরক্ষণ করুন';

  @override
  String get dialogSelectCustomer => 'একজন গ্রাহক বেছে নিন।';

  @override
  String get dialogSelectShop => 'গ্রাহক বেছে নিন';

  @override
  String get dialogSendReminder => 'তাগাদা পাঠান';

  @override
  String get dialogSendRequest => 'অনুরোধ পাঠান';

  @override
  String get dialogShareStatement => 'হিসাব বিবরণী শেয়ার করুন';

  @override
  String get dialogShopName => 'দোকানের নাম';

  @override
  String get dialogStoreAlreadyCustomer => 'এখানে আগে থেকেই গ্রাহক';

  @override
  String get dialogStoreLocation => 'স্টোরের ঠিকানা';

  @override
  String get dialogStoreMobileNumber => 'স্টোরের মোবাইল নম্বর';

  @override
  String get dialogStoreName => 'স্টোরের নাম';

  @override
  String get dialogStoreNameHint => 'খান গ্লাস';

  @override
  String get dialogStoreNotLinked => 'এখনো যুক্ত হয়নি';

  @override
  String get dialogStoreRemovedEarlier => 'আগে সরানো হয়েছে — ফেরাতে টিক দিন';

  @override
  String get dialogStoreRequestDetails => 'স্টোরের তথ্য';

  @override
  String get dialogStoreRequestDetailsSubtitle =>
      'স্টোর অনুমোদনের জন্য কন্ট্রোলারের যা জানা দরকার।';

  @override
  String get dialogStoreRequestNotes =>
      'কন্ট্রোলারের জানা দরকার এমন কিছু (ঐচ্ছিক)';

  @override
  String get dialogStoreRequestSubtitle =>
      'স্টোর চালুর আগে আপনার কন্ট্রোলার এটি যাচাই করবেন।';

  @override
  String get dialogStoreRequestTitle => 'নতুন স্টোরের অনুরোধ';

  @override
  String dialogStoreRequestUmbrella(String business) {
    return 'এই স্টোরটি $business-এর অধীনে থাকবে, আর এর গ্রাহক, খাতা ও বাকি আলাদা থাকবে।';
  }

  @override
  String get dialogStoreSuspendedPaused =>
      'স্থগিত — নতুন করে যুক্ত করা বন্ধ আছে';

  @override
  String get dialogStoreSuspendedReadOnly => 'স্থগিত • শুধু দেখা যাবে';

  @override
  String get dialogStoresSection => 'স্টোর';

  @override
  String get dialogStoresSectionSubtitle =>
      'এই গ্রাহক আপনার কোন কোন স্টোর থেকে কেনেন? প্রতিটি স্টোরের খাতা, বাকি ও ইতিহাস আলাদা থাকে।';

  @override
  String dialogTextTooLong(int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    return 'এটি $maxString অক্ষরের মধ্যে হতে হবে।';
  }

  @override
  String get dialogTooManyDecimals => 'দশমিকের পরে ২ ঘরের বেশি দেবেন না।';

  @override
  String get dialogTotalReceived => 'মোট জমা';

  @override
  String get dialogTotalSales => 'মোট বিক্রি';

  @override
  String get dialogTransactionHistory => 'লেনদেনের ইতিহাস';

  @override
  String get dialogWhatsappNumber => 'WhatsApp নম্বর';

  @override
  String fmtCrore(String amount) {
    return '$amount কোটি';
  }

  @override
  String fmtDueReminder(String ownerName, String amount, String closing) {
    return 'আসসালামু আলাইকুম $ownerName ভাই,\n\nআপনার কাছে আমার $amount পাওনা আছে। অনুগ্রহ করে পরিশোধের ব্যবস্থা করবেন।\n\n$closing';
  }

  @override
  String fmtLakh(String amount) {
    return '$amount লাখ';
  }

  @override
  String fmtReceipt(
      String ownerName, String body, String balance, String closing) {
    return 'আসসালামু আলাইকুম $ownerName ভাই,\n\n$body\n$balance\n\n$closing';
  }

  @override
  String fmtReceiptBalanceAdvance(String amount) {
    return 'এখন আপনার অগ্রিম জমা $amount।';
  }

  @override
  String fmtReceiptBalanceDue(String amount) {
    return 'এখন আপনার বাকি $amount।';
  }

  @override
  String get fmtReceiptBalanceSettled => 'আপনার হিসাব পরিশোধিত, কোনো বাকি নেই।';

  @override
  String fmtReceiptPayment(String date, String amount) {
    return '$date তারিখে আপনার কাছ থেকে $amount জমা পেয়েছি।';
  }

  @override
  String fmtReceiptPaymentBy(String date, String amount, String method) {
    return '$date তারিখে আপনার কাছ থেকে $amount জমা পেয়েছি ($method)।';
  }

  @override
  String fmtReceiptSale(String date, String amount) {
    return '$date তারিখে আপনার হিসাবে $amount বিক্রি লেখা হয়েছে।';
  }

  @override
  String get fmtReminderThanks => 'ধন্যবাদ।';

  @override
  String fmtReminderThanksSigned(String signature) {
    return 'ধন্যবাদ,\n\n$signature';
  }

  @override
  String get homeAccountMenu => 'অ্যাকাউন্ট মেনু';

  @override
  String get homeAccountingCalculator => 'হিসাবের ক্যালকুলেটর';

  @override
  String homeAccountsNeedCollection(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি সক্রিয় হিসাবে আদায় বাকি';
  }

  @override
  String get homeAccountsNeedingAttention => 'যেসব হিসাবে নজর দেওয়া দরকার';

  @override
  String homeAccountsWithOpenBalance(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি হিসাবে বাকি আছে';
  }

  @override
  String homeAcrossStores(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি স্টোর মিলিয়ে';
  }

  @override
  String homeActiveCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString জন সক্রিয়';
  }

  @override
  String get homeActiveCustomerBalances => 'সক্রিয় গ্রাহকদের ব্যালেন্স';

  @override
  String homeActiveInactiveCount(int active, int inactive) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat inactiveNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String inactiveString = inactiveNumberFormat.format(inactive);

    return '$activeString জন সক্রিয় • $inactiveString জন নিষ্ক্রিয়';
  }

  @override
  String get homeAdd => 'যোগ করুন';

  @override
  String get homeAddCustomer => 'গ্রাহক যোগ করুন';

  @override
  String get homeAddCustomerFirst => 'লেনদেন লেখার আগে একজন গ্রাহক যোগ করুন।';

  @override
  String get homeAddFirstCustomer => 'প্রথম গ্রাহক যোগ করুন';

  @override
  String get homeAddsToBalance => 'গ্রাহকের ব্যালেন্সে যোগ হয়';

  @override
  String get homeAll => 'সব';

  @override
  String get homeAllBalancesSettled => 'সব সক্রিয় গ্রাহকের হিসাব পরিশোধিত';

  @override
  String get homeAllStores => 'সব স্টোর';

  @override
  String get homeAllStoresSuspendedMessage =>
      'একটি স্টোর আবার সক্রিয় করতে আপনার কন্ট্রোলারের সাথে যোগাযোগ করুন। স্টোর বাছাইয়ের মেনু থেকে স্থগিত স্টোর খুলে এখনো তার খাতা ও বাকি দেখতে পারবেন।';

  @override
  String get homeAllStoresSuspendedTitle => 'সব স্টোর স্থগিত';

  @override
  String get homeAllStoresSuspendedWrite =>
      'আপনার সব স্টোর স্থগিত আছে। কিছু লেখার আগে একটি স্টোর আবার সক্রিয় করতে আপনার কন্ট্রোলারের সাথে যোগাযোগ করুন।';

  @override
  String get homeAllSuspendedSubtitle => 'এখন সব স্টোর স্থগিত আছে';

  @override
  String get homeAnyDate => 'যেকোনো তারিখ';

  @override
  String get homeAppLock => 'অ্যাপ লক';

  @override
  String get homeApplyAgain => 'আবার আবেদন করুন';

  @override
  String homeBalanceLabel(String label) {
    return '$label ব্যালেন্স';
  }

  @override
  String get homeBusinessOverview => 'ব্যবসার সারসংক্ষেপ';

  @override
  String homeBusinessReceivables(String business) {
    return '$business-এর মোট বাকি';
  }

  @override
  String homeCallOwner(String name) {
    return '$name-কে কল করুন';
  }

  @override
  String get homeChangePassword => 'পাসওয়ার্ড পরিবর্তন';

  @override
  String homeChangePasswordMessage(String email) {
    return '$email ঠিকানায় একটি নিরাপদ লিংক পাঠানো হবে। লিংকটি খুলে নতুন পাসওয়ার্ড ঠিক করুন।';
  }

  @override
  String get homeChooseAllHint => 'পুরো গ্রাহক তালিকায় ফিরতে ‘সব’ বেছে নিন।';

  @override
  String get homeChooseStoreFirst => 'আগে বেছে নিন এটি কোন স্টোরের।';

  @override
  String get homeChooseStoreForEntry =>
      'প্রতিটি স্টোরের খাতা আলাদা। এই লেনদেনটি কোন স্টোরের, বেছে নিন।';

  @override
  String get homeChooseWhatToRecord => 'কী লিখতে চান, বেছে নিন।';

  @override
  String get homeClearFilters => 'ফিল্টার মুছুন';

  @override
  String get homeCollect => 'আদায় করুন';

  @override
  String get homeCollectStoreSuspended =>
      'এই স্টোর স্থগিত, তাই জমা লেখা যাবে না';

  @override
  String get homeCombined => 'সম্মিলিত';

  @override
  String get homeCombinedDue => 'সব স্টোরের মোট বাকি';

  @override
  String homeCombinedView(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি সক্রিয় স্টোরের সম্মিলিত হিসাব';
  }

  @override
  String get homeControllerReviewsFirst => 'আগে আপনার কন্ট্রোলার এটি দেখবেন';

  @override
  String get homeCouldNotOpenWhatsApp => 'WhatsApp খোলা যায়নি।';

  @override
  String get homeCouldNotRecordTransaction => 'লেনদেন লেখা যায়নি।';

  @override
  String get homeCouldNotSaveCustomer => 'গ্রাহক সেভ করা যায়নি।';

  @override
  String get homeCouldNotSendStoreRequest => 'স্টোরের অনুরোধ পাঠানো যায়নি।';

  @override
  String get homeCouldNotStartCall => 'কল করা যায়নি।';

  @override
  String get homeCouldNotUndoStatus =>
      'গ্রাহকের অবস্থার পরিবর্তন ফেরানো যায়নি।';

  @override
  String get homeCouldNotUpdateCustomerStatus =>
      'গ্রাহকের অবস্থা আপডেট করা যায়নি।';

  @override
  String get homeCouldNotUpdateEntry => 'লেনদেন আপডেট করা যায়নি।';

  @override
  String get homeCurrentStore => 'বর্তমান স্টোর';

  @override
  String get homeCustomRange => 'নির্দিষ্ট সময়সীমা…';

  @override
  String get homeCustomerActions => 'গ্রাহকের অপশন';

  @override
  String homeCustomerActiveAgain(String shop) {
    return '$shop আবার সক্রিয় হয়েছে।';
  }

  @override
  String homeCustomerAddedToStore(String shop, String store) {
    return '$store স্টোরে $shop যোগ করা হয়েছে।';
  }

  @override
  String homeCustomerAddedToStores(String shop, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি স্টোরে $shop যোগ করা হয়েছে।';
  }

  @override
  String homeCustomerCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString জন গ্রাহক';
  }

  @override
  String homeCustomerMarkedInactive(String shop) {
    return '$shop নিষ্ক্রিয় করা হয়েছে।';
  }

  @override
  String homeCustomerSavedOffline(String shop) {
    return '$shop এই ডিভাইসে সেভ হয়েছে, সংযোগ ফিরলে সিঙ্ক হবে।';
  }

  @override
  String homeCustomerStatusChangedOffline(String shop) {
    return 'শুধু এই ডিভাইসে $shop-এর অবস্থা বদলানো হয়েছে, সংযোগ ফিরলে সিঙ্ক হবে।';
  }

  @override
  String homeCustomerStatusRestored(String shop) {
    return '$shop-এর আগের অবস্থা ফিরিয়ে আনা হয়েছে।';
  }

  @override
  String homeCustomerStatusRestoredOffline(String shop) {
    return '$shop-এর আগের অবস্থা শুধু এই ডিভাইসে ফেরানো হয়েছে, সংযোগ ফিরলে সিঙ্ক হবে।';
  }

  @override
  String homeCustomerUpdated(String shop) {
    return '$shop আপডেট হয়েছে।';
  }

  @override
  String homeCustomerUpdatedOffline(String shop) {
    return '$shop শুধু এই ডিভাইসে আপডেট হয়েছে, সংযোগ ফিরলে সিঙ্ক হবে।';
  }

  @override
  String homeCustomerUpdatedRemoved(String shop, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$shop আপডেট হয়েছে এবং $countStringটি স্টোর থেকে সরানো হয়েছে। সেখানকার আগের লেনদেন রাখা আছে।';
  }

  @override
  String get homeCustomersEmptySubtitle =>
      'যেসব দোকানে বাকিতে মাল দেন, সেগুলো যোগ করুন';

  @override
  String homeCustomersWithOpenBalance(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString জনের কাছে বাকি আছে';
  }

  @override
  String homeDashboardSubtitle(String scope) {
    return '$scope • খাতার লাইভ হিসাব';
  }

  @override
  String homeDashboardSubtitleWithShop(String shop, String scope) {
    return '$shop • $scope • খাতার লাইভ হিসাব';
  }

  @override
  String get homeDeleteAccount => 'অ্যাকাউন্ট মুছুন';

  @override
  String get homeDeletedCustomer => 'মুছে ফেলা গ্রাহক';

  @override
  String get homeDueManagement => 'বাকির হিসাব';

  @override
  String homeDuePausedAtStores(String shop, String stores) {
    return '$shop-এর বাকি আছে $stores স্টোরে, যেখানে এখন তার নামে নতুন লেনদেন নেওয়া হচ্ছে না। জমা লিখতে তাকে আবার ওই স্টোরে যুক্ত করুন, অথবা স্টোরটি আবার সক্রিয় হওয়া পর্যন্ত অপেক্ষা করুন।';
  }

  @override
  String homeDueSharePercent(String percent) {
    return 'মোট বাকির $percent%';
  }

  @override
  String homeDueShareSemantics(String percent) {
    return 'মোট বাকির $percent শতাংশ';
  }

  @override
  String homeDueShownSummary(String amount, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$amount দেখানো হচ্ছে • $countStringটি হিসাবে বাকি আছে';
  }

  @override
  String get homeDuesEmptyAllSettled =>
      'সব গ্রাহকের হিসাব পরিশোধিত। বাকিতে বিক্রি লিখলে ব্যালেন্স আপনা-আপনি এখানে দেখা যাবে।';

  @override
  String get homeDuesEmptyInactiveHint =>
      'সক্রিয় গ্রাহকদের হিসাব পরিশোধিত। পুরোনো ব্যালেন্স দেখতে উপরের ‘নিষ্ক্রিয়দেরও দেখান’ বেছে নিন।';

  @override
  String get homeDuesEmptyNoCustomers =>
      'বাকির হিসাব রাখতে গ্রাহক যোগ করুন এবং বিক্রি লিখুন।';

  @override
  String get homeDuesSubtitle => 'সক্রিয় গ্রাহকদের ব্যালেন্স ও তাগাদা';

  @override
  String get homeDuesSubtitleAll => 'সক্রিয় ও নিষ্ক্রিয় গ্রাহকদের ব্যালেন্স';

  @override
  String get homeEditCustomer => 'গ্রাহকের তথ্য সম্পাদনা';

  @override
  String homeEntryCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি লেনদেন';
  }

  @override
  String get homeEntrySavedOffline =>
      'লেনদেনটি শুধু এই ডিভাইসে সেভ হয়েছে। সংযোগ ফিরলে সার্ভারে সিঙ্ক হবে।';

  @override
  String get homeEntryStoreUnavailable =>
      'এই লেনদেনটি যে স্টোরের, সেটি আর পাওয়া যাচ্ছে না।';

  @override
  String get homeEntryUpdated =>
      'লেনদেন আপডেট হয়েছে। সব ব্যালেন্স আবার হিসাব করা হয়েছে।';

  @override
  String get homeEntryUpdatedOffline =>
      'লেনদেনটি শুধু এই ডিভাইসে আপডেট হয়েছে। সংযোগ ফিরলে সার্ভারে সিঙ্ক হবে।';

  @override
  String get homeEveryoneSettled => 'সব গ্রাহকের হিসাব পরিশোধিত।';

  @override
  String get homeExportCustomersCsv =>
      'গ্রাহক তালিকা CSV হিসেবে এক্সপোর্ট করুন';

  @override
  String get homeExportEntriesCsv => 'লেনদেন CSV হিসেবে এক্সপোর্ট করুন';

  @override
  String get homeFallbackStoreName => 'নির্বাচিত';

  @override
  String homeFilterActive(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'সক্রিয় ($countString)';
  }

  @override
  String homeFilterAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'সব ($countString)';
  }

  @override
  String homeFilterInactive(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'নিষ্ক্রিয় ($countString)';
  }

  @override
  String get homeFiltered => 'ফিল্টার করা';

  @override
  String homeGreetingAfternoon(String name) {
    return 'শুভ দুপুর, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'শুভ সন্ধ্যা, $name';
  }

  @override
  String homeGreetingMorning(String name) {
    return 'সুপ্রভাত, $name';
  }

  @override
  String homeHeldAdvance(String amount) {
    return '$amount অগ্রিম';
  }

  @override
  String homeHeldBoth(String due, String advance) {
    return '$due ও $advance';
  }

  @override
  String homeHeldDue(String amount) {
    return '$amount বাকি';
  }

  @override
  String get homeHighestDues => 'সবচেয়ে বেশি বাকি';

  @override
  String get homeInactive => 'নিষ্ক্রিয়';

  @override
  String homeIncludeInactive(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'নিষ্ক্রিয়দেরও দেখান ($countString)';
  }

  @override
  String homeLastPaid(String date) {
    return 'শেষ জমা $date';
  }

  @override
  String homeLastPaidWithAge(String date, String days) {
    return 'শেষ জমা $date · $days দিন আগে';
  }

  @override
  String get homeLatestActivity => 'খাতার সর্বশেষ কার্যকলাপ';

  @override
  String get homeLedgerAction => 'খাতা';

  @override
  String get homeLedgerCustomerInactive =>
      'এই গ্রাহক নিষ্ক্রিয়। লেনদেন যোগ করার আগে গ্রাহক পাতা থেকে তাকে আবার সক্রিয় করুন।';

  @override
  String homeLedgerCustomerUnassigned(String shop, String store) {
    return '$shop আর $store স্টোরে যুক্ত নেই। লেনদেন যোগ করার আগে তাকে আবার স্টোরে যুক্ত করুন।';
  }

  @override
  String homeLedgerStoreSuspended(String store) {
    return '$store স্থগিত আছে। আগের হিসাব দেখা যাবে, কিন্তু খাতায় পরিবর্তন বন্ধ আছে।';
  }

  @override
  String get homeLiveSnapshot => 'লাইভ সারসংক্ষেপ';

  @override
  String get homeMarkInactive => 'নিষ্ক্রিয় করুন';

  @override
  String get homeMarkInactiveMessage =>
      'সব স্টোরের ড্যাশবোর্ডের মোট হিসাব ও কার্যকলাপ থেকে তাকে সরিয়ে দেওয়া হবে। গ্রাহক পাতা থেকে যেকোনো সময় আবার সক্রিয় করতে পারবেন।';

  @override
  String homeMarkInactiveMessageWithBalance(String balances) {
    return 'সব স্টোরের ড্যাশবোর্ডের মোট হিসাব ও কার্যকলাপ থেকে তাকে সরিয়ে দেওয়া হবে। তার $balances এবং পুরো লেনদেনের ইতিহাস রাখা থাকবে। গ্রাহক পাতা থেকে যেকোনো সময় আবার সক্রিয় করতে পারবেন।';
  }

  @override
  String homeMarkInactiveTitle(String shop) {
    return '$shop নিষ্ক্রিয় করবেন?';
  }

  @override
  String get homeMoveEntryMessage =>
      'গ্রাহক বা লেনদেনের ধরন বদলালে সংশ্লিষ্ট দুটি ব্যালেন্সই সাথে সাথে আবার হিসাব হবে।';

  @override
  String get homeMoveEntryTitle => 'এই লেনদেনটি সরাবেন?';

  @override
  String homeNeverPaidWithAge(String days) {
    return 'এখনো কোনো জমা নেই · $days দিন ধরে বাকি';
  }

  @override
  String get homeNewEntry => 'নতুন লেনদেন';

  @override
  String get homeNewLedgerEntry => 'খাতায় নতুন লেনদেন';

  @override
  String homeNoActiveCustomerInStore(String store) {
    return '$store স্টোরে এখনো কোনো সক্রিয় গ্রাহক নেই।';
  }

  @override
  String get homeNoActiveOutstandingDues => 'সক্রিয় গ্রাহকদের কোনো বাকি নেই';

  @override
  String get homeNoActiveStores => 'এখনো কোনো সক্রিয় স্টোর নেই।';

  @override
  String get homeNoCustomersInView => 'এই তালিকায় কোনো গ্রাহক নেই';

  @override
  String get homeNoCustomersMessage =>
      'যেসব খুচরা দোকানে মাল দেন, সেগুলো যোগ করুন। তাদের বিক্রি, জমা ও বাকির হিসাব আপনা-আপনি রাখা হবে।';

  @override
  String get homeNoCustomersYet => 'এখনো কোনো গ্রাহক নেই';

  @override
  String homeNoDueToCollectHere(String shop) {
    return 'এখানে $shop-এর কাছ থেকে আদায় করার মতো কোনো বাকি নেই।';
  }

  @override
  String get homeNoInactiveCustomers => 'কোনো নিষ্ক্রিয় গ্রাহক নেই';

  @override
  String get homeNoMatchingCustomers => 'মিলে যাওয়া কোনো গ্রাহক নেই';

  @override
  String get homeNoMatchingEntries => 'মিলে যাওয়া কোনো লেনদেন নেই';

  @override
  String get homeNoMobileNumber => 'এই গ্রাহকের কোনো মোবাইল নম্বর সেভ করা নেই।';

  @override
  String get homeNoOutstandingDues => 'কোনো বাকি নেই';

  @override
  String get homeNoStoreApproved =>
      'আপনার অ্যাকাউন্টের জন্য এখনো কোনো স্টোর অনুমোদিত হয়নি।';

  @override
  String get homeNoStoreMessage =>
      'গ্রাহক, বিক্রি ও বাকি সবই একটি স্টোরের অধীনে থাকে। একটি স্টোরের অনুরোধ করুন, আপনার কন্ট্রোলার তা দেখবেন।';

  @override
  String get homeNoStoreSubtitle =>
      'আপনার অ্যাকাউন্ট তৈরি — এখন শুধু একটি স্টোর দরকার';

  @override
  String get homeNoStoreYet => 'এখনো কোনো স্টোর নেই';

  @override
  String get homeNoTransactionsMessage =>
      'বাকিতে বিক্রি বা আদায় লিখলেই সাথে সাথে এখানে দেখা যাবে।';

  @override
  String get homeNoTransactionsTitle => 'এখনো কোনো লেনদেন নেই';

  @override
  String get homeNoTransactionsYet => 'এখনো কোনো লেনদেন নেই।';

  @override
  String homeOfflineChangeRejected(String reason) {
    return 'অফলাইনে সেভ করা একটি পরিবর্তন সার্ভার গ্রহণ করেনি, তাই সেটি বাতিল করা হয়েছে। $reason';
  }

  @override
  String get homeOutstandingDue => 'মোট বাকি';

  @override
  String get homeOutstandingReceivables => 'মোট বাকি';

  @override
  String homePasswordLinkSent(String email) {
    return '$email ঠিকানায় পাসওয়ার্ডের লিংক পাঠানো হয়েছে। ইনবক্স ও স্প্যাম ফোল্ডার দেখুন।';
  }

  @override
  String homePaymentRecorded(String amount) {
    return '$amount জমা লেখা হয়েছে।';
  }

  @override
  String homePlusAdvance(String amount) {
    return '+ $amount অগ্রিম';
  }

  @override
  String get homePrivacyPolicy => 'গোপনীয়তা নীতি';

  @override
  String get homeReactivate => 'আবার সক্রিয় করুন';

  @override
  String get homeReactivateBeforeCollecting =>
      'আদায়ের আগে এই গ্রাহককে আবার সক্রিয় করুন';

  @override
  String homeReactivateBeforeEntry(String shop) {
    return 'নতুন লেনদেন লেখার আগে $shop আবার সক্রিয় করুন।';
  }

  @override
  String get homeReceived => 'জমা';

  @override
  String homeReceivedAmount(String amount) {
    return 'জমা $amount';
  }

  @override
  String get homeRecentTransactions => 'সাম্প্রতিক লেনদেন';

  @override
  String get homeRecordAPayment => 'জমা লিখুন';

  @override
  String get homeRecordFirstSale => 'প্রথম বিক্রি লিখুন';

  @override
  String get homeRecordPayment => 'জমা লিখুন';

  @override
  String get homeRecordSale => 'বিক্রি লিখুন';

  @override
  String get homeReducesBalance => 'গ্রাহকের ব্যালেন্স কমায়';

  @override
  String homeRejectionReason(String reason) {
    return 'কারণ: $reason';
  }

  @override
  String homeReportsSubtitle(String scope) {
    return '$scope · বিক্রি, আদায় ও তাগাদা';
  }

  @override
  String get homeRequestNewStore => 'নতুন স্টোরের অনুরোধ করুন';

  @override
  String get homeRequestStore => 'স্টোরের অনুরোধ করুন';

  @override
  String homeSaleRecorded(String amount) {
    return '$amount বিক্রি লেখা হয়েছে।';
  }

  @override
  String homeSalesAmount(String amount) {
    return 'বিক্রি $amount';
  }

  @override
  String get homeSaveChanges => 'পরিবর্তন সেভ করুন';

  @override
  String get homeSearchCustomers => 'গ্রাহক খুঁজুন';

  @override
  String get homeSearchCustomersHint =>
      'দোকান, মালিক, মোবাইল বা ঠিকানা দিয়ে খুঁজুন';

  @override
  String get homeSearchDuesCompact => 'দোকান, নম্বর বা নোট দিয়ে খুঁজুন';

  @override
  String get homeSearchDuesHint =>
      'দোকান, মালিক, নম্বর, ঠিকানা বা নোট দিয়ে খুঁজুন';

  @override
  String get homeSearchEntries => 'লেনদেন খুঁজুন';

  @override
  String get homeSearchEntriesHint => 'দোকান, বিবরণ বা মাধ্যম দিয়ে খুঁজুন';

  @override
  String get homeSectionCalculator => 'ক্যালকুলেটর';

  @override
  String get homeSectionCustomers => 'গ্রাহক';

  @override
  String get homeSectionDashboard => 'ড্যাশবোর্ড';

  @override
  String get homeSectionDues => 'বাকি';

  @override
  String get homeSectionEntries => 'লেনদেন';

  @override
  String get homeSectionReports => 'রিপোর্ট';

  @override
  String homeSelectedStoreSuspended(String store) {
    return '$store স্থগিত আছে। এর খাতা ও বাকি দেখতে পারবেন, কিন্তু কন্ট্রোলার আবার সক্রিয় না করা পর্যন্ত নতুন লেনদেন ও সম্পাদনা বন্ধ থাকবে।';
  }

  @override
  String get homeSendLink => 'লিংক পাঠান';

  @override
  String get homeSendReceipt => 'রসিদ পাঠান';

  @override
  String get homeSendReminder => 'তাগাদা পাঠান';

  @override
  String get homeServerRefusedQueuedChange =>
      'অপেক্ষমাণ পরিবর্তনটি সার্ভার গ্রহণ করেনি।';

  @override
  String get homeSettings => 'সেটিংস';

  @override
  String get homeShowEntriesDated => 'যে তারিখের লেনদেন দেখাবেন';

  @override
  String get homeSignOutFailed =>
      'সাইন আউট করা যায়নি। সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get homeSignOutMessage =>
      'আবার সাইন ইন করতে আপনার ইমেইল ও পাসওয়ার্ড লাগবে।';

  @override
  String get homeSignOutTitle => 'WholesaleMate থেকে সাইন আউট করবেন?';

  @override
  String get homeSort => 'সাজান';

  @override
  String get homeSortHighestDue => 'সবচেয়ে বেশি বাকি';

  @override
  String get homeSortLongestUnpaid => 'সবচেয়ে পুরোনো বাকি';

  @override
  String get homeSortRecent => 'সম্প্রতি যোগ করা';

  @override
  String get homeSortShopName => 'দোকানের নাম';

  @override
  String get homeStoreActive => 'সক্রিয়';

  @override
  String homeStoreActiveAt(String location) {
    return 'সক্রিয় • $location';
  }

  @override
  String homeStoreAwaitingApproval(String store) {
    return '$store অনুমোদনের অপেক্ষায় আছে';
  }

  @override
  String homeStoreNotApproved(String store) {
    return '$store অনুমোদন পায়নি';
  }

  @override
  String get homeStorePerformance => 'স্টোরভিত্তিক হিসাব';

  @override
  String get homeStorePerformanceSubtitle =>
      'প্রতিটি স্টোরের নিজস্ব হিসাব, পাশাপাশি';

  @override
  String get homeStoreRequestDeclined =>
      'আপনার কন্ট্রোলার অনুরোধটি প্রত্যাখ্যান করেছেন। তথ্য ঠিক করে আবার আবেদন করতে পারেন।';

  @override
  String get homeStoreRequestReviewing =>
      'আপনার কন্ট্রোলার অনুরোধটি দেখছেন। অনুমোদন পেলেই স্টোরটি চালু হবে।';

  @override
  String get homeStoreRequestSavedOffline =>
      'অনুরোধটি এই ডিভাইসে সেভ হয়েছে, সংযোগ ফিরলে পাঠানো হবে।';

  @override
  String homeStoreRequestSent(String store) {
    return 'অনুরোধ পাঠানো হয়েছে। আপনার কন্ট্রোলার অনুমোদন দিলেই $store চালু হবে।';
  }

  @override
  String homeStoreRequestStillPending(String store) {
    return '$store স্টোরের জন্য আপনার অনুরোধ এখনো পর্যালোচনার অপেক্ষায় আছে।';
  }

  @override
  String homeStoreSuspendedCannotEdit(String store) {
    return '$store স্থগিত আছে, তাই এখন এর লেনদেন সম্পাদনা করা যাবে না।';
  }

  @override
  String homeStoreSuspendedEntriesPaused(String store) {
    return '$store স্থগিত আছে, তাই নতুন লেনদেন বন্ধ আছে।';
  }

  @override
  String homeStoreSuspendedNoNewEntries(String store) {
    return '$store স্থগিত আছে। এর খাতা দেখতে পারবেন, কিন্তু কন্ট্রোলার আবার সক্রিয় না করা পর্যন্ত নতুন লেনদেন নেওয়া হবে না।';
  }

  @override
  String get homeStoreSuspendedReadOnly => 'স্থগিত • শুধু দেখা যাবে';

  @override
  String get homeStoreWaitingApproval => 'অনুমোদনের অপেক্ষায়';

  @override
  String get homeStores => 'স্টোর';

  @override
  String get homeSuspendedTag => 'স্থগিত';

  @override
  String get homeSyncingLedger => 'আপনার ব্যবসার খাতা সিঙ্ক হচ্ছে';

  @override
  String homeTodayAmount(String amount) {
    return 'আজ $amount';
  }

  @override
  String get homeTodayReceived => 'আজকের জমা';

  @override
  String get homeTodaySales => 'আজকের বিক্রি';

  @override
  String get homeTotalCustomers => 'মোট গ্রাহক';

  @override
  String get homeTotalOutstandingDue => 'মোট বাকি';

  @override
  String get homeTotalReceived => 'মোট জমা';

  @override
  String get homeTotalSales => 'মোট বিক্রি';

  @override
  String get homeTransactionsSubtitle => 'বিক্রি ও আদায়ের পুরো ইতিহাস';

  @override
  String get homeTransactionsTitle => 'লেনদেন';

  @override
  String get homeTryAnotherSearch => 'অন্য শব্দ বা ফিল্টার দিয়ে চেষ্টা করুন।';

  @override
  String get homeTryDifferentCustomerSearch =>
      'অন্য দোকানের নাম, মালিক বা নম্বর দিয়ে চেষ্টা করুন।';

  @override
  String get homeTryDifferentShopOrOwner =>
      'অন্য দোকান বা মালিকের নাম দিয়ে চেষ্টা করুন।';

  @override
  String get homeUndo => 'ফিরিয়ে নিন';

  @override
  String get homeUnknownStore => 'অজানা স্টোর';

  @override
  String get homeViewAll => 'সব দেখুন';

  @override
  String get homeWaitingControllerApproval =>
      'কন্ট্রোলারের অনুমোদনের অপেক্ষায়';

  @override
  String get homeWholesaler => 'হোলসেলার';

  @override
  String get homeWorkspaceAwaitingMessage =>
      'আপনার কন্ট্রোলার অনুরোধটি দেখছেন। স্টোর অনুমোদন পেলেই সব কিছু চালু হবে।';

  @override
  String get homeWorkspaceHeading => 'ওয়ার্কস্পেস';

  @override
  String get homeWorkspaceRefreshFailed => 'আপনার তথ্য রিফ্রেশ করা যায়নি';

  @override
  String get languageBangla => 'বাংলা';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHint =>
      'শুধু এই ফোনে ভাষা বদলায়। টাকার পরিমাণ, নাম বা হিসাব বদলায় না।';

  @override
  String get languageSystem => 'ফোনের ভাষা';

  @override
  String get languageTitle => 'ভাষা';

  @override
  String get lockBody =>
      'আপনার খাতা দেখতে আঙুলের ছাপ, মুখ বা স্ক্রিন লক দিয়ে আনলক করুন।';

  @override
  String get lockNotChanged => 'অ্যাপ লক বদলানো হয়নি।';

  @override
  String get lockPromptHint => 'চালিয়ে যেতে নিশ্চিত করুন যে এটি আপনি';

  @override
  String get lockPromptTitle => 'এটি আপনি কি না যাচাই করুন';

  @override
  String get lockReasonTurnOff => 'অ্যাপ লক বন্ধ করতে নিশ্চিত করুন';

  @override
  String get lockReasonTurnOn => 'অ্যাপ লক চালু করতে নিশ্চিত করুন';

  @override
  String get lockReasonUnlock => 'WholesaleMate আনলক করুন';

  @override
  String get lockSettingNote =>
      'এই সেটিং শুধু এই ফোনে প্রযোজ্য। আপনার আঙুলের ছাপ বা মুখ আপনার ফোনই যাচাই করে; WholesaleMate তা কখনো পায় না।';

  @override
  String get lockSettingOn =>
      'WholesaleMate খোলার সময় এবং এক মিনিট বাইরে থাকার পর আঙুলের ছাপ, মুখ বা স্ক্রিন লক চাওয়া হবে।';

  @override
  String get lockSettingTitle => 'অ্যাপ লক';

  @override
  String get lockSettingUnavailable =>
      'অ্যাপ লক ব্যবহার করতে ফোনের সেটিংসে একটি স্ক্রিন লক চালু করুন।';

  @override
  String get lockSignOutInstead => 'বরং সাইন আউট করুন';

  @override
  String get lockTitle => 'WholesaleMate লক করা আছে';

  @override
  String get lockUnlock => 'আনলক করুন';

  @override
  String get lockUnlockFailedHint =>
      'আনলক হয়নি। আবার চেষ্টা করতে \"আনলক করুন\" চাপুন — ফোনের পিন, প্যাটার্ন বা পাসওয়ার্ড দিয়েও খোলা যাবে। তবুও না খুললে সাইন আউট করে আপনার WholesaleMate পাসওয়ার্ড দিয়ে আবার সাইন ইন করুন।';

  @override
  String get lockWaiting => 'আনলকের অপেক্ষায়…';

  @override
  String get msgCopied => 'বার্তা কপি হয়েছে।';

  @override
  String get msgCopy => 'বার্তা কপি করুন';

  @override
  String get msgCouldNotOpenSms => 'মেসেজ অ্যাপ খোলা যায়নি।';

  @override
  String get msgNoNumber => 'কোনো নম্বর সেভ করা নেই';

  @override
  String get msgReceiptTitle => 'রসিদ';

  @override
  String get msgReminderTitle => 'বাকির তাগাদা';

  @override
  String get msgShare => 'অন্য অ্যাপে শেয়ার করুন';

  @override
  String get msgSms => 'SMS';

  @override
  String msgTo(String shopName) {
    return 'প্রাপক: $shopName';
  }

  @override
  String get msgWhatsApp => 'WhatsApp';

  @override
  String get privacyChangesBody =>
      'এসব পদ্ধতিতে পরিবর্তন এলে অ্যাপে ও WholesaleMate ওয়েবসাইটে এই নীতি এবং এর হালনাগাদের তারিখ সংশোধন করা হবে।';

  @override
  String get privacyChangesTitle => 'এই নীতির পরিবর্তন';

  @override
  String get privacyChildrenBody =>
      'WholesaleMate প্রাপ্তবয়স্ক ব্যবসায়ীদের জন্য একটি ব্যবসায়িক হিসাবরক্ষণ টুল। এটি শিশুদের জন্য তৈরি নয়, এবং শুধু ব্যবসায়িক আমন্ত্রণের মাধ্যমেই অ্যাকাউন্ট তৈরি হয়।';

  @override
  String get privacyChildrenTitle => 'শিশু';

  @override
  String get privacyContactBody =>
      'গোপনীয়তা নিয়ে প্রশ্ন, তথ্য সংশোধন, তথ্যে অ্যাক্সেস বা তথ্য মুছে ফেলার অনুরোধের জন্য connect@impact-sol.com ঠিকানায় যোগাযোগ করুন। WholesaleMate হলো Impact Sol-এর একটি পণ্য।';

  @override
  String get privacyContactTitle => 'গোপনীয়তা বিষয়ে যোগাযোগ';

  @override
  String get privacyCopyFailed =>
      'কপি করা যায়নি। নিচের অনুরোধের লেখাটি সিলেক্ট করে নিন।';

  @override
  String get privacyCopyRequest => 'মুছে ফেলার অনুরোধ কপি করুন';

  @override
  String get privacyCrashBody =>
      'Android অ্যাপ ক্র্যাশ করলে বা অপ্রত্যাশিত ত্রুটি দেখা দিলে Google Firebase Crashlytics একটি ক্র্যাশ রিপোর্ট পায়, যাতে সমস্যাটি খুঁজে বের করে ঠিক করা যায়। রিপোর্টে থাকে ত্রুটির বিবরণ ও স্ট্যাক ট্রেস, অ্যাপের সংস্করণ, ডিভাইসের মডেল ও অপারেটিং সিস্টেমের সংস্করণ, অ্যাপ সেশনের সময় ও ক্র্যাশের মুহূর্তের অন্যান্য কারিগরি তথ্য, এবং কতগুলো ইনস্টলেশন ক্ষতিগ্রস্ত হয়েছে তা গোনার জন্য একটি এলোমেলোভাবে তৈরি ইনস্টলেশন শনাক্তকারী। WholesaleMate ক্র্যাশ রিপোর্টে আপনার অ্যাকাউন্ট, গ্রাহক বা খাতার রেকর্ড যুক্ত করে না, এবং এসব রিপোর্ট বিজ্ঞাপনের কাজে ব্যবহার হয় না। Crashlytics ক্র্যাশ রিপোর্ট ও সেগুলোর শনাক্তকারী ৯০ দিন রাখে।';

  @override
  String get privacyCrashTitle => 'ক্র্যাশ রিপোর্ট';

  @override
  String get privacyDataBody =>
      'WholesaleMate আপনার সাইন ইনের ইমেইল, অ্যাকাউন্ট শনাক্তকারী, ব্যবসা ও স্টোরের বিবরণ এবং আপনার লেখা গ্রাহক ও খাতার তথ্য সংরক্ষণ করে। গ্রাহকের তথ্যে নাম, ফোন নম্বর, ঠিকানা, ঐচ্ছিক জাতীয় পরিচয়পত্র ও পেমেন্টের যোগাযোগ নম্বর, নোট, বিক্রি, জমা ও ব্যালান্স থাকতে পারে। শুধু সেই তথ্যই লিখুন, যা ব্যবহারের অনুমতি আপনার আছে; পরিচয়ের ঐচ্ছিক ঘরগুলো খালি রাখা যায়।';

  @override
  String get privacyDataTitle => 'WholesaleMate যে তথ্য ব্যবহার করে';

  @override
  String get privacyDeleteAccount => 'অ্যাকাউন্ট মুছুন';

  @override
  String get privacyDeleteHandling =>
      'অনুরোধগুলো ম্যানুয়ালি প্রক্রিয়া করা হয়। আপনার অ্যাকাউন্টের ইমেইল ঠিকানা থেকে ইমেইলটি পাঠান, যাতে সাপোর্ট মালিকানা যাচাই করতে পারে। সাইন ইন না করে বা অ্যাপ ইনস্টল না করেও ইমেইলে মুছে ফেলার অনুরোধ করা যায়। কখনো পাসওয়ার্ড বা জাতীয় পরিচয়পত্রের কপি পাঠাবেন না।';

  @override
  String get privacyDeleteIntro =>
      'আপনার সাইন ইন অ্যাকাউন্ট এবং এর সাথে যুক্ত ব্যবসা, স্টোর, গ্রাহক ও খাতার তথ্য স্থায়ীভাবে মুছে ফেলার অনুরোধ করুন। মুছে ফেলা সম্পন্ন হলে এসব রেকর্ডে আপনার আর অ্যাক্সেস থাকবে না। অনুরোধ পাঠানোর আগে প্রয়োজনীয় রেকর্ড সংরক্ষণ করে রাখুন।';

  @override
  String get privacyDeleteRetention =>
      'আইন অনুযায়ী নির্দিষ্ট কোনো রেকর্ড রাখতে হলে, কোন রেকর্ড, কেন এবং কত দিনের জন্য — সাপোর্ট তা জানিয়ে দেবে। অ্যাকাউন্ট স্থগিত করা মানে মুছে ফেলা নয়। অনুরোধ সম্পন্ন হলে সাপোর্ট তা নিশ্চিত করে জানাবে।';

  @override
  String get privacyDeleteTitle => 'আপনার WholesaleMate অ্যাকাউন্ট মুছুন';

  @override
  String privacyEmailNotOpened(String email) {
    return 'কোনো ইমেইল অ্যাপ খোলা যায়নি। নিচের অনুরোধটি কপি করে $email ঠিকানায় ইমেইল করুন।';
  }

  @override
  String get privacyEmailOpened =>
      'অনুরোধ জমা দিতে আপনার ইমেইল অ্যাপ থেকে ইমেইলটি পাঠান। আপনার অ্যাকাউন্ট মুছে ফেলা হয়নি।';

  @override
  String get privacyEmailRequest => 'ইমেইলে মুছে ফেলার অনুরোধ পাঠান';

  @override
  String get privacyLockBody =>
      'অ্যাপ লক চালু করলে WholesaleMate খোলার আগে Android আপনার আঙুলের ছাপ, মুখ বা স্ক্রিন লক যাচাই করে। আনলক সফল হয়েছে কিনা, WholesaleMate শুধু সেটুকুই জানতে পারে এবং কখনো বায়োমেট্রিক তথ্য পায় না। সেটিংটি আপনার ডিভাইসেই সংরক্ষিত থাকে।';

  @override
  String get privacyLockTitle => 'অ্যাপ লক';

  @override
  String get privacyMenuTooltip => 'গোপনীয়তা ও অ্যাকাউন্ট মুছে ফেলা';

  @override
  String get privacyOpeningEmail => 'ইমেইল খোলা হচ্ছে…';

  @override
  String get privacyPolicy => 'গোপনীয়তা নীতি';

  @override
  String get privacyPurposeBody =>
      'এই তথ্য সাইন ইন, অ্যাকাউন্ট অনুমোদন, স্টোর ব্যবস্থাপনা ও হিসাবরক্ষণের কাজে লাগে। আপনার ব্যবসা তার নিজের রেকর্ড অ্যাক্সেস করতে পারে। সেবাটি পরিচালনার জন্য WholesaleMate-এর সিস্টেম কন্ট্রোলার ব্যবসা ও গ্রাহকের রেকর্ড অ্যাক্সেস করতে পারেন। এই অ্যাপে কোনো বিজ্ঞাপন ব্যবস্থা যুক্ত নেই, এবং এটি গ্রাহকের তথ্য বিক্রি করে না।';

  @override
  String get privacyPurposeTitle => 'উদ্দেশ্য ও অ্যাক্সেস';

  @override
  String privacyRequestCopied(String email) {
    return 'অনুরোধ কপি হয়েছে। জমা দিতে এটি $email ঠিকানায় ইমেইল করুন।';
  }

  @override
  String get privacyRequestDeletion => 'অ্যাকাউন্ট মুছে ফেলার অনুরোধ';

  @override
  String get privacyRequestText => 'অনুরোধের লেখা (ইংরেজিতে)';

  @override
  String get privacyRetentionBody =>
      'আপনার অ্যাকাউন্ট ব্যবহারে থাকা পর্যন্ত রেকর্ড সংরক্ষিত থাকে। নিষ্ক্রিয় গ্রাহকের রেকর্ড ও স্থগিত অ্যাকাউন্টের খাতার ইতিহাস থেকে যায়; কোনো অ্যাকাউন্ট নিষ্ক্রিয় করলে তার তথ্য মুছে যায় না। নিচে আপনি আপনার অ্যাকাউন্ট ও এর সাথে যুক্ত তথ্য মুছে ফেলার অনুরোধ করতে পারেন। অ্যাকাউন্টের মালিকানা যাচাইয়ের পর অনুরোধগুলো ম্যানুয়ালি প্রক্রিয়া করা হয়। আইনি বাধ্যবাধকতার কারণে নির্দিষ্ট কোনো রেকর্ড রাখতে হলে, কোন রেকর্ড, কী কারণে এবং প্রযোজ্য মেয়াদ কত — সাপোর্ট তা জানিয়ে দেবে।';

  @override
  String get privacyRetentionTitle => 'তথ্য রাখা ও মুছে ফেলা';

  @override
  String get privacySharingBody =>
      'আপনি কোনো WhatsApp রিমাইন্ডার খুললে নির্বাচিত গ্রাহকের ফোন নম্বর ও তৈরি করা রিমাইন্ডার WhatsApp-এ নিয়ে যাওয়া হয়। সেটি পাঠাবেন কিনা, তা আপনিই ঠিক করেন। সাপোর্ট বা অ্যাকাউন্ট মুছে ফেলার ইমেইল খুললে আপনার খসড়া বার্তা আপনার ইমেইল অ্যাপে নিয়ে যাওয়া হয়। ওই সেবাগুলো নিজ নিজ গোপনীয়তা নীতি অনুযায়ী বার্তা পরিচালনা করে।';

  @override
  String get privacySharingTitle => 'আপনি নিজে যে বার্তা শেয়ার করেন';

  @override
  String get privacyStorageBody =>
      'Google Firebase Authentication সাইন ইন পরিচালনা করে এবং Cloud Firestore অ্যাকাউন্ট ও ব্যবসার রেকর্ড সংরক্ষণ করে। তথ্য এনক্রিপ্ট করা সংযোগের মাধ্যমে আদান-প্রদান হয়। সেবা চালাতে ও অপব্যবহার ঠেকাতে Firebase Authentication আইপি ঠিকানা, অ্যাপ শনাক্তকারী এবং SDK/ডিভাইস প্ল্যাটফর্মের তথ্যও প্রক্রিয়া করে। অফলাইনে ব্যবহারের জন্য Firestore আপনার ডিভাইসে রেকর্ডের কপি জমা রাখতে পারে। ডিভাইসে স্ক্রিন লক ব্যবহার করুন, এবং ডিভাইসটি অন্য কাউকে দেওয়ার আগে এই অ্যাপের স্টোরেজ খালি করুন।';

  @override
  String get privacyStorageTitle => 'সংরক্ষণ ও সেবাদাতা';

  @override
  String get privacyUpdated => 'হালনাগাদ: ২৩ নভেম্বর ২০২৬';

  @override
  String reportBarTooltip(String label, String sales, String collected) {
    return '$label\nবিক্রি $sales\nআদায় $collected';
  }

  @override
  String get reportByDay => 'দিন অনুযায়ী';

  @override
  String get reportByMonth => 'মাস অনুযায়ী';

  @override
  String get reportByStoreSubtitle =>
      'এই সময়কালের লেনদেন, সাথে প্রতিটি স্টোরের আজকের বাকি';

  @override
  String get reportByStoreTitle => 'স্টোর অনুযায়ী';

  @override
  String get reportCollectionRate => 'আদায়ের হার';

  @override
  String get reportColumnDueNow => 'এখন বাকি';

  @override
  String get reportColumnPeriod => 'সময়কাল';

  @override
  String get reportColumnStore => 'স্টোর';

  @override
  String reportCreditSaleCount(int count, String countText) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countTextটি বাকিতে বিক্রি',
    );
    return '$_temp0';
  }

  @override
  String get reportDuesChange => 'বাকির পরিবর্তন';

  @override
  String get reportEmptyMessage =>
      'আরও লম্বা সময়কাল বাছুন, অথবা বিক্রি ও জমা লিখলে এখানে দেখা যাবে।';

  @override
  String get reportEmptyTitle => 'এই সময়কালে কোনো লেনদেন নেই';

  @override
  String reportFollowUpNone(String days) {
    return 'যাদের কাছে টাকা বাকি, তাঁরা সবাই গত $days দিনের মধ্যে জমা দিয়েছেন।';
  }

  @override
  String reportFollowUpSubtitle(String days) {
    return 'টাকা বাকি, $days+ দিন ধরে কোনো জমা নেই';
  }

  @override
  String get reportFollowUpTitle => 'তাগাদা দরকার';

  @override
  String reportLastPaidDaysAgo(String days) {
    return 'শেষ জমা $days দিন আগে';
  }

  @override
  String get reportMethodNotSpecified => 'উল্লেখ নেই';

  @override
  String get reportMethodsTitle => 'মাধ্যম অনুযায়ী জমা';

  @override
  String get reportNoChange => 'কোনো পরিবর্তন নেই';

  @override
  String get reportNoPaymentRecorded => 'কোনো জমা লেখা হয়নি';

  @override
  String get reportNoSales => 'এই সময়কালে কোনো বিক্রি নেই';

  @override
  String get reportOfSalesCollected => 'বিক্রির যত অংশ আদায় হয়েছে';

  @override
  String get reportOweLess => 'গ্রাহকদের বাকি কমেছে';

  @override
  String get reportOweMore => 'গ্রাহকদের বাকি বেড়েছে';

  @override
  String reportPaymentCount(int count, String countText) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countTextটি জমা',
    );
    return '$_temp0';
  }

  @override
  String reportPeak(String amount) {
    return 'সর্বোচ্চ $amount';
  }

  @override
  String get reportPeriodCustom => 'নিজে বাছুন';

  @override
  String get reportPeriodCustomPick => 'নিজে বাছুন…';

  @override
  String get reportPeriodHelp => 'রিপোর্টের সময়কাল';

  @override
  String get reportPeriodLast7Days => 'গত ৭ দিন';

  @override
  String get reportPeriodLastMonth => 'গত মাস';

  @override
  String get reportPeriodThisMonth => 'এই মাস';

  @override
  String get reportPeriodThisYear => 'এই বছর';

  @override
  String reportRangeDays(int count, String countText) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText দিন',
    );
    return '$_temp0';
  }

  @override
  String reportSaleCount(int count, String countText) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countTextটি বিক্রি',
    );
    return '$_temp0';
  }

  @override
  String get reportShowChart => 'চার্ট দেখুন';

  @override
  String get reportShowList => 'তালিকা হিসেবে দেখুন';

  @override
  String get reportTopBuyersSubtitle =>
      'এই সময়কালে সবচেয়ে বেশি বাকিতে বিক্রি';

  @override
  String get reportTopBuyersTitle => 'শীর্ষ ক্রেতা';

  @override
  String get reportTrendTitle => 'বিক্রি ও জমা';

  @override
  String get statementAllEntries => 'সব লেনদেন';

  @override
  String statementAllEntriesTo(String date) {
    return '$date পর্যন্ত সব লেনদেন';
  }

  @override
  String statementAmountAdvance(String amount) {
    return '$amount অগ্রিম';
  }

  @override
  String statementAmountDue(String amount) {
    return '$amount বাকি';
  }

  @override
  String get statementBalance => 'ব্যালেন্স';

  @override
  String get statementBalanceBroughtForward => 'আগের জের';

  @override
  String get statementBroughtForward => 'আগের জের';

  @override
  String get statementClosingBalance => 'সমাপনী ব্যালেন্স';

  @override
  String get statementColumnDate => 'তারিখ';

  @override
  String get statementColumnDetails => 'বিবরণ';

  @override
  String statementContinued(String heading) {
    return '$heading (চলমান)';
  }

  @override
  String get statementExportFailed =>
      'ফাইল এক্সপোর্ট করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String statementExportSubject(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'customers': 'WholesaleMate গ্রাহক তালিকা',
        'entries': 'WholesaleMate লেনদেন তালিকা',
        'other': 'WholesaleMate $kind এক্সপোর্ট',
      },
    );
    return '$_temp0';
  }

  @override
  String statementFooter(String date) {
    return '$date তারিখে WholesaleMate দিয়ে তৈরি। কোনো গরমিল থাকলে দ্রুত জানাবেন।';
  }

  @override
  String get statementFor => 'গ্রাহক';

  @override
  String get statementHeading => 'হিসাব বিবরণী';

  @override
  String get statementNoEntries => 'এই সময়কালে কোনো লেনদেন নেই।';

  @override
  String get statementNoWhatsApp =>
      'এই গ্রাহকের কোনো WhatsApp নম্বর সংরক্ষণ করা নেই। এর বদলে “লেখা শেয়ার করুন” ব্যবহার করুন।';

  @override
  String get statementOpeningBalance => 'আগের বাকি';

  @override
  String statementPageOf(String page, String count) {
    return 'পৃষ্ঠা $page / $count';
  }

  @override
  String get statementPdfFailed => 'PDF তৈরি করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String statementPdfTitle(String shop) {
    return 'হিসাব বিবরণী — $shop';
  }

  @override
  String get statementPeriodHelp => 'হিসাব বিবরণীর সময়কাল';

  @override
  String get statementPreparingPdf => 'PDF তৈরি হচ্ছে…';

  @override
  String get statementSendWhatsApp => 'WhatsApp-এ পাঠান';

  @override
  String get statementShareFailed => 'শেয়ার করার অপশন খোলা যায়নি।';

  @override
  String get statementSharePdf => 'PDF শেয়ার করুন';

  @override
  String get statementShareText => 'লেখা শেয়ার করুন';

  @override
  String statementTextBalance(String balance) {
    return 'ব্যালেন্স: $balance';
  }

  @override
  String statementTextBroughtForward(String balance) {
    return 'আগের জের: $balance';
  }

  @override
  String statementTextGenerated(String date) {
    return '$date তারিখে WholesaleMate দিয়ে তৈরি';
  }

  @override
  String statementTextLatest(String shown, String total) {
    return 'মোট $totalটির মধ্যে সর্বশেষ $shownটি লেনদেন:';
  }

  @override
  String statementTextPayments(String amount) {
    return 'জমা: $amount';
  }

  @override
  String statementTextSales(String amount) {
    return 'বিক্রি: $amount';
  }

  @override
  String get statementTitle => 'হিসাব বিবরণী';

  @override
  String statementTitleFor(String shop) {
    return 'হিসাব বিবরণী — $shop';
  }

  @override
  String get statementWhatsAppFailed => 'WhatsApp খোলা যায়নি।';

  @override
  String summaryHeading(String business, String scope) {
    return '$business · $scope';
  }

  @override
  String summaryLine(String label, String value) {
    return '$label: $value';
  }

  @override
  String summaryLineWithCount(String label, String value, String count) {
    return '$label: $value ($count)';
  }

  @override
  String get summaryShare => 'সারাংশ শেয়ার করুন';

  @override
  String get svcAccountNotCreated => 'Firebase অ্যাকাউন্টটি তৈরি করেনি।';

  @override
  String get svcAccountStatusFailed => 'অ্যাকাউন্টের অবস্থা বদলানো যায়নি।';

  @override
  String get svcApproveRequestFailed => 'স্টোরের অনুরোধ অনুমোদন করা যায়নি।';

  @override
  String get svcAuthEmailInUse =>
      'এই ইমেইলে আগেই একটি অ্যাকাউন্ট আছে। সাইন ইন করুন অথবা পাসওয়ার্ড ভুলে গেলে রিসেট করুন।';

  @override
  String get svcAuthIncorrectCredentials => 'ইউজারনেম বা পাসওয়ার্ড ভুল।';

  @override
  String get svcAuthInvalidEmail => 'সঠিক ইমেইল ঠিকানা লিখুন।';

  @override
  String get svcAuthNetwork => 'আপনার ইন্টারনেট সংযোগ দেখুন।';

  @override
  String get svcAuthSessionExpired =>
      'আপনার সেশনের মেয়াদ শেষ। আবার সাইন ইন করে আরেকবার চেষ্টা করুন।';

  @override
  String get svcAuthTooManyRequests =>
      'অনেকবার চেষ্টা করা হয়েছে। কয়েক মিনিট অপেক্ষা করে আবার চেষ্টা করুন।';

  @override
  String get svcAuthUserDisabled =>
      'এই অ্যাকাউন্টটি বন্ধ করা হয়েছে। সাহায্যের জন্য আপনার কন্ট্রোলারকে বলুন।';

  @override
  String get svcAuthWeakPassword => 'আরও শক্ত পাসওয়ার্ড দিন।';

  @override
  String get svcBusinessNameLength =>
      'ব্যবসার নাম ১ থেকে ১৬০ অক্ষরের মধ্যে হতে হবে।';

  @override
  String get svcCancelInviteFailed => 'আমন্ত্রণ বাতিল করা যায়নি।';

  @override
  String get svcChooseActiveOrSuspended => 'সক্রিয় অথবা স্থগিত বাছুন।';

  @override
  String get svcControllerLoginRequired =>
      'চালিয়ে যেতে কন্ট্রোলার হিসেবে সাইন ইন করুন।';

  @override
  String get svcCreateAccountFailed =>
      'অ্যাকাউন্ট তৈরি করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get svcCreateInviteFailed => 'হোলসেলারের আমন্ত্রণ তৈরি করা যায়নি।';

  @override
  String get svcEmailInvalid => 'সঠিক একটি ইমেইল ঠিকানা লিখুন।';

  @override
  String get svcEmailNotVerified =>
      'ইমেইল এখনো যাচাই হয়নি। আমাদের পাঠানো লিংকটি খুলে আবার চেষ্টা করুন।';

  @override
  String get svcEmailTooLong => 'ইমেইল ঠিকানাটি অনেক বড়।';

  @override
  String get svcEmailWithoutSlash => 'স্ল্যাশ (/) ছাড়া সঠিক ইমেইল লিখুন।';

  @override
  String get svcInvitationExists => 'এই ইমেইলে আগেই একটি আমন্ত্রণ আছে।';

  @override
  String get svcInvitationFailed =>
      'আমন্ত্রণ সম্পন্ন করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get svcInvitationNotAllowed =>
      'এই আমন্ত্রণ সম্পন্ন করা যাচ্ছে না। আমন্ত্রণটি সক্রিয় আছে এবং এই ইমেইলেই পাঠানো হয়েছে কি না, তা আপনার কন্ট্রোলারকে দেখতে বলুন।';

  @override
  String get svcNoEmailForAccount =>
      'Firebase এই অ্যাকাউন্টের কোনো ইমেইল দেয়নি।';

  @override
  String get svcOwnerNameLength =>
      'মালিকের নাম ১ থেকে ১২০ অক্ষরের মধ্যে হতে হবে।';

  @override
  String get svcPasswordResetFailed =>
      'পাসওয়ার্ড রিসেটের ইমেইল পাঠানো যায়নি।';

  @override
  String get svcPhoneLength => 'ফোন নম্বর ৭ থেকে ৩২ অক্ষরের মধ্যে হতে হবে।';

  @override
  String get svcReasonTooLong => 'কারণটি অনেক বড় হয়ে গেছে।';

  @override
  String get svcRejectRequestFailed => 'স্টোরের অনুরোধ বাতিল করা যায়নি।';

  @override
  String get svcRequestAlreadyReviewed => 'এই অনুরোধ আগেই দেখা হয়েছে।';

  @override
  String get svcRequestNoWholesaler =>
      'এই অনুরোধের সাথে কোনো হোলসেলার যুক্ত নেই।';

  @override
  String get svcResendVerificationFailed =>
      'যাচাইয়ের ইমেইল আবার পাঠানো যায়নি। আবার চেষ্টা করুন।';

  @override
  String get svcResetEmailFailed =>
      'রিসেট ইমেইল পাঠানো যায়নি। আবার চেষ্টা করুন।';

  @override
  String get svcSignInFailed => 'সাইন ইন করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get svcSignInToVerify => 'ইমেইল যাচাই করতে আবার সাইন ইন করুন।';

  @override
  String get svcSignUpFailed =>
      'ওয়ার্কস্পেস তৈরি করা যায়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get svcSignUpNotAllowed =>
      'এই অ্যাকাউন্ট চালু করা যায়নি। আমন্ত্রণ পেয়ে থাকলে কন্ট্রোলারকে আমন্ত্রণটি দেখতে বলুন; না হলে সাইন আউট করে আবার চেষ্টা করুন।';

  @override
  String get svcStoreStatusFailed => 'স্টোরের অবস্থা বদলানো যায়নি।';

  @override
  String get svcTooManyVerificationEmails =>
      'অনেকবার যাচাইয়ের ইমেইল চাওয়া হয়েছে। একটু অপেক্ষা করে আবার চেষ্টা করুন।';

  @override
  String get svcUpdateWholesalerFailed => 'হোলসেলারের তথ্য বদলানো যায়নি।';

  @override
  String get svcVerificationCheckFailed =>
      'ইমেইল যাচাই হয়েছে কি না দেখা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get svcVerificationEmailNotSent =>
      'আপনার অ্যাকাউন্ট তৈরি হয়েছে, কিন্তু যাচাইয়ের ইমেইল পাঠানো যায়নি। আবার চেষ্টা করতে \"যাচাইকরণ ইমেইল আবার পাঠান\" বেছে নিন।';

  @override
  String get svcWholesalerExists =>
      'এই ইমেইলে আগেই একটি হোলসেলার অ্যাকাউন্ট আছে।';

  @override
  String get svcWholesalerIdMissing => 'হোলসেলারের আইডি পাওয়া যায়নি।';

  @override
  String svcWriteBusy(String fallback) {
    return '$fallback সার্ভিস এখন ব্যস্ত। কিছুক্ষণ পরে আবার চেষ্টা করুন।';
  }

  @override
  String svcWriteNotAllowed(String fallback) {
    return '$fallback এই পরিবর্তন এখন করা যাবে না। স্টোর ও গ্রাহক সক্রিয় আছে কি না দেখুন, অথবা আপনার কন্ট্রোলারকে জিজ্ঞেস করুন।';
  }

  @override
  String svcWriteNotFound(String fallback) {
    return '$fallback এই তথ্য আর নেই।';
  }

  @override
  String svcWriteOffline(String fallback) {
    return '$fallback ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';
  }

  @override
  String svcWriteRetry(String fallback) {
    return '$fallback আবার চেষ্টা করুন।';
  }

  @override
  String svcWriteSignInAgain(String fallback) {
    return '$fallback আবার সাইন ইন করে চেষ্টা করুন।';
  }

  @override
  String get termsCardTitle => 'বাকির সীমা ও পরিশোধের তারিখ';

  @override
  String get termsChange => 'বদলান';

  @override
  String get termsCollectAction => 'বাকি দেখুন';

  @override
  String termsCollectMessage(int count, String amount) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString জন কাস্টমারের পরিশোধের তারিখ আজ বা তার আগে',
    );
    return '$_temp0 · $amount';
  }

  @override
  String get termsCollectTitle => 'আজ যাদের টাকা দেওয়ার কথা';

  @override
  String get termsCouldNotSave => 'বাকির সীমা ও পরিশোধের তারিখ সেভ করা যায়নি।';

  @override
  String termsFilterPromised(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'পরিশোধের তারিখ হয়েছে ($countString)';
  }

  @override
  String termsInDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString দিন পর';
  }

  @override
  String get termsLimitHelper =>
      'সীমা না রাখতে চাইলে ফাঁকা রাখুন। বিক্রির পর বাকি সীমা ছাড়ালে সতর্কবার্তা দেখাবে, বিক্রি আটকাবে না।';

  @override
  String get termsLimitLabel => 'বাকির সীমা (ঐচ্ছিক)';

  @override
  String get termsLimitSection => 'বাকির সীমা';

  @override
  String get termsLimitSectionSubtitle =>
      'এই স্টোরে এই কাস্টমার সর্বোচ্চ যত টাকা বাকি রাখতে পারবেন।';

  @override
  String termsLimitValue(String amount) {
    return 'সীমা $amount';
  }

  @override
  String get termsNoLimit => 'সীমা নেই';

  @override
  String termsOverLimitBy(String amount) {
    return 'সীমার চেয়ে $amount বেশি';
  }

  @override
  String get termsPromiseChoose => 'পরিশোধের তারিখ বেছে নিন';

  @override
  String get termsPromiseClear => 'তারিখ মুছুন';

  @override
  String get termsPromiseLabel => 'পরিশোধের তারিখ';

  @override
  String termsPromiseMissed(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'পরিশোধের তারিখ $countString দিন আগে পার হয়েছে',
      one: 'পরিশোধের তারিখ গতকাল পার হয়েছে',
    );
    return '$_temp0';
  }

  @override
  String get termsPromiseNotSet => 'তারিখ ঠিক করা নেই';

  @override
  String get termsPromiseSection => 'পরিশোধের তারিখ';

  @override
  String get termsPromiseSectionSubtitle => 'কাস্টমার যেদিন টাকা দেবেন বলেছেন।';

  @override
  String termsPromisedOn(String date) {
    return '$date তারিখে টাকা দেবেন বলেছেন';
  }

  @override
  String get termsPromisedToday => 'আজ টাকা দেবেন বলেছেন';

  @override
  String get termsPromisedTomorrow => 'আগামীকাল টাকা দেবেন বলেছেন';

  @override
  String termsSaleOverLimit(String due, String limit) {
    return 'এই বিক্রির পর বাকি দাঁড়াবে $due, যা বাকির সীমা $limit-এর বেশি।';
  }

  @override
  String get termsSave => 'সেভ করুন';

  @override
  String get termsSaved => 'বাকির সীমা ও পরিশোধের তারিখ সেভ হয়েছে।';

  @override
  String get termsSavedOffline =>
      'শুধু এই ডিভাইসে সেভ হয়েছে। সংযোগ ফিরলে সার্ভারে সিঙ্ক হবে।';

  @override
  String get termsSet => 'ঠিক করুন';

  @override
  String get termsSortPromised => 'পরিশোধের তারিখ';

  @override
  String termsSubtitle(String shop, String store) {
    return '$shop · $store';
  }

  @override
  String get termsTitle => 'বাকির শর্ত';

  @override
  String get termsTomorrow => 'আগামীকাল';

  @override
  String get widgetClearSearch => 'খোঁজা মুছুন';

  @override
  String get widgetErrorLoadMessage =>
      'ব্যবসার তথ্য লোড করা যায়নি। আবার চেষ্টা করুন। সমস্যা থাকলে সাপোর্টে যোগাযোগ করুন।';

  @override
  String get widgetErrorLoadTitle => 'ব্যবসার তথ্য লোড করা যায়নি';

  @override
  String get widgetErrorNoAccessMessage =>
      'আপনার অ্যাকাউন্ট এখন এই তথ্য খুলতে পারছে না। আবার সাইন ইন করুন অথবা আপনার কন্ট্রোলারকে অ্যাকাউন্টের অনুমতি দেখে নিতে বলুন।';

  @override
  String get widgetErrorNoAccessTitle => 'এই তথ্য দেখার অনুমতি আপনার নেই';

  @override
  String get widgetErrorOfflineMessage =>
      'ইন্টারনেট সংযোগ দেখুন। সংযোগ ফিরলে খাতা নিজে থেকেই আবার লোড হবে।';

  @override
  String get widgetErrorOfflineTitle => 'Firebase-এর সাথে সংযোগ নেই';

  @override
  String get widgetLoading => 'লোড হচ্ছে';
}
