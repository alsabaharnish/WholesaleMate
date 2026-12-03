import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en')
  ];

  /// Brand name. Never translate.
  ///
  /// In en, this message translates to:
  /// **'WholesaleMate'**
  String get appName;

  /// No description provided for @appearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// No description provided for @appearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// No description provided for @appearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get appearanceSystem;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @auditAuthActionFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Check your connection and try again.'**
  String get auditAuthActionFailed;

  /// No description provided for @auditAuthAlreadyChanged.
  ///
  /// In en, this message translates to:
  /// **'{name} was already changed, perhaps on another phone. The list shows its current status.'**
  String auditAuthAlreadyChanged(String name);

  /// No description provided for @auditAuthChangeQueued.
  ///
  /// In en, this message translates to:
  /// **'No reply from the server yet. The change is saved on this phone and finishes when the connection returns. Check the list before trying again.'**
  String get auditAuthChangeQueued;

  /// No description provided for @auditAuthClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear search and filters'**
  String get auditAuthClearFilters;

  /// No description provided for @auditAuthLateRefused.
  ///
  /// In en, this message translates to:
  /// **'The server refused a change made earlier. Check the list and try again.'**
  String get auditAuthLateRefused;

  /// No description provided for @auditAuthReactivateStoreNamed.
  ///
  /// In en, this message translates to:
  /// **'Reactivate {store}'**
  String auditAuthReactivateStoreNamed(String store);

  /// No description provided for @auditAuthRequestsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Store requests could not be loaded, so some may be waiting.'**
  String get auditAuthRequestsUnavailable;

  /// No description provided for @auditAuthSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get auditAuthSaving;

  /// No description provided for @auditAuthSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get auditAuthSending;

  /// No description provided for @auditAuthSendingReset.
  ///
  /// In en, this message translates to:
  /// **'Sending reset email…'**
  String get auditAuthSendingReset;

  /// No description provided for @auditAuthStillConnecting.
  ///
  /// In en, this message translates to:
  /// **'Still connecting… Check your internet connection. Your account opens as soon as it loads, or you can sign out and try later.'**
  String get auditAuthStillConnecting;

  /// No description provided for @auditAuthSuspendStoreNamed.
  ///
  /// In en, this message translates to:
  /// **'Suspend {store}'**
  String auditAuthSuspendStoreNamed(String store);

  /// No description provided for @audithomeSearchEntriesHint.
  ///
  /// In en, this message translates to:
  /// **'Search shop, description, method or amount'**
  String get audithomeSearchEntriesHint;

  /// Tooltip on the icon-only store switcher in the navigation rail.
  ///
  /// In en, this message translates to:
  /// **'Switch store (showing {store})'**
  String audithomeStoreSwitcherTooltip(String store);

  /// No description provided for @authAccountCreatedVerify.
  ///
  /// In en, this message translates to:
  /// **'Account created. Verify the email we sent, then return here to continue.'**
  String get authAccountCreatedVerify;

  /// No description provided for @authAccountEmail.
  ///
  /// In en, this message translates to:
  /// **'Account email'**
  String get authAccountEmail;

  /// No description provided for @authAccountNotice.
  ///
  /// In en, this message translates to:
  /// **'Account notice'**
  String get authAccountNotice;

  /// No description provided for @authActivationNote.
  ///
  /// In en, this message translates to:
  /// **'After you verify your email, add your business. Customers, sales and dues open once Impact Sol approves your first store request.'**
  String get authActivationNote;

  /// Shown after Resend when the address turned out to be verified already. {action} is the label of the button that continues.
  ///
  /// In en, this message translates to:
  /// **'This email address is already verified, so no new email was sent. Tap “{action}” to continue.'**
  String authAlreadyVerified(String action);

  /// No description provided for @authApprovalInProgress.
  ///
  /// In en, this message translates to:
  /// **'Approval in progress'**
  String get authApprovalInProgress;

  /// No description provided for @authApprovalRefreshes.
  ///
  /// In en, this message translates to:
  /// **'Approval status refreshes automatically. You can safely leave this screen open.'**
  String get authApprovalRefreshes;

  /// No description provided for @authBusinessDetailsBody.
  ///
  /// In en, this message translates to:
  /// **'Impact Sol sees these details with your account. Next, request your first store; customers and sales open once it is approved.'**
  String get authBusinessDetailsBody;

  /// No description provided for @authBusinessDetailsEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get authBusinessDetailsEyebrow;

  /// No description provided for @authBusinessDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about your business'**
  String get authBusinessDetailsTitle;

  /// No description provided for @authBusinessName.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get authBusinessName;

  /// No description provided for @authBusinessPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get authBusinessPhone;

  /// No description provided for @authCheckingVerification.
  ///
  /// In en, this message translates to:
  /// **'Checking verification…'**
  String get authCheckingVerification;

  /// No description provided for @authCompleteInvitation.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCompleteInvitation;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPassword;

  /// No description provided for @authCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get authCopy;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authCreateLoginBody.
  ///
  /// In en, this message translates to:
  /// **'Sign up with your email and a password of your own. If a controller invited you, use the invited email.'**
  String get authCreateLoginBody;

  /// No description provided for @authCreateLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your wholesaler account'**
  String get authCreateLoginTitle;

  /// No description provided for @authCreatePassword.
  ///
  /// In en, this message translates to:
  /// **'Create password'**
  String get authCreatePassword;

  /// No description provided for @authCreateWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Create my workspace'**
  String get authCreateWorkspace;

  /// No description provided for @authCreatingAccount.
  ///
  /// In en, this message translates to:
  /// **'Creating account…'**
  String get authCreatingAccount;

  /// No description provided for @authCreatingAccountSemantics.
  ///
  /// In en, this message translates to:
  /// **'Creating account. Please wait.'**
  String get authCreatingAccountSemantics;

  /// No description provided for @authCreatingWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Creating your workspace…'**
  String get authCreatingWorkspace;

  /// Screen reader label for the developer credit link.
  ///
  /// In en, this message translates to:
  /// **'Email {name} at {email}'**
  String authEmailDeveloper(String name, String email);

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email: {email}'**
  String authEmailLabel(String email);

  /// No description provided for @authEnterAccountEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter the account email.'**
  String get authEnterAccountEmail;

  /// No description provided for @authEnterBusinessName.
  ///
  /// In en, this message translates to:
  /// **'Enter your business name.'**
  String get authEnterBusinessName;

  /// No description provided for @authEnterInvitedEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your email.'**
  String get authEnterInvitedEmail;

  /// No description provided for @authEnterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get authEnterPassword;

  /// No description provided for @authEnterUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter your username or email.'**
  String get authEnterUsername;

  /// No description provided for @authEnterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get authEnterValidEmail;

  /// No description provided for @authEnterValidEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authEnterValidEmailAddress;

  /// No description provided for @authEnterYourName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get authEnterYourName;

  /// No description provided for @authFeatureDues.
  ///
  /// In en, this message translates to:
  /// **'Due tracking with WhatsApp reminders'**
  String get authFeatureDues;

  /// No description provided for @authFeatureLedgers.
  ///
  /// In en, this message translates to:
  /// **'Customer ledgers with a running balance'**
  String get authFeatureLedgers;

  /// No description provided for @authFeatureTotals.
  ///
  /// In en, this message translates to:
  /// **'Daily sales and collection totals'**
  String get authFeatureTotals;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authHideConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Hide confirmation password'**
  String get authHideConfirmation;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authIncompleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account is active, but its business workspace is not connected yet. Ask your controller to finish the setup.'**
  String get authIncompleteMessage;

  /// No description provided for @authIncompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Business profile is incomplete'**
  String get authIncompleteTitle;

  /// No description provided for @authInvitationOnly.
  ///
  /// In en, this message translates to:
  /// **'Free to sign up'**
  String get authInvitationOnly;

  /// No description provided for @authInvitedByController.
  ///
  /// In en, this message translates to:
  /// **'New to WholesaleMate?'**
  String get authInvitedByController;

  /// No description provided for @authInvitedEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authInvitedEmail;

  /// No description provided for @authMarketingBody.
  ///
  /// In en, this message translates to:
  /// **'Track every retailer, credit sale, collection and outstanding due from any device.'**
  String get authMarketingBody;

  /// No description provided for @authMarketingHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your wholesale business,\nclearly managed.'**
  String get authMarketingHeadline;

  /// No description provided for @authMarketingTag.
  ///
  /// In en, this message translates to:
  /// **'Wholesale operations, simplified'**
  String get authMarketingTag;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authPasswordStrength.
  ///
  /// In en, this message translates to:
  /// **'Password strength: {label}'**
  String authPasswordStrength(String label);

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get authPasswordTooShort;

  /// No description provided for @authPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authPasswordsDoNotMatch;

  /// No description provided for @authPendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Your registration is complete. Your controller needs to activate the account before you can open the ledger.'**
  String get authPendingMessage;

  /// No description provided for @authPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for controller approval'**
  String get authPendingTitle;

  /// No description provided for @authPreparingWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Preparing your workspace'**
  String get authPreparingWorkspace;

  /// Shown before the company name Impact Sol.
  ///
  /// In en, this message translates to:
  /// **'A product of'**
  String get authProductOf;

  /// No description provided for @authProfileErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'We could not securely load your WholesaleMate access profile. Check your connection, then sign out and try again.'**
  String get authProfileErrorMessage;

  /// No description provided for @authProfileErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Account access could not be verified'**
  String get authProfileErrorTitle;

  /// No description provided for @authRegistrationErrorSemantics.
  ///
  /// In en, this message translates to:
  /// **'Registration error: {message}'**
  String authRegistrationErrorSemantics(String message);

  /// No description provided for @authRegistrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete registration. Check your connection and try again.'**
  String get authRegistrationFailed;

  /// No description provided for @authResendVerification.
  ///
  /// In en, this message translates to:
  /// **'Resend verification email'**
  String get authResendVerification;

  /// No description provided for @authResetBody.
  ///
  /// In en, this message translates to:
  /// **'Firebase sends a secure reset link to the account email. The link expires after a short time.'**
  String get authResetBody;

  /// No description provided for @authResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the reset email. Please try again.'**
  String get authResetFailed;

  /// No description provided for @authResetSent.
  ///
  /// In en, this message translates to:
  /// **'If {email} has an account, a reset link will arrive shortly. Check the inbox and spam folder.'**
  String authResetSent(String email);

  /// No description provided for @authResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get authResetTitle;

  /// No description provided for @authReturnToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Return to sign in'**
  String get authReturnToSignIn;

  /// No description provided for @authSecureWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Secure workspace'**
  String get authSecureWorkspace;

  /// No description provided for @authSecuredByFirebase.
  ///
  /// In en, this message translates to:
  /// **'Secured by Firebase Authentication'**
  String get authSecuredByFirebase;

  /// No description provided for @authSendResetEmail.
  ///
  /// In en, this message translates to:
  /// **'Send reset email'**
  String get authSendResetEmail;

  /// No description provided for @authSendingVerification.
  ///
  /// In en, this message translates to:
  /// **'Sending verification…'**
  String get authSendingVerification;

  /// No description provided for @authSessionErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'WholesaleMate could not securely check your sign-in status. Sign out, then try signing in again.'**
  String get authSessionErrorMessage;

  /// No description provided for @authSessionErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not verify your session'**
  String get authSessionErrorTitle;

  /// No description provided for @authShowConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Show confirmation password'**
  String get authShowConfirmation;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authSignInErrorSemantics.
  ///
  /// In en, this message translates to:
  /// **'Sign-in error: {message}'**
  String authSignInErrorSemantics(String message);

  /// No description provided for @authSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Please try again.'**
  String get authSignInFailed;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your controller or wholesaler credentials.'**
  String get authSignInSubtitle;

  /// No description provided for @authSignOutConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not sign you out. Check your connection and try again.'**
  String get authSignOutConnectionFailed;

  /// No description provided for @authSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign out. Please try again.'**
  String get authSignOutFailed;

  /// No description provided for @authSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String authSignedInAs(String email);

  /// No description provided for @authSigningInSemantics.
  ///
  /// In en, this message translates to:
  /// **'Signing in. Please wait.'**
  String get authSigningInSemantics;

  /// No description provided for @authSigningOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out…'**
  String get authSigningOut;

  /// Screen reader label for the loading screen.
  ///
  /// In en, this message translates to:
  /// **'WholesaleMate. Preparing your workspace.'**
  String get authSplashSemantics;

  /// No description provided for @authStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get authStarting;

  /// No description provided for @authStartupFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again. If the problem continues, contact support.'**
  String get authStartupFailedBody;

  /// No description provided for @authStartupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'WholesaleMate could not start'**
  String get authStartupFailedTitle;

  /// No description provided for @authStrengthGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get authStrengthGood;

  /// No description provided for @authStrengthStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get authStrengthStrong;

  /// No description provided for @authStrengthWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get authStrengthWeak;

  /// No description provided for @authSuspendedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your controller has paused access to this account. Contact them to review the account and restore access.'**
  String get authSuspendedMessage;

  /// No description provided for @authSuspendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account suspended'**
  String get authSuspendedTitle;

  /// Screen reader label joining an account notice title and its message.
  ///
  /// In en, this message translates to:
  /// **'{title}. {message}'**
  String authTitleAndMessage(String title, String message);

  /// No description provided for @authUseDifferentAccount.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get authUseDifferentAccount;

  /// No description provided for @authUsernameOrEmail.
  ///
  /// In en, this message translates to:
  /// **'Username or email'**
  String get authUsernameOrEmail;

  /// No description provided for @authVerificationResendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resend the verification email. Please try again.'**
  String get authVerificationResendFailed;

  /// No description provided for @authVerificationResent.
  ///
  /// In en, this message translates to:
  /// **'A new verification email was sent.'**
  String get authVerificationResent;

  /// No description provided for @authVerifiedCompleting.
  ///
  /// In en, this message translates to:
  /// **'Email verified. Setting up your account…'**
  String get authVerifiedCompleting;

  /// No description provided for @authVerifiedFinishRegistration.
  ///
  /// In en, this message translates to:
  /// **'I verified — continue'**
  String get authVerifiedFinishRegistration;

  /// No description provided for @authVerifiedMyEmail.
  ///
  /// In en, this message translates to:
  /// **'I verified my email'**
  String get authVerifiedMyEmail;

  /// No description provided for @authVerifiedRefreshing.
  ///
  /// In en, this message translates to:
  /// **'Email verified. Refreshing your access…'**
  String get authVerifiedRefreshing;

  /// No description provided for @authVerifyBody.
  ///
  /// In en, this message translates to:
  /// **'Open the verification link Firebase sent to {email}. Then return here to continue.'**
  String authVerifyBody(String email);

  /// Shown when the account email is unknown.
  ///
  /// In en, this message translates to:
  /// **'Open the verification link Firebase sent to your email address. Then return here to securely finish the invitation.'**
  String get authVerifyBodyNoEmail;

  /// No description provided for @authVerifyCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check verification. Check your connection and try again.'**
  String get authVerifyCheckFailed;

  /// No description provided for @authVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get authVerifyTitle;

  /// No description provided for @authYourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get authYourName;

  /// No description provided for @calcAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get calcAdd;

  /// No description provided for @calcBackspace.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get calcBackspace;

  /// No description provided for @calcClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get calcClear;

  /// No description provided for @calcClearCalculation.
  ///
  /// In en, this message translates to:
  /// **'Clear calculation'**
  String get calcClearCalculation;

  /// No description provided for @calcCopyResult.
  ///
  /// In en, this message translates to:
  /// **'Copy result'**
  String get calcCopyResult;

  /// No description provided for @calcCurrentAmount.
  ///
  /// In en, this message translates to:
  /// **'Current amount'**
  String get calcCurrentAmount;

  /// No description provided for @calcDecimalPoint.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get calcDecimalPoint;

  /// No description provided for @calcDivide.
  ///
  /// In en, this message translates to:
  /// **'Divide'**
  String get calcDivide;

  /// No description provided for @calcDivideByZero.
  ///
  /// In en, this message translates to:
  /// **'Cannot divide by zero'**
  String get calcDivideByZero;

  /// No description provided for @calcEquals.
  ///
  /// In en, this message translates to:
  /// **'Calculate result'**
  String get calcEquals;

  /// No description provided for @calcError.
  ///
  /// In en, this message translates to:
  /// **'Calculation error'**
  String get calcError;

  /// No description provided for @calcHistoryEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Completed calculations stay here during this session.'**
  String get calcHistoryEmptyMessage;

  /// No description provided for @calcHistoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No calculations yet'**
  String get calcHistoryEmptyTitle;

  /// No description provided for @calcHistorySavedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} saved this session'**
  String calcHistorySavedCount(String count);

  /// No description provided for @calcHistorySessionOnly.
  ///
  /// In en, this message translates to:
  /// **'Saved only for this session'**
  String get calcHistorySessionOnly;

  /// No description provided for @calcHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent calculations'**
  String get calcHistoryTitle;

  /// No description provided for @calcMultiply.
  ///
  /// In en, this message translates to:
  /// **'Multiply'**
  String get calcMultiply;

  /// No description provided for @calcPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get calcPercent;

  /// No description provided for @calcResultCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied {amount}. Paste it into an amount box.'**
  String calcResultCopied(String amount);

  /// No description provided for @calcSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quick totals without leaving your ledger'**
  String get calcSubtitle;

  /// No description provided for @calcSubtract.
  ///
  /// In en, this message translates to:
  /// **'Subtract'**
  String get calcSubtract;

  /// No description provided for @calcTapToReuse.
  ///
  /// In en, this message translates to:
  /// **'Tap a result to use it again'**
  String get calcTapToReuse;

  /// No description provided for @calcTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounting calculator'**
  String get calcTitle;

  /// No description provided for @calcToggleSign.
  ///
  /// In en, this message translates to:
  /// **'Toggle positive or negative'**
  String get calcToggleSign;

  /// No description provided for @calcTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Result is too large'**
  String get calcTooLarge;

  /// No description provided for @calcUseHistory.
  ///
  /// In en, this message translates to:
  /// **'Use {expression}, result {result}'**
  String calcUseHistory(String expression, String result);

  /// No description provided for @commonAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get commonAdvance;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get commonCollected;

  /// No description provided for @commonDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get commonDue;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get commonOff;

  /// No description provided for @commonOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get commonOn;

  /// No description provided for @commonPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get commonPayment;

  /// No description provided for @commonPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get commonPayments;

  /// No description provided for @commonSale.
  ///
  /// In en, this message translates to:
  /// **'Sale'**
  String get commonSale;

  /// No description provided for @commonSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get commonSales;

  /// No description provided for @commonSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get commonSettled;

  /// No description provided for @commonSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get commonSignOut;

  /// No description provided for @commonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// No description provided for @commonYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get commonYesterday;

  /// No description provided for @controllerAccountCountPill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ACCOUNT} other{{count} ACCOUNTS}}'**
  String controllerAccountCountPill(int count);

  /// No description provided for @controllerAccountsMatch.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total, plural, =1{1 account matches} other{{total} accounts match}} this view.'**
  String controllerAccountsMatch(int shown, int total);

  /// No description provided for @controllerAccountsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Search, review and manage every wholesaler account.'**
  String get controllerAccountsSubtitle;

  /// No description provided for @controllerActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get controllerActivate;

  /// No description provided for @controllerActivateAccount.
  ///
  /// In en, this message translates to:
  /// **'Activate account'**
  String get controllerActivateAccount;

  /// No description provided for @controllerActivateWholesalerMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} will regain access to its dashboard and business data immediately.'**
  String controllerActivateWholesalerMessage(String name);

  /// No description provided for @controllerActivateWholesalerTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate wholesaler?'**
  String get controllerActivateWholesalerTitle;

  /// No description provided for @controllerActiveAccounts.
  ///
  /// In en, this message translates to:
  /// **'Active accounts'**
  String get controllerActiveAccounts;

  /// No description provided for @controllerActiveOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{active} of {total} active'**
  String controllerActiveOfTotal(int active, int total);

  /// No description provided for @controllerAllReviewed.
  ///
  /// In en, this message translates to:
  /// **'All accounts reviewed'**
  String get controllerAllReviewed;

  /// No description provided for @controllerAppLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get controllerAppLock;

  /// No description provided for @controllerApproveStore.
  ///
  /// In en, this message translates to:
  /// **'Approve store'**
  String get controllerApproveStore;

  /// No description provided for @controllerApproveStoreMessage.
  ///
  /// In en, this message translates to:
  /// **'The store opens immediately and the wholesaler can start recording sales, payments and customers against its own ledger.'**
  String get controllerApproveStoreMessage;

  /// No description provided for @controllerApproveStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve {store}?'**
  String controllerApproveStoreTitle(String store);

  /// No description provided for @controllerAwaitingApprovalPill.
  ///
  /// In en, this message translates to:
  /// **'{count} awaiting approval'**
  String controllerAwaitingApprovalPill(int count);

  /// No description provided for @controllerBusinessName.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get controllerBusinessName;

  /// No description provided for @controllerCancelInvite.
  ///
  /// In en, this message translates to:
  /// **'Cancel invitation'**
  String get controllerCancelInvite;

  /// No description provided for @controllerCancelInviteMessage.
  ///
  /// In en, this message translates to:
  /// **'{email} will no longer be able to register. You can create a new invitation for the same email later.'**
  String controllerCancelInviteMessage(String email);

  /// No description provided for @controllerCancelInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel invitation?'**
  String get controllerCancelInviteTitle;

  /// No description provided for @controllerCombinedDue.
  ///
  /// In en, this message translates to:
  /// **'Combined outstanding due'**
  String get controllerCombinedDue;

  /// No description provided for @controllerCombinedDueTap.
  ///
  /// In en, this message translates to:
  /// **'Tap to calculate across every store'**
  String get controllerCombinedDueTap;

  /// No description provided for @controllerCreateInvite.
  ///
  /// In en, this message translates to:
  /// **'Create invitation'**
  String get controllerCreateInvite;

  /// No description provided for @controllerCustomersAcrossStores.
  ///
  /// In en, this message translates to:
  /// **'{customers, plural, =1{1 active retail customer} other{{customers} active retail customers}} across {stores, plural, =1{1 store} other{{stores} stores}}'**
  String controllerCustomersAcrossStores(int customers, int stores);

  /// No description provided for @controllerEditDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit wholesaler profile'**
  String get controllerEditDialogTitle;

  /// No description provided for @controllerEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get controllerEditProfile;

  /// No description provided for @controllerEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get controllerEmail;

  /// No description provided for @controllerEmailLockedHelper.
  ///
  /// In en, this message translates to:
  /// **'The authentication email cannot be changed on the free plan.'**
  String get controllerEmailLockedHelper;

  /// No description provided for @controllerFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'{field} is required.'**
  String controllerFieldRequired(String field);

  /// No description provided for @controllerFieldTooLong.
  ///
  /// In en, this message translates to:
  /// **'{field} must be {max} characters or fewer.'**
  String controllerFieldTooLong(String field, int max);

  /// No description provided for @controllerFiguresFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the figures.'**
  String get controllerFiguresFailed;

  /// No description provided for @controllerFiguresLoad.
  ///
  /// In en, this message translates to:
  /// **'Show customers, sales and dues'**
  String get controllerFiguresLoad;

  /// No description provided for @controllerFiguresLoading.
  ///
  /// In en, this message translates to:
  /// **'Calculating…'**
  String get controllerFiguresLoading;

  /// No description provided for @controllerFiguresRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh figures'**
  String get controllerFiguresRefresh;

  /// No description provided for @controllerFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get controllerFilterAll;

  /// No description provided for @controllerHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Approve access, monitor live ledger health and manage every wholesaler from one workspace.'**
  String get controllerHeroSubtitle;

  /// No description provided for @controllerHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'System controller'**
  String get controllerHeroTitle;

  /// No description provided for @controllerInactiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} inactive'**
  String controllerInactiveCount(int count);

  /// No description provided for @controllerInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get controllerInvalidEmail;

  /// No description provided for @controllerInviteCancelled.
  ///
  /// In en, this message translates to:
  /// **'Invitation cancelled.'**
  String get controllerInviteCancelled;

  /// No description provided for @controllerInviteCreated.
  ///
  /// In en, this message translates to:
  /// **'Invitation created for {email}. Ask them to open the app and select \"Complete wholesaler invitation\", then verify that email.'**
  String controllerInviteCreated(String email);

  /// No description provided for @controllerInviteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite a wholesaler'**
  String get controllerInviteDialogTitle;

  /// No description provided for @controllerInviteTip.
  ///
  /// In en, this message translates to:
  /// **'No temporary password needed. The wholesaler sets their own password with this email, then waits for your approval.'**
  String get controllerInviteTip;

  /// No description provided for @controllerInviteWholesaler.
  ///
  /// In en, this message translates to:
  /// **'Invite wholesaler'**
  String get controllerInviteWholesaler;

  /// No description provided for @controllerInvitedOn.
  ///
  /// In en, this message translates to:
  /// **'Invited {date} • waiting for registration'**
  String controllerInvitedOn(String date);

  /// No description provided for @controllerJoinedOn.
  ///
  /// In en, this message translates to:
  /// **'Joined {date}'**
  String controllerJoinedOn(String date);

  /// No description provided for @controllerKeepInvite.
  ///
  /// In en, this message translates to:
  /// **'Keep invitation'**
  String get controllerKeepInvite;

  /// No description provided for @controllerKeepPending.
  ///
  /// In en, this message translates to:
  /// **'Keep pending'**
  String get controllerKeepPending;

  /// No description provided for @controllerLoginEmail.
  ///
  /// In en, this message translates to:
  /// **'Sign-in email'**
  String get controllerLoginEmail;

  /// No description provided for @controllerLoginEmailHelper.
  ///
  /// In en, this message translates to:
  /// **'The wholesaler must register with this exact address.'**
  String get controllerLoginEmailHelper;

  /// No description provided for @controllerManageBusiness.
  ///
  /// In en, this message translates to:
  /// **'Manage {name}'**
  String controllerManageBusiness(String name);

  /// No description provided for @controllerMetricDue.
  ///
  /// In en, this message translates to:
  /// **'Outstanding due'**
  String get controllerMetricDue;

  /// No description provided for @controllerMetricRetailCustomers.
  ///
  /// In en, this message translates to:
  /// **'Retail customers'**
  String get controllerMetricRetailCustomers;

  /// No description provided for @controllerMetricSales.
  ///
  /// In en, this message translates to:
  /// **'Sales recorded'**
  String get controllerMetricSales;

  /// No description provided for @controllerMetricStores.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get controllerMetricStores;

  /// No description provided for @controllerMetricTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get controllerMetricTransactions;

  /// No description provided for @controllerNoAccountsMessage.
  ///
  /// In en, this message translates to:
  /// **'Invite a wholesaler by email. They create their own password, verify the inbox, then you activate the account here.'**
  String get controllerNoAccountsMessage;

  /// No description provided for @controllerNoAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'No wholesaler accounts yet'**
  String get controllerNoAccountsTitle;

  /// No description provided for @controllerNoMatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term or status filter.'**
  String get controllerNoMatchesMessage;

  /// No description provided for @controllerNoMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching accounts'**
  String get controllerNoMatchesTitle;

  /// No description provided for @controllerNoStoreYet.
  ///
  /// In en, this message translates to:
  /// **'No store yet.'**
  String get controllerNoStoreYet;

  /// No description provided for @controllerNotRegisteredYet.
  ///
  /// In en, this message translates to:
  /// **'Not registered yet'**
  String get controllerNotRegisteredYet;

  /// No description provided for @controllerNowActive.
  ///
  /// In en, this message translates to:
  /// **'{name} is now active.'**
  String controllerNowActive(String name);

  /// No description provided for @controllerNowSuspended.
  ///
  /// In en, this message translates to:
  /// **'{name} is now suspended.'**
  String controllerNowSuspended(String name);

  /// No description provided for @controllerOwnerName.
  ///
  /// In en, this message translates to:
  /// **'Owner name'**
  String get controllerOwnerName;

  /// No description provided for @controllerPersonInCharge.
  ///
  /// In en, this message translates to:
  /// **'Person in charge: {name}'**
  String controllerPersonInCharge(String name);

  /// No description provided for @controllerPhoneLength.
  ///
  /// In en, this message translates to:
  /// **'Use a phone number between 7 and 32 characters.'**
  String get controllerPhoneLength;

  /// No description provided for @controllerPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get controllerPhoneNumber;

  /// No description provided for @controllerProfileUpdated.
  ///
  /// In en, this message translates to:
  /// **'{name} updated.'**
  String controllerProfileUpdated(String name);

  /// No description provided for @controllerReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get controllerReactivate;

  /// No description provided for @controllerReactivateStoreMessage.
  ///
  /// In en, this message translates to:
  /// **'{store} can record sales and payments again.'**
  String controllerReactivateStoreMessage(String store);

  /// No description provided for @controllerReactivateStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Reactivate store?'**
  String get controllerReactivateStoreTitle;

  /// No description provided for @controllerReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Duplicate of an existing store'**
  String get controllerReasonHint;

  /// No description provided for @controllerReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get controllerReasonLabel;

  /// No description provided for @controllerRegisteredWholesalers.
  ///
  /// In en, this message translates to:
  /// **'Registered wholesalers'**
  String get controllerRegisteredWholesalers;

  /// No description provided for @controllerReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get controllerReject;

  /// No description provided for @controllerRejectMessage.
  ///
  /// In en, this message translates to:
  /// **'The wholesaler keeps their existing stores. They can correct the details and apply again.'**
  String get controllerRejectMessage;

  /// No description provided for @controllerRejectRequest.
  ///
  /// In en, this message translates to:
  /// **'Reject request'**
  String get controllerRejectRequest;

  /// No description provided for @controllerRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject {store}?'**
  String controllerRejectTitle(String store);

  /// No description provided for @controllerRequestedBy.
  ///
  /// In en, this message translates to:
  /// **'Requested by {name}'**
  String controllerRequestedBy(String name);

  /// No description provided for @controllerResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Send reset email'**
  String get controllerResetConfirm;

  /// No description provided for @controllerResetMessage.
  ///
  /// In en, this message translates to:
  /// **'Firebase sends a secure reset link to {email}. You will not see or choose the new password.'**
  String controllerResetMessage(String email);

  /// No description provided for @controllerResetSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent to {email}.'**
  String controllerResetSent(String email);

  /// No description provided for @controllerResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Send password reset email?'**
  String get controllerResetTitle;

  /// No description provided for @controllerSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get controllerSaveChanges;

  /// No description provided for @controllerSearchLong.
  ///
  /// In en, this message translates to:
  /// **'Search business, owner, email or phone'**
  String get controllerSearchLong;

  /// No description provided for @controllerSearchShort.
  ///
  /// In en, this message translates to:
  /// **'Search wholesalers'**
  String get controllerSearchShort;

  /// No description provided for @controllerSendFirstInvite.
  ///
  /// In en, this message translates to:
  /// **'Send the first invitation'**
  String get controllerSendFirstInvite;

  /// No description provided for @controllerSendPasswordReset.
  ///
  /// In en, this message translates to:
  /// **'Send password reset'**
  String get controllerSendPasswordReset;

  /// No description provided for @controllerSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign out. Check your connection and try again.'**
  String get controllerSignOutFailed;

  /// No description provided for @controllerSignOutMessage.
  ///
  /// In en, this message translates to:
  /// **'You will need your controller credentials to sign back in.'**
  String get controllerSignOutMessage;

  /// No description provided for @controllerSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of the control centre?'**
  String get controllerSignOutTitle;

  /// No description provided for @controllerStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get controllerStatusActive;

  /// No description provided for @controllerStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get controllerStatusPending;

  /// No description provided for @controllerStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get controllerStatusSuspended;

  /// No description provided for @controllerStoreOpened.
  ///
  /// In en, this message translates to:
  /// **'{store} is now open.'**
  String controllerStoreOpened(String store);

  /// No description provided for @controllerStoreRejected.
  ///
  /// In en, this message translates to:
  /// **'{store} was rejected.'**
  String controllerStoreRejected(String store);

  /// No description provided for @controllerStoreRequestsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wholesalers waiting to open another store.'**
  String get controllerStoreRequestsSubtitle;

  /// No description provided for @controllerStoreRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Store approval requests'**
  String get controllerStoreRequestsTitle;

  /// No description provided for @controllerStoresHeading.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get controllerStoresHeading;

  /// No description provided for @controllerSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get controllerSuspend;

  /// No description provided for @controllerSuspendAccount.
  ///
  /// In en, this message translates to:
  /// **'Suspend account'**
  String get controllerSuspendAccount;

  /// No description provided for @controllerSuspendStore.
  ///
  /// In en, this message translates to:
  /// **'Suspend store'**
  String get controllerSuspendStore;

  /// No description provided for @controllerSuspendStoreMessage.
  ///
  /// In en, this message translates to:
  /// **'{store} becomes read only. Its ledger and dues stay visible to the wholesaler, but nothing new can be recorded. Their other stores are unaffected.'**
  String controllerSuspendStoreMessage(String store);

  /// No description provided for @controllerSuspendStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Suspend store?'**
  String get controllerSuspendStoreTitle;

  /// No description provided for @controllerSuspendWholesalerMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} loses access to all business data until you reactivate the account. Nothing is deleted.'**
  String controllerSuspendWholesalerMessage(String name);

  /// No description provided for @controllerSuspendWholesalerTitle.
  ///
  /// In en, this message translates to:
  /// **'Suspend wholesaler?'**
  String get controllerSuspendWholesalerTitle;

  /// No description provided for @controllerTitle.
  ///
  /// In en, this message translates to:
  /// **'Control centre'**
  String get controllerTitle;

  /// No description provided for @controllerUnknownWholesaler.
  ///
  /// In en, this message translates to:
  /// **'Unknown wholesaler'**
  String get controllerUnknownWholesaler;

  /// No description provided for @controllerWaitingActivation.
  ///
  /// In en, this message translates to:
  /// **'{name} is waiting for activation.'**
  String controllerWaitingActivation(String name);

  /// No description provided for @controllerWaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting for approval'**
  String controllerWaitingApproval(int count);

  /// No description provided for @controllerWaitingInvitations.
  ///
  /// In en, this message translates to:
  /// **'Waiting invitations'**
  String get controllerWaitingInvitations;

  /// No description provided for @controllerWaitingInvitationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Registration links that have not been completed yet.'**
  String get controllerWaitingInvitationsSubtitle;

  /// No description provided for @controllerWaitingRegistration.
  ///
  /// In en, this message translates to:
  /// **'Waiting for registration'**
  String get controllerWaitingRegistration;

  /// No description provided for @controllerWholesalerAccounts.
  ///
  /// In en, this message translates to:
  /// **'Wholesaler accounts'**
  String get controllerWholesalerAccounts;

  /// No description provided for @controllerWorkspacePill.
  ///
  /// In en, this message translates to:
  /// **'Controller workspace'**
  String get controllerWorkspacePill;

  /// No description provided for @designAgeBandSemantics.
  ///
  /// In en, this message translates to:
  /// **'{band}: {amount} from {customers}'**
  String designAgeBandSemantics(String band, String amount, String customers);

  /// No description provided for @designAgeOver90.
  ///
  /// In en, this message translates to:
  /// **'Over 90 days'**
  String get designAgeOver90;

  /// No description provided for @designAgeUndated.
  ///
  /// In en, this message translates to:
  /// **'From paper books'**
  String get designAgeUndated;

  /// No description provided for @designAgeUpTo30.
  ///
  /// In en, this message translates to:
  /// **'0–30 days'**
  String get designAgeUpTo30;

  /// No description provided for @designAgeUpTo60.
  ///
  /// In en, this message translates to:
  /// **'31–60 days'**
  String get designAgeUpTo60;

  /// No description provided for @designAgeUpTo90.
  ///
  /// In en, this message translates to:
  /// **'61–90 days'**
  String get designAgeUpTo90;

  /// No description provided for @designAgeingBarSemantics.
  ///
  /// In en, this message translates to:
  /// **'Due ageing: {summary}'**
  String designAgeingBarSemantics(String summary);

  /// No description provided for @designAgeingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Days since each customer last paid. Tap a band to list them.'**
  String get designAgeingSubtitle;

  /// No description provided for @designAgeingTitle.
  ///
  /// In en, this message translates to:
  /// **'Due ageing'**
  String get designAgeingTitle;

  /// No description provided for @designAllTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every entry in this view'**
  String get designAllTimeSubtitle;

  /// No description provided for @designAllTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Since the books opened'**
  String get designAllTimeTitle;

  /// No description provided for @designDueScope.
  ///
  /// In en, this message translates to:
  /// **'Outstanding due · {scope}'**
  String designDueScope(String scope);

  /// No description provided for @designEntriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String designEntriesCount(int count);

  /// No description provided for @designOpenReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get designOpenReports;

  /// No description provided for @designQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get designQuickActions;

  /// No description provided for @designRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind'**
  String get designRemind;

  /// No description provided for @designSeeDues.
  ///
  /// In en, this message translates to:
  /// **'See who owes'**
  String get designSeeDues;

  /// No description provided for @designWeekSemantics.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days: sales {sales}, collected {collected}'**
  String designWeekSemantics(String sales, String collected);

  /// No description provided for @designWeekSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sales and collections by day'**
  String get designWeekSubtitle;

  /// No description provided for @dialogAddCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get dialogAddCustomer;

  /// No description provided for @dialogAddCustomerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only the starred fields are required.'**
  String get dialogAddCustomerSubtitle;

  /// No description provided for @dialogAddPayment.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get dialogAddPayment;

  /// No description provided for @dialogAddSale.
  ///
  /// In en, this message translates to:
  /// **'Add sale'**
  String get dialogAddSale;

  /// amount is already formatted money.
  ///
  /// In en, this message translates to:
  /// **'Advance {amount}'**
  String dialogAdvanceAmount(String amount);

  /// No description provided for @dialogAdvancePaid.
  ///
  /// In en, this message translates to:
  /// **'Advance paid'**
  String get dialogAdvancePaid;

  /// No description provided for @dialogAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get dialogAmount;

  /// No description provided for @dialogAmountAboveZero.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero.'**
  String get dialogAmountAboveZero;

  /// No description provided for @dialogAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That amount looks too large.'**
  String get dialogAmountTooLarge;

  /// No description provided for @dialogBangladeshMobileLength.
  ///
  /// In en, this message translates to:
  /// **'A Bangladeshi mobile number has 11 digits, like 01712345678.'**
  String get dialogBangladeshMobileLength;

  /// No description provided for @dialogBkashNumber.
  ///
  /// In en, this message translates to:
  /// **'bKash number'**
  String get dialogBkashNumber;

  /// No description provided for @dialogBusinessLocation.
  ///
  /// In en, this message translates to:
  /// **'Business location'**
  String get dialogBusinessLocation;

  /// No description provided for @dialogCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get dialogCall;

  /// No description provided for @dialogCallCustomer.
  ///
  /// In en, this message translates to:
  /// **'Call customer'**
  String get dialogCallCustomer;

  /// No description provided for @dialogChangeEntryDate.
  ///
  /// In en, this message translates to:
  /// **'Change entry date'**
  String get dialogChangeEntryDate;

  /// No description provided for @dialogChooseStore.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one store.'**
  String get dialogChooseStore;

  /// No description provided for @dialogChooseStoreForCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one store for this customer.'**
  String get dialogChooseStoreForCustomer;

  /// No description provided for @dialogCloseDialog.
  ///
  /// In en, this message translates to:
  /// **'Close dialog'**
  String get dialogCloseDialog;

  /// amount is already formatted money, e.g. ৳1,200.
  ///
  /// In en, this message translates to:
  /// **'Current due {amount}'**
  String dialogCurrentDue(String amount);

  /// No description provided for @dialogCustomerActions.
  ///
  /// In en, this message translates to:
  /// **'Customer actions'**
  String get dialogCustomerActions;

  /// Section title in the customer form: the customer's own shop.
  ///
  /// In en, this message translates to:
  /// **'Store details'**
  String get dialogCustomerDetailsSection;

  /// No description provided for @dialogCustomerDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customer identity, location and primary contact.'**
  String get dialogCustomerDetailsSubtitle;

  /// No description provided for @dialogCustomerOrShop.
  ///
  /// In en, this message translates to:
  /// **'Customer / shop'**
  String get dialogCustomerOrShop;

  /// No description provided for @dialogDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get dialogDescription;

  /// No description provided for @dialogDescriptionAndDate.
  ///
  /// In en, this message translates to:
  /// **'Description and date'**
  String get dialogDescriptionAndDate;

  /// No description provided for @dialogDescriptionAndDateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a clear reference and confirm when it happened.'**
  String get dialogDescriptionAndDateSubtitle;

  /// No description provided for @dialogDifferentBkashNumber.
  ///
  /// In en, this message translates to:
  /// **'Different bKash number'**
  String get dialogDifferentBkashNumber;

  /// No description provided for @dialogDifferentWhatsappNumber.
  ///
  /// In en, this message translates to:
  /// **'Different WhatsApp number'**
  String get dialogDifferentWhatsappNumber;

  /// No description provided for @dialogDiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get dialogDiscardChanges;

  /// No description provided for @dialogDiscardChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'What you typed in this form will be lost.'**
  String get dialogDiscardChangesMessage;

  /// No description provided for @dialogDiscardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get dialogDiscardChangesTitle;

  /// amount is already formatted money.
  ///
  /// In en, this message translates to:
  /// **'Due {amount}'**
  String dialogDueAmount(String amount);

  /// No description provided for @dialogEditCustomer.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get dialogEditCustomer;

  /// No description provided for @dialogEditCustomerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update the customer profile. The ledger history stays intact.'**
  String get dialogEditCustomerSubtitle;

  /// No description provided for @dialogEditEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get dialogEditEntry;

  /// No description provided for @dialogEditEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Correct this entry in {store}. Totals and balances update automatically.'**
  String dialogEditEntrySubtitle(String store);

  /// No description provided for @dialogEditPayment.
  ///
  /// In en, this message translates to:
  /// **'Edit payment'**
  String get dialogEditPayment;

  /// No description provided for @dialogEditSale.
  ///
  /// In en, this message translates to:
  /// **'Edit sale'**
  String get dialogEditSale;

  /// No description provided for @dialogEntryActions.
  ///
  /// In en, this message translates to:
  /// **'Entry actions'**
  String get dialogEntryActions;

  /// No description provided for @dialogEntryDate.
  ///
  /// In en, this message translates to:
  /// **'Entry date'**
  String get dialogEntryDate;

  /// Screen reader label for the date button.
  ///
  /// In en, this message translates to:
  /// **'Entry date, {date}, {day}. Change date.'**
  String dialogEntryDateSemantics(String date, String day);

  /// No description provided for @dialogEntryDetails.
  ///
  /// In en, this message translates to:
  /// **'Entry details'**
  String get dialogEntryDetails;

  /// No description provided for @dialogEntryDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the entry type, customer and amount.'**
  String get dialogEntryDetailsSubtitle;

  /// No description provided for @dialogEntryType.
  ///
  /// In en, this message translates to:
  /// **'Entry type'**
  String get dialogEntryType;

  /// Validation error; field is a translated field name.
  ///
  /// In en, this message translates to:
  /// **'{field} is required.'**
  String dialogFieldRequired(String field);

  /// No description provided for @dialogFieldTooLong.
  ///
  /// In en, this message translates to:
  /// **'{field} must be under {max} characters.'**
  String dialogFieldTooLong(String field, int max);

  /// No description provided for @dialogFixHighlightedFields.
  ///
  /// In en, this message translates to:
  /// **'Please fix the highlighted fields.'**
  String get dialogFixHighlightedFields;

  /// No description provided for @dialogFullySettled.
  ///
  /// In en, this message translates to:
  /// **'Fully settled'**
  String get dialogFullySettled;

  /// No description provided for @dialogInactiveCustomer.
  ///
  /// In en, this message translates to:
  /// **'{name} (Inactive)'**
  String dialogInactiveCustomer(String name);

  /// No description provided for @dialogInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount.'**
  String get dialogInvalidAmount;

  /// No description provided for @dialogInvalidMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number.'**
  String get dialogInvalidMobileNumber;

  /// No description provided for @dialogKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get dialogKeepEditing;

  /// No description provided for @dialogLedgerReadOnly.
  ///
  /// In en, this message translates to:
  /// **'New entries are not available for this ledger right now.'**
  String get dialogLedgerReadOnly;

  /// No description provided for @dialogLegacyPaymentMethodHelper.
  ///
  /// In en, this message translates to:
  /// **'This saved method will be kept unless you choose another.'**
  String get dialogLegacyPaymentMethodHelper;

  /// No description provided for @dialogMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get dialogMobile;

  /// No description provided for @dialogMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get dialogMobileNumber;

  /// No description provided for @dialogMobileNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a mobile number like 01712345678.'**
  String get dialogMobileNumberHint;

  /// No description provided for @dialogNidOptional.
  ///
  /// In en, this message translates to:
  /// **'NID or other ID (optional)'**
  String get dialogNidOptional;

  /// No description provided for @dialogNoTransactionsMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales and payments recorded for this customer appear here with a running due.'**
  String get dialogNoTransactionsMessage;

  /// No description provided for @dialogNoTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get dialogNoTransactionsTitle;

  /// No description provided for @dialogNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Additional notes (optional)'**
  String get dialogNotesOptional;

  /// No description provided for @dialogNumberTooLong.
  ///
  /// In en, this message translates to:
  /// **'This number is too long.'**
  String get dialogNumberTooLong;

  /// No description provided for @dialogOpeningDue.
  ///
  /// In en, this message translates to:
  /// **'Opening due'**
  String get dialogOpeningDue;

  /// No description provided for @dialogOpeningDueAt.
  ///
  /// In en, this message translates to:
  /// **'Opening due at {store}'**
  String dialogOpeningDueAt(String store);

  /// No description provided for @dialogOpeningDueEditHelper.
  ///
  /// In en, this message translates to:
  /// **'Changing this shifts the balance at {store} only.'**
  String dialogOpeningDueEditHelper(String store);

  /// No description provided for @dialogOpeningDueNewHelper.
  ///
  /// In en, this message translates to:
  /// **'Balance carried over from before WholesaleMate. Applies to {store} only.'**
  String dialogOpeningDueNewHelper(String store);

  /// No description provided for @dialogOpeningDueSuspendedHelper.
  ///
  /// In en, this message translates to:
  /// **'{store} is suspended, so this balance is read-only.'**
  String dialogOpeningDueSuspendedHelper(String store);

  /// No description provided for @dialogOtherInformation.
  ///
  /// In en, this message translates to:
  /// **'Other information'**
  String get dialogOtherInformation;

  /// No description provided for @dialogOtherInformationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Starting balance and optional reference details.'**
  String get dialogOtherInformationSubtitle;

  /// No description provided for @dialogOutstandingDue.
  ///
  /// In en, this message translates to:
  /// **'Outstanding due'**
  String get dialogOutstandingDue;

  /// No description provided for @dialogOwnerName.
  ///
  /// In en, this message translates to:
  /// **'Owner name'**
  String get dialogOwnerName;

  /// No description provided for @dialogPayFullDue.
  ///
  /// In en, this message translates to:
  /// **'Pay full due'**
  String get dialogPayFullDue;

  /// No description provided for @dialogPaymentContacts.
  ///
  /// In en, this message translates to:
  /// **'Payment contacts'**
  String get dialogPaymentContacts;

  /// No description provided for @dialogPaymentContactsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional numbers used for payment and reminders.'**
  String get dialogPaymentContactsSubtitle;

  /// No description provided for @dialogPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get dialogPaymentMethod;

  /// Display label only; the stored value stays 'Bank transfer'.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get dialogPaymentMethodBankTransfer;

  /// Display label only; the stored value stays 'Cash'.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get dialogPaymentMethodCash;

  /// Display label only; the stored value stays 'Cheque'.
  ///
  /// In en, this message translates to:
  /// **'Cheque'**
  String get dialogPaymentMethodCheque;

  /// Display label only; the stored value stays 'Other'.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get dialogPaymentMethodOther;

  /// Default description prefilled for a new payment; the user can edit it and it is saved as typed.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get dialogPaymentReceived;

  /// No description provided for @dialogPersonInCharge.
  ///
  /// In en, this message translates to:
  /// **'Person in charge'**
  String get dialogPersonInCharge;

  /// No description provided for @dialogPhoneTooManyDigits.
  ///
  /// In en, this message translates to:
  /// **'Too many digits. Check the number and try again.'**
  String get dialogPhoneTooManyDigits;

  /// No description provided for @dialogPickStoreMessage.
  ///
  /// In en, this message translates to:
  /// **'This customer buys from {count} of your stores. Each store keeps its own ledger.'**
  String dialogPickStoreMessage(int count);

  /// No description provided for @dialogProductDescription.
  ///
  /// In en, this message translates to:
  /// **'Product description'**
  String get dialogProductDescription;

  /// No description provided for @dialogProductDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Example: RFL mug × 20'**
  String get dialogProductDescriptionHint;

  /// No description provided for @dialogQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get dialogQuickAdd;

  /// No description provided for @dialogRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get dialogRecordPayment;

  /// No description provided for @dialogRecordPaymentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reduces the balance at {store}.'**
  String dialogRecordPaymentSubtitle(String store);

  /// No description provided for @dialogRecordPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Record a payment'**
  String get dialogRecordPaymentTitle;

  /// No description provided for @dialogRecordSale.
  ///
  /// In en, this message translates to:
  /// **'Record sale'**
  String get dialogRecordSale;

  /// No description provided for @dialogRecordSaleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adds the amount to the balance at {store}.'**
  String dialogRecordSaleSubtitle(String store);

  /// No description provided for @dialogRecordSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Record a sale'**
  String get dialogRecordSaleTitle;

  /// Saved as a sale's description when the field is left blank.
  ///
  /// In en, this message translates to:
  /// **'Goods sold'**
  String get dialogSaleDefaultDescription;

  /// No description provided for @dialogSameAsPrimaryNumber.
  ///
  /// In en, this message translates to:
  /// **'Same as the primary mobile number'**
  String get dialogSameAsPrimaryNumber;

  /// No description provided for @dialogSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get dialogSaveChanges;

  /// No description provided for @dialogSelectCustomer.
  ///
  /// In en, this message translates to:
  /// **'Select a customer.'**
  String get dialogSelectCustomer;

  /// No description provided for @dialogSelectShop.
  ///
  /// In en, this message translates to:
  /// **'Select a customer'**
  String get dialogSelectShop;

  /// No description provided for @dialogSendReminder.
  ///
  /// In en, this message translates to:
  /// **'Send reminder'**
  String get dialogSendReminder;

  /// No description provided for @dialogSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get dialogSendRequest;

  /// No description provided for @dialogShareStatement.
  ///
  /// In en, this message translates to:
  /// **'Share statement'**
  String get dialogShareStatement;

  /// No description provided for @dialogShopName.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get dialogShopName;

  /// No description provided for @dialogStoreAlreadyCustomer.
  ///
  /// In en, this message translates to:
  /// **'Already a customer here'**
  String get dialogStoreAlreadyCustomer;

  /// No description provided for @dialogStoreLocation.
  ///
  /// In en, this message translates to:
  /// **'Store location'**
  String get dialogStoreLocation;

  /// No description provided for @dialogStoreMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Store mobile number'**
  String get dialogStoreMobileNumber;

  /// Field name; also used inside validation messages.
  ///
  /// In en, this message translates to:
  /// **'Store name'**
  String get dialogStoreName;

  /// Example store name shown as a placeholder in the store request form.
  ///
  /// In en, this message translates to:
  /// **'Khan Glass'**
  String get dialogStoreNameHint;

  /// No description provided for @dialogStoreNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked yet'**
  String get dialogStoreNotLinked;

  /// No description provided for @dialogStoreRemovedEarlier.
  ///
  /// In en, this message translates to:
  /// **'Removed earlier — tick to restore'**
  String get dialogStoreRemovedEarlier;

  /// Section title in the new-store request form.
  ///
  /// In en, this message translates to:
  /// **'Store details'**
  String get dialogStoreRequestDetails;

  /// No description provided for @dialogStoreRequestDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What the controller needs to approve the store.'**
  String get dialogStoreRequestDetailsSubtitle;

  /// No description provided for @dialogStoreRequestNotes.
  ///
  /// In en, this message translates to:
  /// **'Anything the controller should know (optional)'**
  String get dialogStoreRequestNotes;

  /// No description provided for @dialogStoreRequestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your controller reviews this before the store opens.'**
  String get dialogStoreRequestSubtitle;

  /// No description provided for @dialogStoreRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Request a new store'**
  String get dialogStoreRequestTitle;

  /// business is the wholesaler's own business name.
  ///
  /// In en, this message translates to:
  /// **'This store will sit under {business} and keep its own customers, ledger and dues.'**
  String dialogStoreRequestUmbrella(String business);

  /// No description provided for @dialogStoreSuspendedPaused.
  ///
  /// In en, this message translates to:
  /// **'Suspended — assignments are paused'**
  String get dialogStoreSuspendedPaused;

  /// No description provided for @dialogStoreSuspendedReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Suspended • read only'**
  String get dialogStoreSuspendedReadOnly;

  /// No description provided for @dialogStoresSection.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get dialogStoresSection;

  /// No description provided for @dialogStoresSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which of your stores does this customer buy from? Each store keeps its own ledger, dues and history.'**
  String get dialogStoresSectionSubtitle;

  /// No description provided for @dialogTextTooLong.
  ///
  /// In en, this message translates to:
  /// **'This must be under {max} characters.'**
  String dialogTextTooLong(int max);

  /// No description provided for @dialogTooManyDecimals.
  ///
  /// In en, this message translates to:
  /// **'Use no more than 2 decimal places.'**
  String get dialogTooManyDecimals;

  /// No description provided for @dialogTotalReceived.
  ///
  /// In en, this message translates to:
  /// **'Total received'**
  String get dialogTotalReceived;

  /// No description provided for @dialogTotalSales.
  ///
  /// In en, this message translates to:
  /// **'Total sales'**
  String get dialogTotalSales;

  /// No description provided for @dialogTransactionHistory.
  ///
  /// In en, this message translates to:
  /// **'Transaction history'**
  String get dialogTransactionHistory;

  /// No description provided for @dialogWhatsappNumber.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp number'**
  String get dialogWhatsappNumber;

  /// Compact amount in crore (10,000,000). Only used in Bangla.
  ///
  /// In en, this message translates to:
  /// **'{amount} crore'**
  String fmtCrore(String amount);

  /// WhatsApp message to a customer who owes money. The English text is romanised Bangla on purpose. {closing} is fmtReminderThanks or fmtReminderThanksSigned.
  ///
  /// In en, this message translates to:
  /// **'Assalamualaikum {ownerName} bhai,\n\nApnar kache amar {amount} taka pawna ache. Doya kore payment korar bebostha korben.\n\n{closing}'**
  String fmtDueReminder(String ownerName, String amount, String closing);

  /// Compact amount in lakh (100,000). Only used in Bangla.
  ///
  /// In en, this message translates to:
  /// **'{amount} lakh'**
  String fmtLakh(String amount);

  /// Message confirming a recorded sale or payment. The English text is romanised Bangla on purpose, like fmtDueReminder.
  ///
  /// In en, this message translates to:
  /// **'Assalamualaikum {ownerName} bhai,\n\n{body}\n{balance}\n\n{closing}'**
  String fmtReceipt(
      String ownerName, String body, String balance, String closing);

  /// No description provided for @fmtReceiptBalanceAdvance.
  ///
  /// In en, this message translates to:
  /// **'Ekhon apnar ogrim joma {amount}.'**
  String fmtReceiptBalanceAdvance(String amount);

  /// No description provided for @fmtReceiptBalanceDue.
  ///
  /// In en, this message translates to:
  /// **'Ekhon apnar baki {amount}.'**
  String fmtReceiptBalanceDue(String amount);

  /// No description provided for @fmtReceiptBalanceSettled.
  ///
  /// In en, this message translates to:
  /// **'Apnar hisab porishodh, kono baki nei.'**
  String get fmtReceiptBalanceSettled;

  /// No description provided for @fmtReceiptPayment.
  ///
  /// In en, this message translates to:
  /// **'{date} tarikhe apnar kach theke {amount} joma peyechi.'**
  String fmtReceiptPayment(String date, String amount);

  /// No description provided for @fmtReceiptPaymentBy.
  ///
  /// In en, this message translates to:
  /// **'{date} tarikhe apnar kach theke {amount} joma peyechi ({method}).'**
  String fmtReceiptPaymentBy(String date, String amount, String method);

  /// No description provided for @fmtReceiptSale.
  ///
  /// In en, this message translates to:
  /// **'{date} tarikhe apnar hisabe {amount} bikri lekha hoyeche.'**
  String fmtReceiptSale(String date, String amount);

  /// No description provided for @fmtReminderThanks.
  ///
  /// In en, this message translates to:
  /// **'Dhonnobad.'**
  String get fmtReminderThanks;

  /// No description provided for @fmtReminderThanksSigned.
  ///
  /// In en, this message translates to:
  /// **'Dhonnobad,\n\n{signature}'**
  String fmtReminderThanksSigned(String signature);

  /// No description provided for @homeAccountMenu.
  ///
  /// In en, this message translates to:
  /// **'Account menu'**
  String get homeAccountMenu;

  /// No description provided for @homeAccountingCalculator.
  ///
  /// In en, this message translates to:
  /// **'Accounting calculator'**
  String get homeAccountingCalculator;

  /// No description provided for @homeAccountsNeedCollection.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active account needs collection} other{{count} active accounts need collection}}'**
  String homeAccountsNeedCollection(int count);

  /// No description provided for @homeAccountsNeedingAttention.
  ///
  /// In en, this message translates to:
  /// **'Accounts needing attention'**
  String get homeAccountsNeedingAttention;

  /// No description provided for @homeAccountsWithOpenBalance.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account has an open balance} other{{count} accounts have an open balance}}'**
  String homeAccountsWithOpenBalance(int count);

  /// No description provided for @homeAcrossStores.
  ///
  /// In en, this message translates to:
  /// **'Across {count} stores'**
  String homeAcrossStores(int count);

  /// No description provided for @homeActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String homeActiveCount(int count);

  /// No description provided for @homeActiveCustomerBalances.
  ///
  /// In en, this message translates to:
  /// **'Active customer balances'**
  String get homeActiveCustomerBalances;

  /// No description provided for @homeActiveInactiveCount.
  ///
  /// In en, this message translates to:
  /// **'{active} active • {inactive} inactive'**
  String homeActiveInactiveCount(int active, int inactive);

  /// No description provided for @homeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get homeAdd;

  /// No description provided for @homeAddCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get homeAddCustomer;

  /// No description provided for @homeAddCustomerFirst.
  ///
  /// In en, this message translates to:
  /// **'Add a customer before recording a transaction.'**
  String get homeAddCustomerFirst;

  /// No description provided for @homeAddFirstCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add your first customer'**
  String get homeAddFirstCustomer;

  /// No description provided for @homeAddsToBalance.
  ///
  /// In en, this message translates to:
  /// **'Adds to the customer balance'**
  String get homeAddsToBalance;

  /// No description provided for @homeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homeAll;

  /// No description provided for @homeAllBalancesSettled.
  ///
  /// In en, this message translates to:
  /// **'All active customer balances are settled'**
  String get homeAllBalancesSettled;

  /// No description provided for @homeAllStores.
  ///
  /// In en, this message translates to:
  /// **'All stores'**
  String get homeAllStores;

  /// No description provided for @homeAllStoresSuspendedMessage.
  ///
  /// In en, this message translates to:
  /// **'Contact your controller to reactivate a store. You can still open a suspended store from the switcher to review its ledger and dues.'**
  String get homeAllStoresSuspendedMessage;

  /// No description provided for @homeAllStoresSuspendedTitle.
  ///
  /// In en, this message translates to:
  /// **'All stores are suspended'**
  String get homeAllStoresSuspendedTitle;

  /// No description provided for @homeAllStoresSuspendedWrite.
  ///
  /// In en, this message translates to:
  /// **'Every one of your stores is suspended. Contact your controller to reactivate one before recording anything.'**
  String get homeAllStoresSuspendedWrite;

  /// No description provided for @homeAllSuspendedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every store is currently suspended'**
  String get homeAllSuspendedSubtitle;

  /// No description provided for @homeAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get homeAnyDate;

  /// No description provided for @homeAppLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get homeAppLock;

  /// No description provided for @homeApplyAgain.
  ///
  /// In en, this message translates to:
  /// **'Apply again'**
  String get homeApplyAgain;

  /// No description provided for @homeBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'{label} balance'**
  String homeBalanceLabel(String label);

  /// No description provided for @homeBusinessOverview.
  ///
  /// In en, this message translates to:
  /// **'Business overview'**
  String get homeBusinessOverview;

  /// No description provided for @homeBusinessReceivables.
  ///
  /// In en, this message translates to:
  /// **'{business} outstanding due'**
  String homeBusinessReceivables(String business);

  /// No description provided for @homeCallOwner.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String homeCallOwner(String name);

  /// No description provided for @homeChangePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get homeChangePassword;

  /// No description provided for @homeChangePasswordMessage.
  ///
  /// In en, this message translates to:
  /// **'We will email a secure link to {email}. Open it to choose a new password.'**
  String homeChangePasswordMessage(String email);

  /// No description provided for @homeChooseAllHint.
  ///
  /// In en, this message translates to:
  /// **'Choose All to return to your complete customer list.'**
  String get homeChooseAllHint;

  /// No description provided for @homeChooseStoreFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose which store this belongs to first.'**
  String get homeChooseStoreFirst;

  /// No description provided for @homeChooseStoreForEntry.
  ///
  /// In en, this message translates to:
  /// **'Each store keeps its own ledger. Choose the store this entry belongs to.'**
  String get homeChooseStoreForEntry;

  /// No description provided for @homeChooseWhatToRecord.
  ///
  /// In en, this message translates to:
  /// **'Choose what you want to record.'**
  String get homeChooseWhatToRecord;

  /// No description provided for @homeClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get homeClearFilters;

  /// No description provided for @homeCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get homeCollect;

  /// No description provided for @homeCollectStoreSuspended.
  ///
  /// In en, this message translates to:
  /// **'This store is suspended, so payments cannot be recorded'**
  String get homeCollectStoreSuspended;

  /// No description provided for @homeCombined.
  ///
  /// In en, this message translates to:
  /// **'Combined'**
  String get homeCombined;

  /// No description provided for @homeCombinedDue.
  ///
  /// In en, this message translates to:
  /// **'Combined due'**
  String get homeCombinedDue;

  /// No description provided for @homeCombinedView.
  ///
  /// In en, this message translates to:
  /// **'Combined view of {count} active stores'**
  String homeCombinedView(int count);

  /// No description provided for @homeControllerReviewsFirst.
  ///
  /// In en, this message translates to:
  /// **'Your controller reviews it first'**
  String get homeControllerReviewsFirst;

  /// No description provided for @homeCouldNotOpenWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp.'**
  String get homeCouldNotOpenWhatsApp;

  /// No description provided for @homeCouldNotRecordTransaction.
  ///
  /// In en, this message translates to:
  /// **'Could not record the transaction.'**
  String get homeCouldNotRecordTransaction;

  /// No description provided for @homeCouldNotSaveCustomer.
  ///
  /// In en, this message translates to:
  /// **'Could not save the customer.'**
  String get homeCouldNotSaveCustomer;

  /// No description provided for @homeCouldNotSendStoreRequest.
  ///
  /// In en, this message translates to:
  /// **'Could not send the store request.'**
  String get homeCouldNotSendStoreRequest;

  /// No description provided for @homeCouldNotStartCall.
  ///
  /// In en, this message translates to:
  /// **'Could not start the call.'**
  String get homeCouldNotStartCall;

  /// No description provided for @homeCouldNotUndoStatus.
  ///
  /// In en, this message translates to:
  /// **'Could not undo the customer status change.'**
  String get homeCouldNotUndoStatus;

  /// No description provided for @homeCouldNotUpdateCustomerStatus.
  ///
  /// In en, this message translates to:
  /// **'Could not update the customer status.'**
  String get homeCouldNotUpdateCustomerStatus;

  /// No description provided for @homeCouldNotUpdateEntry.
  ///
  /// In en, this message translates to:
  /// **'Could not update the entry.'**
  String get homeCouldNotUpdateEntry;

  /// No description provided for @homeCurrentStore.
  ///
  /// In en, this message translates to:
  /// **'Current store'**
  String get homeCurrentStore;

  /// No description provided for @homeCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range…'**
  String get homeCustomRange;

  /// No description provided for @homeCustomerActions.
  ///
  /// In en, this message translates to:
  /// **'Customer actions'**
  String get homeCustomerActions;

  /// No description provided for @homeCustomerActiveAgain.
  ///
  /// In en, this message translates to:
  /// **'{shop} is active again.'**
  String homeCustomerActiveAgain(String shop);

  /// No description provided for @homeCustomerAddedToStore.
  ///
  /// In en, this message translates to:
  /// **'{shop} added to {store}.'**
  String homeCustomerAddedToStore(String shop, String store);

  /// No description provided for @homeCustomerAddedToStores.
  ///
  /// In en, this message translates to:
  /// **'{shop} added to {count} stores.'**
  String homeCustomerAddedToStores(String shop, int count);

  /// No description provided for @homeCustomerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer} other{{count} customers}}'**
  String homeCustomerCount(int count);

  /// No description provided for @homeCustomerMarkedInactive.
  ///
  /// In en, this message translates to:
  /// **'{shop} marked inactive.'**
  String homeCustomerMarkedInactive(String shop);

  /// No description provided for @homeCustomerSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'{shop} is saved on this device and will sync when the connection is back.'**
  String homeCustomerSavedOffline(String shop);

  /// No description provided for @homeCustomerStatusChangedOffline.
  ///
  /// In en, this message translates to:
  /// **'{shop} is changed on this device only and will sync when the connection is back.'**
  String homeCustomerStatusChangedOffline(String shop);

  /// No description provided for @homeCustomerStatusRestored.
  ///
  /// In en, this message translates to:
  /// **'{shop} status restored.'**
  String homeCustomerStatusRestored(String shop);

  /// No description provided for @homeCustomerStatusRestoredOffline.
  ///
  /// In en, this message translates to:
  /// **'{shop} status is restored on this device only and will sync when the connection is back.'**
  String homeCustomerStatusRestoredOffline(String shop);

  /// No description provided for @homeCustomerUpdated.
  ///
  /// In en, this message translates to:
  /// **'{shop} updated.'**
  String homeCustomerUpdated(String shop);

  /// No description provided for @homeCustomerUpdatedOffline.
  ///
  /// In en, this message translates to:
  /// **'{shop} is updated on this device only and will sync when the connection is back.'**
  String homeCustomerUpdatedOffline(String shop);

  /// No description provided for @homeCustomerUpdatedRemoved.
  ///
  /// In en, this message translates to:
  /// **'{shop} updated and removed from {count, plural, =1{1 store} other{{count} stores}}. Their history there is kept.'**
  String homeCustomerUpdatedRemoved(String shop, int count);

  /// No description provided for @homeCustomersEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add the retailers you supply on credit'**
  String get homeCustomersEmptySubtitle;

  /// No description provided for @homeCustomersWithOpenBalance.
  ///
  /// In en, this message translates to:
  /// **'{count} with an open balance'**
  String homeCustomersWithOpenBalance(int count);

  /// No description provided for @homeDashboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{scope} • live ledger totals'**
  String homeDashboardSubtitle(String scope);

  /// No description provided for @homeDashboardSubtitleWithShop.
  ///
  /// In en, this message translates to:
  /// **'{shop} • {scope} • live ledger totals'**
  String homeDashboardSubtitleWithShop(String shop, String scope);

  /// No description provided for @homeDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get homeDeleteAccount;

  /// No description provided for @homeDeletedCustomer.
  ///
  /// In en, this message translates to:
  /// **'Deleted customer'**
  String get homeDeletedCustomer;

  /// No description provided for @homeDueManagement.
  ///
  /// In en, this message translates to:
  /// **'Due management'**
  String get homeDueManagement;

  /// No description provided for @homeDuePausedAtStores.
  ///
  /// In en, this message translates to:
  /// **'{shop}\'s due is at {stores}, which is not taking new entries for them. Re-add them to that store, or wait for it to be reactivated, to record the payment.'**
  String homeDuePausedAtStores(String shop, String stores);

  /// No description provided for @homeDueSharePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of total due'**
  String homeDueSharePercent(String percent);

  /// No description provided for @homeDueShareSemantics.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent of total outstanding due'**
  String homeDueShareSemantics(String percent);

  /// No description provided for @homeDueShownSummary.
  ///
  /// In en, this message translates to:
  /// **'{amount} shown • {count} accounts with a balance'**
  String homeDueShownSummary(String amount, int count);

  /// No description provided for @homeDuesEmptyAllSettled.
  ///
  /// In en, this message translates to:
  /// **'Every customer has settled up. Balances appear here automatically when a credit sale is recorded.'**
  String get homeDuesEmptyAllSettled;

  /// No description provided for @homeDuesEmptyInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Active customers are settled. Use Include inactive above to review archived balances.'**
  String get homeDuesEmptyInactiveHint;

  /// No description provided for @homeDuesEmptyNoCustomers.
  ///
  /// In en, this message translates to:
  /// **'Add customers and record sales to start tracking dues.'**
  String get homeDuesEmptyNoCustomers;

  /// No description provided for @homeDuesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Active customer balances and reminders'**
  String get homeDuesSubtitle;

  /// No description provided for @homeDuesSubtitleAll.
  ///
  /// In en, this message translates to:
  /// **'Active and inactive customer balances'**
  String get homeDuesSubtitleAll;

  /// No description provided for @homeEditCustomer.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get homeEditCustomer;

  /// No description provided for @homeEntryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String homeEntryCount(int count);

  /// No description provided for @homeEntrySavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Entry saved on this device only. It will sync to the server when the connection is back.'**
  String get homeEntrySavedOffline;

  /// No description provided for @homeEntryStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The store this entry belongs to is no longer available.'**
  String get homeEntryStoreUnavailable;

  /// No description provided for @homeEntryUpdated.
  ///
  /// In en, this message translates to:
  /// **'Entry updated. All balances have been recalculated.'**
  String get homeEntryUpdated;

  /// No description provided for @homeEntryUpdatedOffline.
  ///
  /// In en, this message translates to:
  /// **'Entry updated on this device only. It will sync to the server when the connection is back.'**
  String get homeEntryUpdatedOffline;

  /// No description provided for @homeEveryoneSettled.
  ///
  /// In en, this message translates to:
  /// **'Every customer is settled up.'**
  String get homeEveryoneSettled;

  /// No description provided for @homeExportCustomersCsv.
  ///
  /// In en, this message translates to:
  /// **'Export customers as CSV'**
  String get homeExportCustomersCsv;

  /// No description provided for @homeExportEntriesCsv.
  ///
  /// In en, this message translates to:
  /// **'Export entries as CSV'**
  String get homeExportEntriesCsv;

  /// Stands in for a store name that is no longer known, inside homeCustomerAddedToStore.
  ///
  /// In en, this message translates to:
  /// **'the store'**
  String get homeFallbackStoreName;

  /// No description provided for @homeFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Active ({count})'**
  String homeFilterActive(int count);

  /// No description provided for @homeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String homeFilterAll(int count);

  /// No description provided for @homeFilterInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive ({count})'**
  String homeFilterInactive(int count);

  /// No description provided for @homeFiltered.
  ///
  /// In en, this message translates to:
  /// **'FILTERED'**
  String get homeFiltered;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String homeGreetingAfternoon(String name);

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String homeGreetingEvening(String name);

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String homeGreetingMorning(String name);

  /// No description provided for @homeHeldAdvance.
  ///
  /// In en, this message translates to:
  /// **'{amount} advance'**
  String homeHeldAdvance(String amount);

  /// No description provided for @homeHeldBoth.
  ///
  /// In en, this message translates to:
  /// **'{due} and {advance}'**
  String homeHeldBoth(String due, String advance);

  /// No description provided for @homeHeldDue.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String homeHeldDue(String amount);

  /// No description provided for @homeHighestDues.
  ///
  /// In en, this message translates to:
  /// **'Highest dues'**
  String get homeHighestDues;

  /// No description provided for @homeInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get homeInactive;

  /// No description provided for @homeIncludeInactive.
  ///
  /// In en, this message translates to:
  /// **'Include inactive ({count})'**
  String homeIncludeInactive(int count);

  /// No description provided for @homeLastPaid.
  ///
  /// In en, this message translates to:
  /// **'Last paid {date}'**
  String homeLastPaid(String date);

  /// No description provided for @homeLastPaidWithAge.
  ///
  /// In en, this message translates to:
  /// **'Last paid {date} · {days} days ago'**
  String homeLastPaidWithAge(String date, String days);

  /// No description provided for @homeLatestActivity.
  ///
  /// In en, this message translates to:
  /// **'Latest ledger activity'**
  String get homeLatestActivity;

  /// No description provided for @homeLedgerAction.
  ///
  /// In en, this message translates to:
  /// **'Ledger'**
  String get homeLedgerAction;

  /// No description provided for @homeLedgerCustomerInactive.
  ///
  /// In en, this message translates to:
  /// **'This customer is inactive. Reactivate them in Customers before adding an entry.'**
  String get homeLedgerCustomerInactive;

  /// No description provided for @homeLedgerCustomerUnassigned.
  ///
  /// In en, this message translates to:
  /// **'{shop} is no longer assigned to {store}. Reactivate the store assignment before adding entries.'**
  String homeLedgerCustomerUnassigned(String shop, String store);

  /// No description provided for @homeLedgerStoreSuspended.
  ///
  /// In en, this message translates to:
  /// **'{store} is suspended. Its history is available, but ledger changes are paused.'**
  String homeLedgerStoreSuspended(String store);

  /// No description provided for @homeLiveSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Live snapshot'**
  String get homeLiveSnapshot;

  /// No description provided for @homeMarkInactive.
  ///
  /// In en, this message translates to:
  /// **'Mark inactive'**
  String get homeMarkInactive;

  /// No description provided for @homeMarkInactiveMessage.
  ///
  /// In en, this message translates to:
  /// **'They will be removed from dashboard totals and activity in every store. You can reactivate them anytime from Customers.'**
  String get homeMarkInactiveMessage;

  /// No description provided for @homeMarkInactiveMessageWithBalance.
  ///
  /// In en, this message translates to:
  /// **'They will be removed from dashboard totals and activity in every store. Their {balances} and full history will be kept. You can reactivate them anytime from Customers.'**
  String homeMarkInactiveMessageWithBalance(String balances);

  /// No description provided for @homeMarkInactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark {shop} inactive?'**
  String homeMarkInactiveTitle(String shop);

  /// No description provided for @homeMoveEntryMessage.
  ///
  /// In en, this message translates to:
  /// **'Changing the customer or entry type recalculates both affected balances immediately.'**
  String get homeMoveEntryMessage;

  /// No description provided for @homeMoveEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Move this ledger entry?'**
  String get homeMoveEntryTitle;

  /// No description provided for @homeNeverPaidWithAge.
  ///
  /// In en, this message translates to:
  /// **'No payment yet · owing for {days} days'**
  String homeNeverPaidWithAge(String days);

  /// No description provided for @homeNewEntry.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get homeNewEntry;

  /// No description provided for @homeNewLedgerEntry.
  ///
  /// In en, this message translates to:
  /// **'New ledger entry'**
  String get homeNewLedgerEntry;

  /// No description provided for @homeNoActiveCustomerInStore.
  ///
  /// In en, this message translates to:
  /// **'No active customer belongs to {store} yet.'**
  String homeNoActiveCustomerInStore(String store);

  /// No description provided for @homeNoActiveOutstandingDues.
  ///
  /// In en, this message translates to:
  /// **'No active outstanding dues'**
  String get homeNoActiveOutstandingDues;

  /// No description provided for @homeNoActiveStores.
  ///
  /// In en, this message translates to:
  /// **'No active stores yet.'**
  String get homeNoActiveStores;

  /// No description provided for @homeNoCustomersInView.
  ///
  /// In en, this message translates to:
  /// **'No customers in this view'**
  String get homeNoCustomersInView;

  /// No description provided for @homeNoCustomersMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the retailers you supply. Their sales, payments and dues are tracked automatically.'**
  String get homeNoCustomersMessage;

  /// No description provided for @homeNoCustomersYet.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get homeNoCustomersYet;

  /// No description provided for @homeNoDueToCollectHere.
  ///
  /// In en, this message translates to:
  /// **'{shop} has no outstanding due to collect here.'**
  String homeNoDueToCollectHere(String shop);

  /// No description provided for @homeNoInactiveCustomers.
  ///
  /// In en, this message translates to:
  /// **'No inactive customers'**
  String get homeNoInactiveCustomers;

  /// No description provided for @homeNoMatchingCustomers.
  ///
  /// In en, this message translates to:
  /// **'No matching customers'**
  String get homeNoMatchingCustomers;

  /// No description provided for @homeNoMatchingEntries.
  ///
  /// In en, this message translates to:
  /// **'No matching entries'**
  String get homeNoMatchingEntries;

  /// No description provided for @homeNoMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'No mobile number saved for this customer.'**
  String get homeNoMobileNumber;

  /// No description provided for @homeNoOutstandingDues.
  ///
  /// In en, this message translates to:
  /// **'No outstanding dues'**
  String get homeNoOutstandingDues;

  /// No description provided for @homeNoStoreApproved.
  ///
  /// In en, this message translates to:
  /// **'No store has been approved for your account yet.'**
  String get homeNoStoreApproved;

  /// No description provided for @homeNoStoreMessage.
  ///
  /// In en, this message translates to:
  /// **'Customers, sales and dues all belong to a store. Request one and your controller will review it.'**
  String get homeNoStoreMessage;

  /// No description provided for @homeNoStoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready — it just needs a store'**
  String get homeNoStoreSubtitle;

  /// No description provided for @homeNoStoreYet.
  ///
  /// In en, this message translates to:
  /// **'No store yet'**
  String get homeNoStoreYet;

  /// No description provided for @homeNoTransactionsMessage.
  ///
  /// In en, this message translates to:
  /// **'Record a credit sale or a collection and it appears here instantly.'**
  String get homeNoTransactionsMessage;

  /// No description provided for @homeNoTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get homeNoTransactionsTitle;

  /// No description provided for @homeNoTransactionsYet.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get homeNoTransactionsYet;

  /// No description provided for @homeOfflineChangeRejected.
  ///
  /// In en, this message translates to:
  /// **'A change saved while offline was rejected and has been rolled back. {reason}'**
  String homeOfflineChangeRejected(String reason);

  /// No description provided for @homeOutstandingDue.
  ///
  /// In en, this message translates to:
  /// **'Outstanding due'**
  String get homeOutstandingDue;

  /// No description provided for @homeOutstandingReceivables.
  ///
  /// In en, this message translates to:
  /// **'Outstanding due'**
  String get homeOutstandingReceivables;

  /// No description provided for @homePasswordLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Password link sent to {email}. Check the inbox and spam folder.'**
  String homePasswordLinkSent(String email);

  /// No description provided for @homePaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment of {amount} recorded.'**
  String homePaymentRecorded(String amount);

  /// No description provided for @homePlusAdvance.
  ///
  /// In en, this message translates to:
  /// **'+ {amount} advance'**
  String homePlusAdvance(String amount);

  /// No description provided for @homePrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get homePrivacyPolicy;

  /// No description provided for @homeReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get homeReactivate;

  /// No description provided for @homeReactivateBeforeCollecting.
  ///
  /// In en, this message translates to:
  /// **'Reactivate this customer before collecting'**
  String get homeReactivateBeforeCollecting;

  /// No description provided for @homeReactivateBeforeEntry.
  ///
  /// In en, this message translates to:
  /// **'Reactivate {shop} before recording a new entry.'**
  String homeReactivateBeforeEntry(String shop);

  /// No description provided for @homeReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get homeReceived;

  /// No description provided for @homeReceivedAmount.
  ///
  /// In en, this message translates to:
  /// **'received {amount}'**
  String homeReceivedAmount(String amount);

  /// No description provided for @homeRecentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent entries'**
  String get homeRecentTransactions;

  /// No description provided for @homeRecordAPayment.
  ///
  /// In en, this message translates to:
  /// **'Record a payment'**
  String get homeRecordAPayment;

  /// No description provided for @homeRecordFirstSale.
  ///
  /// In en, this message translates to:
  /// **'Record the first sale'**
  String get homeRecordFirstSale;

  /// No description provided for @homeRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get homeRecordPayment;

  /// No description provided for @homeRecordSale.
  ///
  /// In en, this message translates to:
  /// **'Record sale'**
  String get homeRecordSale;

  /// No description provided for @homeReducesBalance.
  ///
  /// In en, this message translates to:
  /// **'Reduces the customer balance'**
  String get homeReducesBalance;

  /// No description provided for @homeRejectionReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String homeRejectionReason(String reason);

  /// No description provided for @homeReportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{scope} · sales, collections and follow-ups'**
  String homeReportsSubtitle(String scope);

  /// No description provided for @homeRequestNewStore.
  ///
  /// In en, this message translates to:
  /// **'Request a new store'**
  String get homeRequestNewStore;

  /// No description provided for @homeRequestStore.
  ///
  /// In en, this message translates to:
  /// **'Request a store'**
  String get homeRequestStore;

  /// No description provided for @homeSaleRecorded.
  ///
  /// In en, this message translates to:
  /// **'Sale of {amount} recorded.'**
  String homeSaleRecorded(String amount);

  /// No description provided for @homeSalesAmount.
  ///
  /// In en, this message translates to:
  /// **'sales {amount}'**
  String homeSalesAmount(String amount);

  /// No description provided for @homeSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get homeSaveChanges;

  /// No description provided for @homeSearchCustomers.
  ///
  /// In en, this message translates to:
  /// **'Search customers'**
  String get homeSearchCustomers;

  /// No description provided for @homeSearchCustomersHint.
  ///
  /// In en, this message translates to:
  /// **'Search shop, owner, mobile or location'**
  String get homeSearchCustomersHint;

  /// No description provided for @homeSearchDuesCompact.
  ///
  /// In en, this message translates to:
  /// **'Search shop, number or note'**
  String get homeSearchDuesCompact;

  /// No description provided for @homeSearchDuesHint.
  ///
  /// In en, this message translates to:
  /// **'Search shop, owner, number, location or note'**
  String get homeSearchDuesHint;

  /// No description provided for @homeSearchEntries.
  ///
  /// In en, this message translates to:
  /// **'Search entries'**
  String get homeSearchEntries;

  /// No description provided for @homeSearchEntriesHint.
  ///
  /// In en, this message translates to:
  /// **'Search shop, description or method'**
  String get homeSearchEntriesHint;

  /// No description provided for @homeSectionCalculator.
  ///
  /// In en, this message translates to:
  /// **'Calculator'**
  String get homeSectionCalculator;

  /// No description provided for @homeSectionCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get homeSectionCustomers;

  /// No description provided for @homeSectionDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get homeSectionDashboard;

  /// No description provided for @homeSectionDues.
  ///
  /// In en, this message translates to:
  /// **'Dues'**
  String get homeSectionDues;

  /// No description provided for @homeSectionEntries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get homeSectionEntries;

  /// No description provided for @homeSectionReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get homeSectionReports;

  /// No description provided for @homeSelectedStoreSuspended.
  ///
  /// In en, this message translates to:
  /// **'{store} is suspended. You can review its ledger and dues, but new entries and edits are paused until your controller reactivates it.'**
  String homeSelectedStoreSuspended(String store);

  /// No description provided for @homeSendLink.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get homeSendLink;

  /// No description provided for @homeSendReceipt.
  ///
  /// In en, this message translates to:
  /// **'Send receipt'**
  String get homeSendReceipt;

  /// No description provided for @homeSendReminder.
  ///
  /// In en, this message translates to:
  /// **'Send reminder'**
  String get homeSendReminder;

  /// No description provided for @homeServerRefusedQueuedChange.
  ///
  /// In en, this message translates to:
  /// **'The server refused the queued change.'**
  String get homeServerRefusedQueuedChange;

  /// No description provided for @homeSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettings;

  /// No description provided for @homeShowEntriesDated.
  ///
  /// In en, this message translates to:
  /// **'Show entries dated'**
  String get homeShowEntriesDated;

  /// No description provided for @homeSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign out. Check your connection and try again.'**
  String get homeSignOutFailed;

  /// No description provided for @homeSignOutMessage.
  ///
  /// In en, this message translates to:
  /// **'You will need your email and password to sign back in.'**
  String get homeSignOutMessage;

  /// No description provided for @homeSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of WholesaleMate?'**
  String get homeSignOutTitle;

  /// No description provided for @homeSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get homeSort;

  /// No description provided for @homeSortHighestDue.
  ///
  /// In en, this message translates to:
  /// **'Highest due'**
  String get homeSortHighestDue;

  /// No description provided for @homeSortLongestUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Longest unpaid'**
  String get homeSortLongestUnpaid;

  /// No description provided for @homeSortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get homeSortRecent;

  /// No description provided for @homeSortShopName.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get homeSortShopName;

  /// No description provided for @homeStoreActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get homeStoreActive;

  /// No description provided for @homeStoreActiveAt.
  ///
  /// In en, this message translates to:
  /// **'Active • {location}'**
  String homeStoreActiveAt(String location);

  /// No description provided for @homeStoreAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'{store} is awaiting approval'**
  String homeStoreAwaitingApproval(String store);

  /// No description provided for @homeStoreNotApproved.
  ///
  /// In en, this message translates to:
  /// **'{store} was not approved'**
  String homeStoreNotApproved(String store);

  /// No description provided for @homeStorePerformance.
  ///
  /// In en, this message translates to:
  /// **'Store performance'**
  String get homeStorePerformance;

  /// No description provided for @homeStorePerformanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Each store\'s own books, side by side'**
  String get homeStorePerformanceSubtitle;

  /// No description provided for @homeStoreRequestDeclined.
  ///
  /// In en, this message translates to:
  /// **'Your controller declined this request. You can correct the details and apply again.'**
  String get homeStoreRequestDeclined;

  /// No description provided for @homeStoreRequestReviewing.
  ///
  /// In en, this message translates to:
  /// **'Your controller is reviewing this request. The store opens as soon as it is approved.'**
  String get homeStoreRequestReviewing;

  /// No description provided for @homeStoreRequestSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Request saved on this device and will be sent when the connection is back.'**
  String get homeStoreRequestSavedOffline;

  /// No description provided for @homeStoreRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. {store} opens once your controller approves it.'**
  String homeStoreRequestSent(String store);

  /// No description provided for @homeStoreRequestStillPending.
  ///
  /// In en, this message translates to:
  /// **'Your request for {store} is still awaiting review.'**
  String homeStoreRequestStillPending(String store);

  /// No description provided for @homeStoreSuspendedCannotEdit.
  ///
  /// In en, this message translates to:
  /// **'{store} is suspended, so its entries cannot be edited right now.'**
  String homeStoreSuspendedCannotEdit(String store);

  /// No description provided for @homeStoreSuspendedEntriesPaused.
  ///
  /// In en, this message translates to:
  /// **'{store} is suspended, so new entries are paused.'**
  String homeStoreSuspendedEntriesPaused(String store);

  /// No description provided for @homeStoreSuspendedNoNewEntries.
  ///
  /// In en, this message translates to:
  /// **'{store} is suspended. You can review its ledger, but new entries are not accepted until the controller reactivates it.'**
  String homeStoreSuspendedNoNewEntries(String store);

  /// No description provided for @homeStoreSuspendedReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Suspended • read only'**
  String get homeStoreSuspendedReadOnly;

  /// No description provided for @homeStoreWaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get homeStoreWaitingApproval;

  /// No description provided for @homeStores.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get homeStores;

  /// No description provided for @homeSuspendedTag.
  ///
  /// In en, this message translates to:
  /// **'suspended'**
  String get homeSuspendedTag;

  /// No description provided for @homeSyncingLedger.
  ///
  /// In en, this message translates to:
  /// **'Syncing your live business ledger'**
  String get homeSyncingLedger;

  /// No description provided for @homeTodayAmount.
  ///
  /// In en, this message translates to:
  /// **'Today {amount}'**
  String homeTodayAmount(String amount);

  /// No description provided for @homeTodayReceived.
  ///
  /// In en, this message translates to:
  /// **'Today received'**
  String get homeTodayReceived;

  /// No description provided for @homeTodaySales.
  ///
  /// In en, this message translates to:
  /// **'Today sales'**
  String get homeTodaySales;

  /// No description provided for @homeTotalCustomers.
  ///
  /// In en, this message translates to:
  /// **'Total customers'**
  String get homeTotalCustomers;

  /// No description provided for @homeTotalOutstandingDue.
  ///
  /// In en, this message translates to:
  /// **'Total outstanding due'**
  String get homeTotalOutstandingDue;

  /// No description provided for @homeTotalReceived.
  ///
  /// In en, this message translates to:
  /// **'Total received'**
  String get homeTotalReceived;

  /// No description provided for @homeTotalSales.
  ///
  /// In en, this message translates to:
  /// **'Total sales'**
  String get homeTotalSales;

  /// No description provided for @homeTransactionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every sale and payment, newest first'**
  String get homeTransactionsSubtitle;

  /// No description provided for @homeTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get homeTransactionsTitle;

  /// No description provided for @homeTryAnotherSearch.
  ///
  /// In en, this message translates to:
  /// **'Try another search term or filter.'**
  String get homeTryAnotherSearch;

  /// No description provided for @homeTryDifferentCustomerSearch.
  ///
  /// In en, this message translates to:
  /// **'Try a different shop name, owner or number.'**
  String get homeTryDifferentCustomerSearch;

  /// No description provided for @homeTryDifferentShopOrOwner.
  ///
  /// In en, this message translates to:
  /// **'Try a different shop or owner name.'**
  String get homeTryDifferentShopOrOwner;

  /// No description provided for @homeUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get homeUndo;

  /// No description provided for @homeUnknownStore.
  ///
  /// In en, this message translates to:
  /// **'Unknown store'**
  String get homeUnknownStore;

  /// No description provided for @homeViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get homeViewAll;

  /// No description provided for @homeWaitingControllerApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for controller approval'**
  String get homeWaitingControllerApproval;

  /// No description provided for @homeWholesaler.
  ///
  /// In en, this message translates to:
  /// **'Wholesaler'**
  String get homeWholesaler;

  /// No description provided for @homeWorkspaceAwaitingMessage.
  ///
  /// In en, this message translates to:
  /// **'Your controller is reviewing this request. The workspace opens as soon as the store is approved.'**
  String get homeWorkspaceAwaitingMessage;

  /// No description provided for @homeWorkspaceHeading.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get homeWorkspaceHeading;

  /// No description provided for @homeWorkspaceRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Your workspace could not be refreshed'**
  String get homeWorkspaceRefreshFailed;

  /// No description provided for @languageBangla.
  ///
  /// In en, this message translates to:
  /// **'বাংলা'**
  String get languageBangla;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHint.
  ///
  /// In en, this message translates to:
  /// **'Changes the language on this phone only. Amounts, names and records are not changed.'**
  String get languageHint;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone\'s language'**
  String get languageSystem;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @lockBody.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your fingerprint, face or screen lock to see your ledgers.'**
  String get lockBody;

  /// No description provided for @lockNotChanged.
  ///
  /// In en, this message translates to:
  /// **'App lock was not changed.'**
  String get lockNotChanged;

  /// Subtitle of Android's unlock prompt, under lockPromptTitle. At most 60 characters.
  ///
  /// In en, this message translates to:
  /// **'Confirm it is you to continue'**
  String get lockPromptHint;

  /// No description provided for @lockPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify it’s you'**
  String get lockPromptTitle;

  /// No description provided for @lockReasonTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Confirm to turn off app lock'**
  String get lockReasonTurnOff;

  /// No description provided for @lockReasonTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Confirm to turn on app lock'**
  String get lockReasonTurnOn;

  /// Shown in the phone's own unlock prompt.
  ///
  /// In en, this message translates to:
  /// **'Unlock WholesaleMate'**
  String get lockReasonUnlock;

  /// No description provided for @lockSettingNote.
  ///
  /// In en, this message translates to:
  /// **'This setting applies to this phone only. Your phone checks your fingerprint or face; WholesaleMate never receives it.'**
  String get lockSettingNote;

  /// No description provided for @lockSettingOn.
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint, face or screen lock when WholesaleMate opens and after a minute away.'**
  String get lockSettingOn;

  /// No description provided for @lockSettingTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get lockSettingTitle;

  /// No description provided for @lockSettingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Set up a screen lock in your phone\'s settings to use app lock.'**
  String get lockSettingUnavailable;

  /// No description provided for @lockSignOutInstead.
  ///
  /// In en, this message translates to:
  /// **'Sign out instead'**
  String get lockSignOutInstead;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'WholesaleMate is locked'**
  String get lockTitle;

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @lockUnlockFailedHint.
  ///
  /// In en, this message translates to:
  /// **'Not unlocked. Tap Unlock to try again — your phone\'s PIN, pattern or password works too. Still stuck? Sign out, then sign in with your WholesaleMate password.'**
  String get lockUnlockFailedHint;

  /// No description provided for @lockWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for unlock…'**
  String get lockWaiting;

  /// No description provided for @msgCopied.
  ///
  /// In en, this message translates to:
  /// **'Message copied.'**
  String get msgCopied;

  /// No description provided for @msgCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy message'**
  String get msgCopy;

  /// No description provided for @msgCouldNotOpenSms.
  ///
  /// In en, this message translates to:
  /// **'Could not open the messaging app.'**
  String get msgCouldNotOpenSms;

  /// No description provided for @msgNoNumber.
  ///
  /// In en, this message translates to:
  /// **'No number saved'**
  String get msgNoNumber;

  /// No description provided for @msgReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get msgReceiptTitle;

  /// No description provided for @msgReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment reminder'**
  String get msgReminderTitle;

  /// No description provided for @msgShare.
  ///
  /// In en, this message translates to:
  /// **'Share with another app'**
  String get msgShare;

  /// No description provided for @msgSms.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get msgSms;

  /// No description provided for @msgTo.
  ///
  /// In en, this message translates to:
  /// **'To {shopName}'**
  String msgTo(String shopName);

  /// No description provided for @msgWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get msgWhatsApp;

  /// No description provided for @privacyChangesBody.
  ///
  /// In en, this message translates to:
  /// **'If these practices change, this policy and its updated date will be revised in the app and on the WholesaleMate website.'**
  String get privacyChangesBody;

  /// No description provided for @privacyChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Changes to this policy'**
  String get privacyChangesTitle;

  /// No description provided for @privacyChildrenBody.
  ///
  /// In en, this message translates to:
  /// **'WholesaleMate is a business bookkeeping tool for adult business operators. It is not directed to children, and accounts are only created through a business invitation.'**
  String get privacyChildrenBody;

  /// No description provided for @privacyChildrenTitle.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get privacyChildrenTitle;

  /// No description provided for @privacyContactBody.
  ///
  /// In en, this message translates to:
  /// **'For privacy questions, corrections, access or deletion requests, contact connect@impact-sol.com. WholesaleMate is a product of Impact Sol.'**
  String get privacyContactBody;

  /// No description provided for @privacyContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy contact'**
  String get privacyContactTitle;

  /// No description provided for @privacyCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy. Select the request text below.'**
  String get privacyCopyFailed;

  /// No description provided for @privacyCopyRequest.
  ///
  /// In en, this message translates to:
  /// **'Copy deletion request'**
  String get privacyCopyRequest;

  /// No description provided for @privacyCrashBody.
  ///
  /// In en, this message translates to:
  /// **'When the Android app crashes or hits an unexpected error, Google Firebase Crashlytics receives a crash report so the problem can be found and fixed. A report contains the error description and stack trace, the app version, device model and operating system version, app session timing and other technical details at the time of the crash, and a random installation identifier used to count affected installations. WholesaleMate does not attach your account, customer or ledger records to crash reports, and they are not used for advertising. Crashlytics keeps crash reports and their identifiers for 90 days.'**
  String get privacyCrashBody;

  /// No description provided for @privacyCrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Crash reports'**
  String get privacyCrashTitle;

  /// No description provided for @privacyDataBody.
  ///
  /// In en, this message translates to:
  /// **'WholesaleMate stores your sign-in email, account identifier, business and store details, and the customer and ledger information you enter. Customer information can include names, phone numbers, addresses, optional national ID and payment contact numbers, notes, sales, payments and balances. Only enter information you are authorised to use; optional identity fields can be left blank.'**
  String get privacyDataBody;

  /// Privacy policy section. English screens show PrivacyInfo.sections directly; keep these in step with it and web/privacy.html.
  ///
  /// In en, this message translates to:
  /// **'Data used by WholesaleMate'**
  String get privacyDataTitle;

  /// No description provided for @privacyDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get privacyDeleteAccount;

  /// No description provided for @privacyDeleteHandling.
  ///
  /// In en, this message translates to:
  /// **'Requests are handled manually. Send the email from your account’s email address so support can verify ownership. You can also request deletion by email without signing in or installing the app. Never include a password or national ID document.'**
  String get privacyDeleteHandling;

  /// No description provided for @privacyDeleteIntro.
  ///
  /// In en, this message translates to:
  /// **'Request permanent deletion of your sign-in account and associated business, store, customer and ledger data. You will lose access to these records when deletion is completed. Save any records you need before submitting your request.'**
  String get privacyDeleteIntro;

  /// No description provided for @privacyDeleteRetention.
  ///
  /// In en, this message translates to:
  /// **'If particular records must be retained by law, support will explain which records, why, and for how long. Suspending an account is not deletion. Support will confirm when your request is completed.'**
  String get privacyDeleteRetention;

  /// No description provided for @privacyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your WholesaleMate account'**
  String get privacyDeleteTitle;

  /// No description provided for @privacyEmailNotOpened.
  ///
  /// In en, this message translates to:
  /// **'Could not open an email app. Copy the request below and email it to {email}.'**
  String privacyEmailNotOpened(String email);

  /// No description provided for @privacyEmailOpened.
  ///
  /// In en, this message translates to:
  /// **'Send the email in your email app to submit your request. Your account has not been deleted.'**
  String get privacyEmailOpened;

  /// No description provided for @privacyEmailRequest.
  ///
  /// In en, this message translates to:
  /// **'Email deletion request'**
  String get privacyEmailRequest;

  /// No description provided for @privacyLockBody.
  ///
  /// In en, this message translates to:
  /// **'If you turn on app lock, Android checks your fingerprint, face or screen lock before WholesaleMate opens. WholesaleMate only learns whether unlocking succeeded and never receives biometric data. The setting is stored on your device.'**
  String get privacyLockBody;

  /// No description provided for @privacyLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get privacyLockTitle;

  /// No description provided for @privacyMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Privacy and account deletion'**
  String get privacyMenuTooltip;

  /// No description provided for @privacyOpeningEmail.
  ///
  /// In en, this message translates to:
  /// **'Opening email…'**
  String get privacyOpeningEmail;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyPurposeBody.
  ///
  /// In en, this message translates to:
  /// **'This information supports sign-in, account approval, store management and bookkeeping. Your business can access its records. The WholesaleMate system controller can access business and customer records to administer the service. This app does not integrate advertising or sell customer information.'**
  String get privacyPurposeBody;

  /// No description provided for @privacyPurposeTitle.
  ///
  /// In en, this message translates to:
  /// **'Purpose and access'**
  String get privacyPurposeTitle;

  /// No description provided for @privacyRequestCopied.
  ///
  /// In en, this message translates to:
  /// **'Request copied. Email it to {email} to submit it.'**
  String privacyRequestCopied(String email);

  /// No description provided for @privacyRequestDeletion.
  ///
  /// In en, this message translates to:
  /// **'Request account deletion'**
  String get privacyRequestDeletion;

  /// Heading above the deletion request, which stays in English so support can process it.
  ///
  /// In en, this message translates to:
  /// **'Request text'**
  String get privacyRequestText;

  /// No description provided for @privacyRetentionBody.
  ///
  /// In en, this message translates to:
  /// **'Records are retained while your account is in use. Inactive customer records and suspended accounts keep their ledger history; making an account inactive does not delete its data. You can request deletion of your account and associated data below. Requests are handled manually after verifying account ownership. If a legal obligation requires retaining particular records, support will explain which records, the reason and the applicable period.'**
  String get privacyRetentionBody;

  /// No description provided for @privacyRetentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Retention and deletion'**
  String get privacyRetentionTitle;

  /// No description provided for @privacySharingBody.
  ///
  /// In en, this message translates to:
  /// **'If you open a WhatsApp reminder, the selected customer’s phone number and prepared reminder are passed to WhatsApp. You decide whether to send it. Opening support or deletion email passes your drafted message to your email app. Those services handle messages under their own privacy policies.'**
  String get privacySharingBody;

  /// No description provided for @privacySharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages you choose to share'**
  String get privacySharingTitle;

  /// No description provided for @privacyStorageBody.
  ///
  /// In en, this message translates to:
  /// **'Google Firebase Authentication manages sign-in and Cloud Firestore stores account and business records. Data is transmitted using encrypted connections. Firebase Authentication also processes IP addresses, app identifiers and SDK/device platform information to run the service and prevent abuse. Firestore may cache records on your device for offline use. Use a device screen lock and clear this app’s storage before giving your device to someone else.'**
  String get privacyStorageBody;

  /// No description provided for @privacyStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage and service providers'**
  String get privacyStorageTitle;

  /// Must match PrivacyInfo.updated and web/privacy.html. English screens show PrivacyInfo.updated directly.
  ///
  /// In en, this message translates to:
  /// **'Updated 23 November 2026'**
  String get privacyUpdated;

  /// No description provided for @reportBarTooltip.
  ///
  /// In en, this message translates to:
  /// **'{label}\nSales {sales}\nCollected {collected}'**
  String reportBarTooltip(String label, String sales, String collected);

  /// No description provided for @reportByDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get reportByDay;

  /// No description provided for @reportByMonth.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get reportByMonth;

  /// No description provided for @reportByStoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Activity in this period, with each store\'s due today'**
  String get reportByStoreSubtitle;

  /// No description provided for @reportByStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'By store'**
  String get reportByStoreTitle;

  /// No description provided for @reportCollectionRate.
  ///
  /// In en, this message translates to:
  /// **'Collection rate'**
  String get reportCollectionRate;

  /// No description provided for @reportColumnDueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get reportColumnDueNow;

  /// No description provided for @reportColumnPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get reportColumnPeriod;

  /// No description provided for @reportColumnStore.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get reportColumnStore;

  /// No description provided for @reportCreditSaleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 credit sale} other{{countText} credit sales}}'**
  String reportCreditSaleCount(int count, String countText);

  /// No description provided for @reportDuesChange.
  ///
  /// In en, this message translates to:
  /// **'Dues change'**
  String get reportDuesChange;

  /// No description provided for @reportEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose a longer period, or record sales and collections to see them here.'**
  String get reportEmptyMessage;

  /// No description provided for @reportEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No entries in this period'**
  String get reportEmptyTitle;

  /// No description provided for @reportFollowUpNone.
  ///
  /// In en, this message translates to:
  /// **'Every customer who owes money has paid within the last {days} days.'**
  String reportFollowUpNone(String days);

  /// No description provided for @reportFollowUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Owes money and no payment for {days}+ days'**
  String reportFollowUpSubtitle(String days);

  /// No description provided for @reportFollowUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs follow-up'**
  String get reportFollowUpTitle;

  /// No description provided for @reportLastPaidDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'Last paid {days} days ago'**
  String reportLastPaidDaysAgo(String days);

  /// Payment method row for payments recorded without a method.
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get reportMethodNotSpecified;

  /// No description provided for @reportMethodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Collections by method'**
  String get reportMethodsTitle;

  /// No description provided for @reportNoChange.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get reportNoChange;

  /// No description provided for @reportNoPaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'No payment recorded'**
  String get reportNoPaymentRecorded;

  /// No description provided for @reportNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period'**
  String get reportNoSales;

  /// No description provided for @reportOfSalesCollected.
  ///
  /// In en, this message translates to:
  /// **'Of sales collected'**
  String get reportOfSalesCollected;

  /// No description provided for @reportOweLess.
  ///
  /// In en, this message translates to:
  /// **'Customers owe less'**
  String get reportOweLess;

  /// No description provided for @reportOweMore.
  ///
  /// In en, this message translates to:
  /// **'Customers owe more'**
  String get reportOweMore;

  /// No description provided for @reportPaymentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment} other{{countText} payments}}'**
  String reportPaymentCount(int count, String countText);

  /// No description provided for @reportPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak {amount}'**
  String reportPeak(String amount);

  /// No description provided for @reportPeriodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reportPeriodCustom;

  /// Chip that opens a date range picker.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get reportPeriodCustomPick;

  /// No description provided for @reportPeriodHelp.
  ///
  /// In en, this message translates to:
  /// **'Report period'**
  String get reportPeriodHelp;

  /// No description provided for @reportPeriodLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get reportPeriodLast7Days;

  /// No description provided for @reportPeriodLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get reportPeriodLastMonth;

  /// No description provided for @reportPeriodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get reportPeriodThisMonth;

  /// No description provided for @reportPeriodThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get reportPeriodThisYear;

  /// No description provided for @reportRangeDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{countText} days}}'**
  String reportRangeDays(int count, String countText);

  /// No description provided for @reportSaleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sale} other{{countText} sales}}'**
  String reportSaleCount(int count, String countText);

  /// No description provided for @reportShowChart.
  ///
  /// In en, this message translates to:
  /// **'Show chart'**
  String get reportShowChart;

  /// No description provided for @reportShowList.
  ///
  /// In en, this message translates to:
  /// **'Show as list'**
  String get reportShowList;

  /// No description provided for @reportTopBuyersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Largest credit sales in this period'**
  String get reportTopBuyersSubtitle;

  /// No description provided for @reportTopBuyersTitle.
  ///
  /// In en, this message translates to:
  /// **'Top buyers'**
  String get reportTopBuyersTitle;

  /// No description provided for @reportTrendTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales and collections'**
  String get reportTrendTitle;

  /// No description provided for @statementAllEntries.
  ///
  /// In en, this message translates to:
  /// **'All entries'**
  String get statementAllEntries;

  /// No description provided for @statementAllEntriesTo.
  ///
  /// In en, this message translates to:
  /// **'All entries to {date}'**
  String statementAllEntriesTo(String date);

  /// No description provided for @statementAmountAdvance.
  ///
  /// In en, this message translates to:
  /// **'{amount} advance'**
  String statementAmountAdvance(String amount);

  /// No description provided for @statementAmountDue.
  ///
  /// In en, this message translates to:
  /// **'{amount} due'**
  String statementAmountDue(String amount);

  /// No description provided for @statementBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get statementBalance;

  /// No description provided for @statementBalanceBroughtForward.
  ///
  /// In en, this message translates to:
  /// **'Balance brought forward'**
  String get statementBalanceBroughtForward;

  /// No description provided for @statementBroughtForward.
  ///
  /// In en, this message translates to:
  /// **'Brought forward'**
  String get statementBroughtForward;

  /// No description provided for @statementClosingBalance.
  ///
  /// In en, this message translates to:
  /// **'Closing balance'**
  String get statementClosingBalance;

  /// No description provided for @statementColumnDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get statementColumnDate;

  /// No description provided for @statementColumnDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get statementColumnDetails;

  /// No description provided for @statementContinued.
  ///
  /// In en, this message translates to:
  /// **'{heading} (continued)'**
  String statementContinued(String heading);

  /// No description provided for @statementExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the file. Please try again.'**
  String get statementExportFailed;

  /// No description provided for @statementExportSubject.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, customers{WholesaleMate customers export} entries{WholesaleMate entries export} other{WholesaleMate {kind} export}}'**
  String statementExportSubject(String kind);

  /// No description provided for @statementFooter.
  ///
  /// In en, this message translates to:
  /// **'Generated {date} with WholesaleMate. Please report any difference promptly.'**
  String statementFooter(String date);

  /// No description provided for @statementFor.
  ///
  /// In en, this message translates to:
  /// **'Statement for'**
  String get statementFor;

  /// Printed heading on the statement page, upper case in English.
  ///
  /// In en, this message translates to:
  /// **'Account statement'**
  String get statementHeading;

  /// No description provided for @statementNoEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries in this period.'**
  String get statementNoEntries;

  /// No description provided for @statementNoWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'No WhatsApp number saved for this customer. Use Share text instead.'**
  String get statementNoWhatsApp;

  /// No description provided for @statementOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get statementOpeningBalance;

  /// No description provided for @statementPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String statementPageOf(String page, String count);

  /// No description provided for @statementPdfFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the PDF. Please try again.'**
  String get statementPdfFailed;

  /// No description provided for @statementPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Statement — {shop}'**
  String statementPdfTitle(String shop);

  /// No description provided for @statementPeriodHelp.
  ///
  /// In en, this message translates to:
  /// **'Statement period'**
  String get statementPeriodHelp;

  /// No description provided for @statementPreparingPdf.
  ///
  /// In en, this message translates to:
  /// **'Preparing PDF…'**
  String get statementPreparingPdf;

  /// No description provided for @statementSendWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get statementSendWhatsApp;

  /// No description provided for @statementShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the share sheet.'**
  String get statementShareFailed;

  /// No description provided for @statementSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get statementSharePdf;

  /// No description provided for @statementShareText.
  ///
  /// In en, this message translates to:
  /// **'Share text'**
  String get statementShareText;

  /// No description provided for @statementTextBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance: {balance}'**
  String statementTextBalance(String balance);

  /// No description provided for @statementTextBroughtForward.
  ///
  /// In en, this message translates to:
  /// **'Brought forward: {balance}'**
  String statementTextBroughtForward(String balance);

  /// No description provided for @statementTextGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated {date} with WholesaleMate'**
  String statementTextGenerated(String date);

  /// No description provided for @statementTextLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest {shown} of {total} entries:'**
  String statementTextLatest(String shown, String total);

  /// No description provided for @statementTextPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments: {amount}'**
  String statementTextPayments(String amount);

  /// No description provided for @statementTextSales.
  ///
  /// In en, this message translates to:
  /// **'Sales: {amount}'**
  String statementTextSales(String amount);

  /// No description provided for @statementTitle.
  ///
  /// In en, this message translates to:
  /// **'Account statement'**
  String get statementTitle;

  /// Share subject and the bold first line of the shared text.
  ///
  /// In en, this message translates to:
  /// **'Account statement — {shop}'**
  String statementTitleFor(String shop);

  /// No description provided for @statementWhatsAppFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp.'**
  String get statementWhatsAppFailed;

  /// First line of a shared summary: the business name and the store in view or 'All stores'.
  ///
  /// In en, this message translates to:
  /// **'{business} · {scope}'**
  String summaryHeading(String business, String scope);

  /// No description provided for @summaryLine.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String summaryLine(String label, String value);

  /// count is a phrase such as '3 payments'.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value} ({count})'**
  String summaryLineWithCount(String label, String value, String count);

  /// Button on the reports screen that shares the period's figures as text.
  ///
  /// In en, this message translates to:
  /// **'Share summary'**
  String get summaryShare;

  /// No description provided for @svcAccountNotCreated.
  ///
  /// In en, this message translates to:
  /// **'Firebase did not create the account.'**
  String get svcAccountNotCreated;

  /// No description provided for @svcAccountStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update account status.'**
  String get svcAccountStatusFailed;

  /// No description provided for @svcApproveRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not approve the store request.'**
  String get svcApproveRequestFailed;

  /// No description provided for @svcAuthEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already exists for this email. Use Sign in or Forgot password.'**
  String get svcAuthEmailInUse;

  /// No description provided for @svcAuthIncorrectCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect username or password.'**
  String get svcAuthIncorrectCredentials;

  /// No description provided for @svcAuthInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get svcAuthInvalidEmail;

  /// No description provided for @svcAuthNetwork.
  ///
  /// In en, this message translates to:
  /// **'Please check your internet connection.'**
  String get svcAuthNetwork;

  /// No description provided for @svcAuthSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Sign in again and try once more.'**
  String get svcAuthSessionExpired;

  /// No description provided for @svcAuthTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a few minutes and try again.'**
  String get svcAuthTooManyRequests;

  /// No description provided for @svcAuthUserDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled. Ask your controller for help.'**
  String get svcAuthUserDisabled;

  /// No description provided for @svcAuthWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Use a stronger password.'**
  String get svcAuthWeakPassword;

  /// No description provided for @svcBusinessNameLength.
  ///
  /// In en, this message translates to:
  /// **'Business name must be between 1 and 160 characters.'**
  String get svcBusinessNameLength;

  /// No description provided for @svcCancelInviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel the invitation.'**
  String get svcCancelInviteFailed;

  /// No description provided for @svcChooseActiveOrSuspended.
  ///
  /// In en, this message translates to:
  /// **'Choose active or suspended.'**
  String get svcChooseActiveOrSuspended;

  /// No description provided for @svcControllerLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in as a controller to continue.'**
  String get svcControllerLoginRequired;

  /// No description provided for @svcCreateAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the account. Please try again.'**
  String get svcCreateAccountFailed;

  /// No description provided for @svcCreateInviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the wholesaler invitation.'**
  String get svcCreateInviteFailed;

  /// No description provided for @svcEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get svcEmailInvalid;

  /// No description provided for @svcEmailNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Email is not verified yet. Open the link we sent, then try again.'**
  String get svcEmailNotVerified;

  /// No description provided for @svcEmailTooLong.
  ///
  /// In en, this message translates to:
  /// **'The email address is too long.'**
  String get svcEmailTooLong;

  /// No description provided for @svcEmailWithoutSlash.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email without a slash.'**
  String get svcEmailWithoutSlash;

  /// No description provided for @svcInvitationExists.
  ///
  /// In en, this message translates to:
  /// **'An invitation already exists for this email.'**
  String get svcInvitationExists;

  /// No description provided for @svcInvitationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the invitation. Check your connection and try again.'**
  String get svcInvitationFailed;

  /// No description provided for @svcInvitationNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This invitation cannot be completed. Ask your controller to check that the invitation is active and uses this email.'**
  String get svcInvitationNotAllowed;

  /// No description provided for @svcNoEmailForAccount.
  ///
  /// In en, this message translates to:
  /// **'Firebase did not return an email for this account.'**
  String get svcNoEmailForAccount;

  /// No description provided for @svcOwnerNameLength.
  ///
  /// In en, this message translates to:
  /// **'Owner name must be between 1 and 120 characters.'**
  String get svcOwnerNameLength;

  /// No description provided for @svcPasswordResetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the password reset email.'**
  String get svcPasswordResetFailed;

  /// No description provided for @svcPhoneLength.
  ///
  /// In en, this message translates to:
  /// **'Phone number must be between 7 and 32 characters.'**
  String get svcPhoneLength;

  /// No description provided for @svcReasonTooLong.
  ///
  /// In en, this message translates to:
  /// **'The reason is too long.'**
  String get svcReasonTooLong;

  /// No description provided for @svcRejectRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reject the store request.'**
  String get svcRejectRequestFailed;

  /// No description provided for @svcRequestAlreadyReviewed.
  ///
  /// In en, this message translates to:
  /// **'This request has already been reviewed.'**
  String get svcRequestAlreadyReviewed;

  /// No description provided for @svcRequestNoWholesaler.
  ///
  /// In en, this message translates to:
  /// **'The request has no wholesaler attached.'**
  String get svcRequestNoWholesaler;

  /// No description provided for @svcResendVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not resend the verification email. Please try again.'**
  String get svcResendVerificationFailed;

  /// No description provided for @svcResetEmailFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the reset email. Please try again.'**
  String get svcResetEmailFailed;

  /// No description provided for @svcSignInFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Please try again.'**
  String get svcSignInFailed;

  /// No description provided for @svcSignInToVerify.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to verify your email.'**
  String get svcSignInToVerify;

  /// No description provided for @svcSignUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create your workspace. Check your connection and try again.'**
  String get svcSignUpFailed;

  /// No description provided for @svcSignUpNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This account could not be set up. If you were invited, ask your controller to check the invitation; otherwise sign out and try again.'**
  String get svcSignUpNotAllowed;

  /// No description provided for @svcStoreStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the store status.'**
  String get svcStoreStatusFailed;

  /// No description provided for @svcTooManyVerificationEmails.
  ///
  /// In en, this message translates to:
  /// **'Too many verification emails were requested. Please wait and try again.'**
  String get svcTooManyVerificationEmails;

  /// No description provided for @svcUpdateWholesalerFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update wholesaler.'**
  String get svcUpdateWholesalerFailed;

  /// No description provided for @svcVerificationCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check email verification. Please try again.'**
  String get svcVerificationCheckFailed;

  /// No description provided for @svcVerificationEmailNotSent.
  ///
  /// In en, this message translates to:
  /// **'Your account was created, but the verification email could not be sent. Choose Resend verification email to try again.'**
  String get svcVerificationEmailNotSent;

  /// No description provided for @svcWholesalerExists.
  ///
  /// In en, this message translates to:
  /// **'A wholesaler account already exists for this email.'**
  String get svcWholesalerExists;

  /// No description provided for @svcWholesalerIdMissing.
  ///
  /// In en, this message translates to:
  /// **'The wholesaler id is missing.'**
  String get svcWholesalerIdMissing;

  /// No description provided for @svcWriteBusy.
  ///
  /// In en, this message translates to:
  /// **'{fallback} The service is busy right now. Please try again later.'**
  String svcWriteBusy(String fallback);

  /// No description provided for @svcWriteNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'{fallback} This change is not allowed right now. Check that the store and customer are active, or ask your controller.'**
  String svcWriteNotAllowed(String fallback);

  /// No description provided for @svcWriteNotFound.
  ///
  /// In en, this message translates to:
  /// **'{fallback} The record no longer exists.'**
  String svcWriteNotFound(String fallback);

  /// No description provided for @svcWriteOffline.
  ///
  /// In en, this message translates to:
  /// **'{fallback} Check your internet connection and try again.'**
  String svcWriteOffline(String fallback);

  /// No description provided for @svcWriteRetry.
  ///
  /// In en, this message translates to:
  /// **'{fallback} Please try again.'**
  String svcWriteRetry(String fallback);

  /// No description provided for @svcWriteSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'{fallback} Sign in again, then retry.'**
  String svcWriteSignInAgain(String fallback);

  /// Heading of the terms card on a customer's ledger.
  ///
  /// In en, this message translates to:
  /// **'Limit and promised date'**
  String get termsCardTitle;

  /// No description provided for @termsChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get termsChange;

  /// No description provided for @termsCollectAction.
  ///
  /// In en, this message translates to:
  /// **'View dues'**
  String get termsCollectAction;

  /// No description provided for @termsCollectMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 customer promised to pay by today} other{{count} customers promised to pay by today}} · {amount}'**
  String termsCollectMessage(int count, String amount);

  /// Dashboard card listing customers whose promised payment day is today or has passed.
  ///
  /// In en, this message translates to:
  /// **'Promised payments to collect'**
  String get termsCollectTitle;

  /// No description provided for @termsCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save the limit and promised date.'**
  String get termsCouldNotSave;

  /// Filter chip on the dues list.
  ///
  /// In en, this message translates to:
  /// **'Promised by today ({count})'**
  String termsFilterPromised(int count);

  /// Shortcut that sets the promised date this many days from today.
  ///
  /// In en, this message translates to:
  /// **'In {count} days'**
  String termsInDays(int count);

  /// No description provided for @termsLimitHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for no limit. A sale that goes above it shows a warning; it is never blocked.'**
  String get termsLimitHelper;

  /// No description provided for @termsLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit limit (optional)'**
  String get termsLimitLabel;

  /// No description provided for @termsLimitSection.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get termsLimitSection;

  /// No description provided for @termsLimitSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The most this customer may owe this store.'**
  String get termsLimitSectionSubtitle;

  /// No description provided for @termsLimitValue.
  ///
  /// In en, this message translates to:
  /// **'Limit {amount}'**
  String termsLimitValue(String amount);

  /// No description provided for @termsNoLimit.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get termsNoLimit;

  /// No description provided for @termsOverLimitBy.
  ///
  /// In en, this message translates to:
  /// **'{amount} over the limit'**
  String termsOverLimitBy(String amount);

  /// No description provided for @termsPromiseChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose the promised date'**
  String get termsPromiseChoose;

  /// No description provided for @termsPromiseClear.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get termsPromiseClear;

  /// No description provided for @termsPromiseLabel.
  ///
  /// In en, this message translates to:
  /// **'Promised date'**
  String get termsPromiseLabel;

  /// The customer did not pay by the day they promised.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Promised date passed yesterday} other{Promised date passed {count} days ago}}'**
  String termsPromiseMissed(int count);

  /// No description provided for @termsPromiseNotSet.
  ///
  /// In en, this message translates to:
  /// **'No date set'**
  String get termsPromiseNotSet;

  /// No description provided for @termsPromiseSection.
  ///
  /// In en, this message translates to:
  /// **'Promised payment date'**
  String get termsPromiseSection;

  /// No description provided for @termsPromiseSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The day the customer said they will pay.'**
  String get termsPromiseSectionSubtitle;

  /// No description provided for @termsPromisedOn.
  ///
  /// In en, this message translates to:
  /// **'Promised to pay on {date}'**
  String termsPromisedOn(String date);

  /// No description provided for @termsPromisedToday.
  ///
  /// In en, this message translates to:
  /// **'Promised to pay today'**
  String get termsPromisedToday;

  /// No description provided for @termsPromisedTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Promised to pay tomorrow'**
  String get termsPromisedTomorrow;

  /// Warning in the sale form. The sale can still be saved.
  ///
  /// In en, this message translates to:
  /// **'This sale takes the due to {due}, above the {limit} credit limit.'**
  String termsSaleOverLimit(String due, String limit);

  /// No description provided for @termsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get termsSave;

  /// No description provided for @termsSaved.
  ///
  /// In en, this message translates to:
  /// **'Limit and promised date saved.'**
  String get termsSaved;

  /// No description provided for @termsSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device only. It will sync to the server when the connection is back.'**
  String get termsSavedOffline;

  /// No description provided for @termsSet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get termsSet;

  /// Sort option on the dues list: earliest promised date first.
  ///
  /// In en, this message translates to:
  /// **'Promised date'**
  String get termsSortPromised;

  /// No description provided for @termsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{shop} · {store}'**
  String termsSubtitle(String shop, String store);

  /// Title of the form that sets the terms agreed with a customer at one store.
  ///
  /// In en, this message translates to:
  /// **'Credit terms'**
  String get termsTitle;

  /// No description provided for @termsTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get termsTomorrow;

  /// No description provided for @widgetClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get widgetClearSearch;

  /// No description provided for @widgetErrorLoadMessage.
  ///
  /// In en, this message translates to:
  /// **'The business data could not be loaded. Please try again. If the problem continues, contact support.'**
  String get widgetErrorLoadMessage;

  /// No description provided for @widgetErrorLoadTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load business data'**
  String get widgetErrorLoadTitle;

  /// No description provided for @widgetErrorNoAccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account cannot open this information right now. Sign in again or ask your controller to check the account access.'**
  String get widgetErrorNoAccessMessage;

  /// No description provided for @widgetErrorNoAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this data'**
  String get widgetErrorNoAccessTitle;

  /// No description provided for @widgetErrorOfflineMessage.
  ///
  /// In en, this message translates to:
  /// **'Check the internet connection. The ledger reloads automatically once the connection returns.'**
  String get widgetErrorOfflineMessage;

  /// No description provided for @widgetErrorOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'No connection to Firebase'**
  String get widgetErrorOfflineTitle;

  /// Screen reader label for the loading skeleton.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get widgetLoading;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
