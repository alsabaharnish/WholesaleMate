// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'WholesaleMate';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceSystem => 'Same as phone';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get auditAuthActionFailed =>
      'That did not work. Check your connection and try again.';

  @override
  String auditAuthAlreadyChanged(String name) {
    return '$name was already changed, perhaps on another phone. The list shows its current status.';
  }

  @override
  String get auditAuthChangeQueued =>
      'No reply from the server yet. The change is saved on this phone and finishes when the connection returns. Check the list before trying again.';

  @override
  String get auditAuthClearFilters => 'Clear search and filters';

  @override
  String get auditAuthLateRefused =>
      'The server refused a change made earlier. Check the list and try again.';

  @override
  String auditAuthReactivateStoreNamed(String store) {
    return 'Reactivate $store';
  }

  @override
  String get auditAuthRequestsUnavailable =>
      'Store requests could not be loaded, so some may be waiting.';

  @override
  String get auditAuthSaving => 'Saving…';

  @override
  String get auditAuthSending => 'Sending…';

  @override
  String get auditAuthSendingReset => 'Sending reset email…';

  @override
  String get auditAuthStillConnecting =>
      'Still connecting… Check your internet connection. Your account opens as soon as it loads, or you can sign out and try later.';

  @override
  String auditAuthSuspendStoreNamed(String store) {
    return 'Suspend $store';
  }

  @override
  String get audithomeSearchEntriesHint =>
      'Search shop, description, method or amount';

  @override
  String audithomeStoreSwitcherTooltip(String store) {
    return 'Switch store (showing $store)';
  }

  @override
  String get authAccountCreatedVerify =>
      'Account created. Verify the email we sent, then return here to continue.';

  @override
  String get authAccountEmail => 'Account email';

  @override
  String get authAccountNotice => 'Account notice';

  @override
  String get authActivationNote =>
      'After you verify your email, add your business. Customers, sales and dues open once Impact Sol approves your first store request.';

  @override
  String authAlreadyVerified(String action) {
    return 'This email address is already verified, so no new email was sent. Tap “$action” to continue.';
  }

  @override
  String get authApprovalInProgress => 'Approval in progress';

  @override
  String get authApprovalRefreshes =>
      'Approval status refreshes automatically. You can safely leave this screen open.';

  @override
  String get authBusinessDetailsBody =>
      'Impact Sol sees these details with your account. Next, request your first store; customers and sales open once it is approved.';

  @override
  String get authBusinessDetailsEyebrow => 'Email verified';

  @override
  String get authBusinessDetailsTitle => 'Tell us about your business';

  @override
  String get authBusinessName => 'Business name';

  @override
  String get authBusinessPhone => 'Mobile number';

  @override
  String get authCheckingVerification => 'Checking verification…';

  @override
  String get authCompleteInvitation => 'Create account';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authCopy => 'Copy';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authCreateLoginBody =>
      'Sign up with your email and a password of your own. If a controller invited you, use the invited email.';

  @override
  String get authCreateLoginTitle => 'Create your wholesaler account';

  @override
  String get authCreatePassword => 'Create password';

  @override
  String get authCreateWorkspace => 'Create my workspace';

  @override
  String get authCreatingAccount => 'Creating account…';

  @override
  String get authCreatingAccountSemantics => 'Creating account. Please wait.';

  @override
  String get authCreatingWorkspace => 'Creating your workspace…';

  @override
  String authEmailDeveloper(String name, String email) {
    return 'Email $name at $email';
  }

  @override
  String authEmailLabel(String email) {
    return 'Email: $email';
  }

  @override
  String get authEnterAccountEmail => 'Enter the account email.';

  @override
  String get authEnterBusinessName => 'Enter your business name.';

  @override
  String get authEnterInvitedEmail => 'Enter your email.';

  @override
  String get authEnterPassword => 'Enter your password.';

  @override
  String get authEnterUsername => 'Enter your username or email.';

  @override
  String get authEnterValidEmail => 'Enter a valid email.';

  @override
  String get authEnterValidEmailAddress => 'Enter a valid email address.';

  @override
  String get authEnterYourName => 'Enter your name.';

  @override
  String get authFeatureDues => 'Due tracking with WhatsApp reminders';

  @override
  String get authFeatureLedgers => 'Customer ledgers with a running balance';

  @override
  String get authFeatureTotals => 'Daily sales and collection totals';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authHideConfirmation => 'Hide confirmation password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authIncompleteMessage =>
      'Your account is active, but its business workspace is not connected yet. Ask your controller to finish the setup.';

  @override
  String get authIncompleteTitle => 'Business profile is incomplete';

  @override
  String get authInvitationOnly => 'Free to sign up';

  @override
  String get authInvitedByController => 'New to WholesaleMate?';

  @override
  String get authInvitedEmail => 'Email';

  @override
  String get authMarketingBody =>
      'Track every retailer, credit sale, collection and outstanding due from any device.';

  @override
  String get authMarketingHeadline =>
      'Your wholesale business,\nclearly managed.';

  @override
  String get authMarketingTag => 'Wholesale operations, simplified';

  @override
  String get authPassword => 'Password';

  @override
  String authPasswordStrength(String label) {
    return 'Password strength: $label';
  }

  @override
  String get authPasswordTooShort => 'Use at least 8 characters.';

  @override
  String get authPasswordsDoNotMatch => 'Passwords do not match.';

  @override
  String get authPendingMessage =>
      'Your registration is complete. Your controller needs to activate the account before you can open the ledger.';

  @override
  String get authPendingTitle => 'Waiting for controller approval';

  @override
  String get authPreparingWorkspace => 'Preparing your workspace';

  @override
  String get authProductOf => 'A product of';

  @override
  String get authProfileErrorMessage =>
      'We could not securely load your WholesaleMate access profile. Check your connection, then sign out and try again.';

  @override
  String get authProfileErrorTitle => 'Account access could not be verified';

  @override
  String authRegistrationErrorSemantics(String message) {
    return 'Registration error: $message';
  }

  @override
  String get authRegistrationFailed =>
      'Could not complete registration. Check your connection and try again.';

  @override
  String get authResendVerification => 'Resend verification email';

  @override
  String get authResetBody =>
      'Firebase sends a secure reset link to the account email. The link expires after a short time.';

  @override
  String get authResetFailed =>
      'Could not send the reset email. Please try again.';

  @override
  String authResetSent(String email) {
    return 'If $email has an account, a reset link will arrive shortly. Check the inbox and spam folder.';
  }

  @override
  String get authResetTitle => 'Reset your password';

  @override
  String get authReturnToSignIn => 'Return to sign in';

  @override
  String get authSecureWorkspace => 'Secure workspace';

  @override
  String get authSecuredByFirebase => 'Secured by Firebase Authentication';

  @override
  String get authSendResetEmail => 'Send reset email';

  @override
  String get authSendingVerification => 'Sending verification…';

  @override
  String get authSessionErrorMessage =>
      'WholesaleMate could not securely check your sign-in status. Sign out, then try signing in again.';

  @override
  String get authSessionErrorTitle => 'We could not verify your session';

  @override
  String get authShowConfirmation => 'Show confirmation password';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authSignIn => 'Sign in';

  @override
  String authSignInErrorSemantics(String message) {
    return 'Sign-in error: $message';
  }

  @override
  String get authSignInFailed => 'Could not sign in. Please try again.';

  @override
  String get authSignInSubtitle =>
      'Use your controller or wholesaler credentials.';

  @override
  String get authSignOutConnectionFailed =>
      'We could not sign you out. Check your connection and try again.';

  @override
  String get authSignOutFailed => 'Could not sign out. Please try again.';

  @override
  String authSignedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get authSigningInSemantics => 'Signing in. Please wait.';

  @override
  String get authSigningOut => 'Signing out…';

  @override
  String get authSplashSemantics => 'WholesaleMate. Preparing your workspace.';

  @override
  String get authStarting => 'Starting…';

  @override
  String get authStartupFailedBody =>
      'Check your internet connection and try again. If the problem continues, contact support.';

  @override
  String get authStartupFailedTitle => 'WholesaleMate could not start';

  @override
  String get authStrengthGood => 'Good';

  @override
  String get authStrengthStrong => 'Strong';

  @override
  String get authStrengthWeak => 'Weak';

  @override
  String get authSuspendedMessage =>
      'Your controller has paused access to this account. Contact them to review the account and restore access.';

  @override
  String get authSuspendedTitle => 'Account suspended';

  @override
  String authTitleAndMessage(String title, String message) {
    return '$title. $message';
  }

  @override
  String get authUseDifferentAccount => 'Use a different account';

  @override
  String get authUsernameOrEmail => 'Username or email';

  @override
  String get authVerificationResendFailed =>
      'Could not resend the verification email. Please try again.';

  @override
  String get authVerificationResent => 'A new verification email was sent.';

  @override
  String get authVerifiedCompleting =>
      'Email verified. Setting up your account…';

  @override
  String get authVerifiedFinishRegistration => 'I verified — continue';

  @override
  String get authVerifiedMyEmail => 'I verified my email';

  @override
  String get authVerifiedRefreshing =>
      'Email verified. Refreshing your access…';

  @override
  String authVerifyBody(String email) {
    return 'Open the verification link Firebase sent to $email. Then return here to continue.';
  }

  @override
  String get authVerifyBodyNoEmail =>
      'Open the verification link Firebase sent to your email address. Then return here to securely finish the invitation.';

  @override
  String get authVerifyCheckFailed =>
      'Could not check verification. Check your connection and try again.';

  @override
  String get authVerifyTitle => 'Verify your email';

  @override
  String get authYourName => 'Your name';

  @override
  String get calcAdd => 'Add';

  @override
  String get calcBackspace => 'Backspace';

  @override
  String get calcClear => 'Clear';

  @override
  String get calcClearCalculation => 'Clear calculation';

  @override
  String get calcCopyResult => 'Copy result';

  @override
  String get calcCurrentAmount => 'Current amount';

  @override
  String get calcDecimalPoint => 'Decimal point';

  @override
  String get calcDivide => 'Divide';

  @override
  String get calcDivideByZero => 'Cannot divide by zero';

  @override
  String get calcEquals => 'Calculate result';

  @override
  String get calcError => 'Calculation error';

  @override
  String get calcHistoryEmptyMessage =>
      'Completed calculations stay here during this session.';

  @override
  String get calcHistoryEmptyTitle => 'No calculations yet';

  @override
  String calcHistorySavedCount(String count) {
    return '$count saved this session';
  }

  @override
  String get calcHistorySessionOnly => 'Saved only for this session';

  @override
  String get calcHistoryTitle => 'Recent calculations';

  @override
  String get calcMultiply => 'Multiply';

  @override
  String get calcPercent => 'Percent';

  @override
  String calcResultCopied(String amount) {
    return 'Copied $amount. Paste it into an amount box.';
  }

  @override
  String get calcSubtitle => 'Quick totals without leaving your ledger';

  @override
  String get calcSubtract => 'Subtract';

  @override
  String get calcTapToReuse => 'Tap a result to use it again';

  @override
  String get calcTitle => 'Accounting calculator';

  @override
  String get calcToggleSign => 'Toggle positive or negative';

  @override
  String get calcTooLarge => 'Result is too large';

  @override
  String calcUseHistory(String expression, String result) {
    return 'Use $expression, result $result';
  }

  @override
  String get commonAdvance => 'Advance';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonCollected => 'Collected';

  @override
  String get commonDue => 'Due';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonOff => 'Off';

  @override
  String get commonOn => 'On';

  @override
  String get commonPayment => 'Payment';

  @override
  String get commonPayments => 'Payments';

  @override
  String get commonSale => 'Sale';

  @override
  String get commonSales => 'Sales';

  @override
  String get commonSettled => 'Settled';

  @override
  String get commonSignOut => 'Sign out';

  @override
  String get commonToday => 'Today';

  @override
  String get commonTryAgain => 'Try again';

  @override
  String get commonYesterday => 'Yesterday';

  @override
  String controllerAccountCountPill(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ACCOUNTS',
      one: '1 ACCOUNT',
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

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString accounts match',
      one: '1 account matches',
    );
    return '$shownString of $_temp0 this view.';
  }

  @override
  String get controllerAccountsSubtitle =>
      'Search, review and manage every wholesaler account.';

  @override
  String get controllerActivate => 'Activate';

  @override
  String get controllerActivateAccount => 'Activate account';

  @override
  String controllerActivateWholesalerMessage(String name) {
    return '$name will regain access to its dashboard and business data immediately.';
  }

  @override
  String get controllerActivateWholesalerTitle => 'Activate wholesaler?';

  @override
  String get controllerActiveAccounts => 'Active accounts';

  @override
  String controllerActiveOfTotal(int active, int total) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$activeString of $totalString active';
  }

  @override
  String get controllerAllReviewed => 'All accounts reviewed';

  @override
  String get controllerAppLock => 'App lock';

  @override
  String get controllerApproveStore => 'Approve store';

  @override
  String get controllerApproveStoreMessage =>
      'The store opens immediately and the wholesaler can start recording sales, payments and customers against its own ledger.';

  @override
  String controllerApproveStoreTitle(String store) {
    return 'Approve $store?';
  }

  @override
  String controllerAwaitingApprovalPill(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString awaiting approval';
  }

  @override
  String get controllerBusinessName => 'Business name';

  @override
  String get controllerCancelInvite => 'Cancel invitation';

  @override
  String controllerCancelInviteMessage(String email) {
    return '$email will no longer be able to register. You can create a new invitation for the same email later.';
  }

  @override
  String get controllerCancelInviteTitle => 'Cancel invitation?';

  @override
  String get controllerCombinedDue => 'Combined outstanding due';

  @override
  String get controllerCombinedDueTap => 'Tap to calculate across every store';

  @override
  String get controllerCreateInvite => 'Create invitation';

  @override
  String controllerCustomersAcrossStores(int customers, int stores) {
    final intl.NumberFormat customersNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String customersString = customersNumberFormat.format(customers);
    final intl.NumberFormat storesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String storesString = storesNumberFormat.format(stores);

    String _temp0 = intl.Intl.pluralLogic(
      customers,
      locale: localeName,
      other: '$customersString active retail customers',
      one: '1 active retail customer',
    );
    String _temp1 = intl.Intl.pluralLogic(
      stores,
      locale: localeName,
      other: '$storesString stores',
      one: '1 store',
    );
    return '$_temp0 across $_temp1';
  }

  @override
  String get controllerEditDialogTitle => 'Edit wholesaler profile';

  @override
  String get controllerEditProfile => 'Edit profile';

  @override
  String get controllerEmail => 'Email';

  @override
  String get controllerEmailLockedHelper =>
      'The authentication email cannot be changed on the free plan.';

  @override
  String controllerFieldRequired(String field) {
    return '$field is required.';
  }

  @override
  String controllerFieldTooLong(String field, int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    return '$field must be $maxString characters or fewer.';
  }

  @override
  String get controllerFiguresFailed => 'Couldn\'t load the figures.';

  @override
  String get controllerFiguresLoad => 'Show customers, sales and dues';

  @override
  String get controllerFiguresLoading => 'Calculating…';

  @override
  String get controllerFiguresRefresh => 'Refresh figures';

  @override
  String get controllerFilterAll => 'All';

  @override
  String get controllerHeroSubtitle =>
      'Approve access, monitor live ledger health and manage every wholesaler from one workspace.';

  @override
  String get controllerHeroTitle => 'System controller';

  @override
  String controllerInactiveCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString inactive';
  }

  @override
  String get controllerInvalidEmail => 'Enter a valid email address.';

  @override
  String get controllerInviteCancelled => 'Invitation cancelled.';

  @override
  String controllerInviteCreated(String email) {
    return 'Invitation created for $email. Ask them to open the app and select \"Complete wholesaler invitation\", then verify that email.';
  }

  @override
  String get controllerInviteDialogTitle => 'Invite a wholesaler';

  @override
  String get controllerInviteTip =>
      'No temporary password needed. The wholesaler sets their own password with this email, then waits for your approval.';

  @override
  String get controllerInviteWholesaler => 'Invite wholesaler';

  @override
  String controllerInvitedOn(String date) {
    return 'Invited $date • waiting for registration';
  }

  @override
  String controllerJoinedOn(String date) {
    return 'Joined $date';
  }

  @override
  String get controllerKeepInvite => 'Keep invitation';

  @override
  String get controllerKeepPending => 'Keep pending';

  @override
  String get controllerLoginEmail => 'Sign-in email';

  @override
  String get controllerLoginEmailHelper =>
      'The wholesaler must register with this exact address.';

  @override
  String controllerManageBusiness(String name) {
    return 'Manage $name';
  }

  @override
  String get controllerMetricDue => 'Outstanding due';

  @override
  String get controllerMetricRetailCustomers => 'Retail customers';

  @override
  String get controllerMetricSales => 'Sales recorded';

  @override
  String get controllerMetricStores => 'Stores';

  @override
  String get controllerMetricTransactions => 'Transactions';

  @override
  String get controllerNoAccountsMessage =>
      'Invite a wholesaler by email. They create their own password, verify the inbox, then you activate the account here.';

  @override
  String get controllerNoAccountsTitle => 'No wholesaler accounts yet';

  @override
  String get controllerNoMatchesMessage =>
      'Try a different search term or status filter.';

  @override
  String get controllerNoMatchesTitle => 'No matching accounts';

  @override
  String get controllerNoStoreYet => 'No store yet.';

  @override
  String get controllerNotRegisteredYet => 'Not registered yet';

  @override
  String controllerNowActive(String name) {
    return '$name is now active.';
  }

  @override
  String controllerNowSuspended(String name) {
    return '$name is now suspended.';
  }

  @override
  String get controllerOwnerName => 'Owner name';

  @override
  String controllerPersonInCharge(String name) {
    return 'Person in charge: $name';
  }

  @override
  String get controllerPhoneLength =>
      'Use a phone number between 7 and 32 characters.';

  @override
  String get controllerPhoneNumber => 'Phone number';

  @override
  String controllerProfileUpdated(String name) {
    return '$name updated.';
  }

  @override
  String get controllerReactivate => 'Reactivate';

  @override
  String controllerReactivateStoreMessage(String store) {
    return '$store can record sales and payments again.';
  }

  @override
  String get controllerReactivateStoreTitle => 'Reactivate store?';

  @override
  String get controllerReasonHint => 'Duplicate of an existing store';

  @override
  String get controllerReasonLabel => 'Reason (optional)';

  @override
  String get controllerRegisteredWholesalers => 'Registered wholesalers';

  @override
  String get controllerReject => 'Reject';

  @override
  String get controllerRejectMessage =>
      'The wholesaler keeps their existing stores. They can correct the details and apply again.';

  @override
  String get controllerRejectRequest => 'Reject request';

  @override
  String controllerRejectTitle(String store) {
    return 'Reject $store?';
  }

  @override
  String controllerRequestedBy(String name) {
    return 'Requested by $name';
  }

  @override
  String get controllerResetConfirm => 'Send reset email';

  @override
  String controllerResetMessage(String email) {
    return 'Firebase sends a secure reset link to $email. You will not see or choose the new password.';
  }

  @override
  String controllerResetSent(String email) {
    return 'Password reset email sent to $email.';
  }

  @override
  String get controllerResetTitle => 'Send password reset email?';

  @override
  String get controllerSaveChanges => 'Save changes';

  @override
  String get controllerSearchLong => 'Search business, owner, email or phone';

  @override
  String get controllerSearchShort => 'Search wholesalers';

  @override
  String get controllerSendFirstInvite => 'Send the first invitation';

  @override
  String get controllerSendPasswordReset => 'Send password reset';

  @override
  String get controllerSignOutFailed =>
      'Could not sign out. Check your connection and try again.';

  @override
  String get controllerSignOutMessage =>
      'You will need your controller credentials to sign back in.';

  @override
  String get controllerSignOutTitle => 'Sign out of the control centre?';

  @override
  String get controllerStatusActive => 'Active';

  @override
  String get controllerStatusPending => 'Pending';

  @override
  String get controllerStatusSuspended => 'Suspended';

  @override
  String controllerStoreOpened(String store) {
    return '$store is now open.';
  }

  @override
  String controllerStoreRejected(String store) {
    return '$store was rejected.';
  }

  @override
  String get controllerStoreRequestsSubtitle =>
      'Wholesalers waiting to open another store.';

  @override
  String get controllerStoreRequestsTitle => 'Store approval requests';

  @override
  String get controllerStoresHeading => 'Stores';

  @override
  String get controllerSuspend => 'Suspend';

  @override
  String get controllerSuspendAccount => 'Suspend account';

  @override
  String get controllerSuspendStore => 'Suspend store';

  @override
  String controllerSuspendStoreMessage(String store) {
    return '$store becomes read only. Its ledger and dues stay visible to the wholesaler, but nothing new can be recorded. Their other stores are unaffected.';
  }

  @override
  String get controllerSuspendStoreTitle => 'Suspend store?';

  @override
  String controllerSuspendWholesalerMessage(String name) {
    return '$name loses access to all business data until you reactivate the account. Nothing is deleted.';
  }

  @override
  String get controllerSuspendWholesalerTitle => 'Suspend wholesaler?';

  @override
  String get controllerTitle => 'Control centre';

  @override
  String get controllerUnknownWholesaler => 'Unknown wholesaler';

  @override
  String controllerWaitingActivation(String name) {
    return '$name is waiting for activation.';
  }

  @override
  String controllerWaitingApproval(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString waiting for approval';
  }

  @override
  String get controllerWaitingInvitations => 'Waiting invitations';

  @override
  String get controllerWaitingInvitationsSubtitle =>
      'Registration links that have not been completed yet.';

  @override
  String get controllerWaitingRegistration => 'Waiting for registration';

  @override
  String get controllerWholesalerAccounts => 'Wholesaler accounts';

  @override
  String get controllerWorkspacePill => 'Controller workspace';

  @override
  String designAgeBandSemantics(String band, String amount, String customers) {
    return '$band: $amount from $customers';
  }

  @override
  String get designAgeOver90 => 'Over 90 days';

  @override
  String get designAgeUndated => 'From paper books';

  @override
  String get designAgeUpTo30 => '0–30 days';

  @override
  String get designAgeUpTo60 => '31–60 days';

  @override
  String get designAgeUpTo90 => '61–90 days';

  @override
  String designAgeingBarSemantics(String summary) {
    return 'Due ageing: $summary';
  }

  @override
  String get designAgeingSubtitle =>
      'Days since each customer last paid. Tap a band to list them.';

  @override
  String get designAgeingTitle => 'Due ageing';

  @override
  String get designAllTimeSubtitle => 'Every entry in this view';

  @override
  String get designAllTimeTitle => 'Since the books opened';

  @override
  String designDueScope(String scope) {
    return 'Outstanding due · $scope';
  }

  @override
  String designEntriesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get designOpenReports => 'Reports';

  @override
  String get designQuickActions => 'Quick actions';

  @override
  String get designRemind => 'Remind';

  @override
  String get designSeeDues => 'See who owes';

  @override
  String designWeekSemantics(String sales, String collected) {
    return 'Last 7 days: sales $sales, collected $collected';
  }

  @override
  String get designWeekSubtitle => 'Sales and collections by day';

  @override
  String get dialogAddCustomer => 'Add customer';

  @override
  String get dialogAddCustomerSubtitle =>
      'Only the starred fields are required.';

  @override
  String get dialogAddPayment => 'Add payment';

  @override
  String get dialogAddSale => 'Add sale';

  @override
  String dialogAdvanceAmount(String amount) {
    return 'Advance $amount';
  }

  @override
  String get dialogAdvancePaid => 'Advance paid';

  @override
  String get dialogAmount => 'Amount';

  @override
  String get dialogAmountAboveZero => 'Enter an amount greater than zero.';

  @override
  String get dialogAmountTooLarge => 'That amount looks too large.';

  @override
  String get dialogBangladeshMobileLength =>
      'A Bangladeshi mobile number has 11 digits, like 01712345678.';

  @override
  String get dialogBkashNumber => 'bKash number';

  @override
  String get dialogBusinessLocation => 'Business location';

  @override
  String get dialogCall => 'Call';

  @override
  String get dialogCallCustomer => 'Call customer';

  @override
  String get dialogChangeEntryDate => 'Change entry date';

  @override
  String get dialogChooseStore => 'Choose at least one store.';

  @override
  String get dialogChooseStoreForCustomer =>
      'Choose at least one store for this customer.';

  @override
  String get dialogCloseDialog => 'Close dialog';

  @override
  String dialogCurrentDue(String amount) {
    return 'Current due $amount';
  }

  @override
  String get dialogCustomerActions => 'Customer actions';

  @override
  String get dialogCustomerDetailsSection => 'Store details';

  @override
  String get dialogCustomerDetailsSubtitle =>
      'Customer identity, location and primary contact.';

  @override
  String get dialogCustomerOrShop => 'Customer / shop';

  @override
  String get dialogDescription => 'Description';

  @override
  String get dialogDescriptionAndDate => 'Description and date';

  @override
  String get dialogDescriptionAndDateSubtitle =>
      'Add a clear reference and confirm when it happened.';

  @override
  String get dialogDifferentBkashNumber => 'Different bKash number';

  @override
  String get dialogDifferentWhatsappNumber => 'Different WhatsApp number';

  @override
  String get dialogDiscardChanges => 'Discard';

  @override
  String get dialogDiscardChangesMessage =>
      'What you typed in this form will be lost.';

  @override
  String get dialogDiscardChangesTitle => 'Discard changes?';

  @override
  String dialogDueAmount(String amount) {
    return 'Due $amount';
  }

  @override
  String get dialogEditCustomer => 'Edit customer';

  @override
  String get dialogEditCustomerSubtitle =>
      'Update the customer profile. The ledger history stays intact.';

  @override
  String get dialogEditEntry => 'Edit entry';

  @override
  String dialogEditEntrySubtitle(String store) {
    return 'Correct this entry in $store. Totals and balances update automatically.';
  }

  @override
  String get dialogEditPayment => 'Edit payment';

  @override
  String get dialogEditSale => 'Edit sale';

  @override
  String get dialogEntryActions => 'Entry actions';

  @override
  String get dialogEntryDate => 'Entry date';

  @override
  String dialogEntryDateSemantics(String date, String day) {
    return 'Entry date, $date, $day. Change date.';
  }

  @override
  String get dialogEntryDetails => 'Entry details';

  @override
  String get dialogEntryDetailsSubtitle =>
      'Choose the entry type, customer and amount.';

  @override
  String get dialogEntryType => 'Entry type';

  @override
  String dialogFieldRequired(String field) {
    return '$field is required.';
  }

  @override
  String dialogFieldTooLong(String field, int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    return '$field must be under $maxString characters.';
  }

  @override
  String get dialogFixHighlightedFields => 'Please fix the highlighted fields.';

  @override
  String get dialogFullySettled => 'Fully settled';

  @override
  String dialogInactiveCustomer(String name) {
    return '$name (Inactive)';
  }

  @override
  String get dialogInvalidAmount => 'Enter a valid amount.';

  @override
  String get dialogInvalidMobileNumber => 'Enter a valid mobile number.';

  @override
  String get dialogKeepEditing => 'Keep editing';

  @override
  String get dialogLedgerReadOnly =>
      'New entries are not available for this ledger right now.';

  @override
  String get dialogLegacyPaymentMethodHelper =>
      'This saved method will be kept unless you choose another.';

  @override
  String get dialogMobile => 'Mobile';

  @override
  String get dialogMobileNumber => 'Mobile number';

  @override
  String get dialogMobileNumberHint =>
      'Enter a mobile number like 01712345678.';

  @override
  String get dialogNidOptional => 'NID or other ID (optional)';

  @override
  String get dialogNoTransactionsMessage =>
      'Sales and payments recorded for this customer appear here with a running due.';

  @override
  String get dialogNoTransactionsTitle => 'No transactions yet';

  @override
  String get dialogNotesOptional => 'Additional notes (optional)';

  @override
  String get dialogNumberTooLong => 'This number is too long.';

  @override
  String get dialogOpeningDue => 'Opening due';

  @override
  String dialogOpeningDueAt(String store) {
    return 'Opening due at $store';
  }

  @override
  String dialogOpeningDueEditHelper(String store) {
    return 'Changing this shifts the balance at $store only.';
  }

  @override
  String dialogOpeningDueNewHelper(String store) {
    return 'Balance carried over from before WholesaleMate. Applies to $store only.';
  }

  @override
  String dialogOpeningDueSuspendedHelper(String store) {
    return '$store is suspended, so this balance is read-only.';
  }

  @override
  String get dialogOtherInformation => 'Other information';

  @override
  String get dialogOtherInformationSubtitle =>
      'Starting balance and optional reference details.';

  @override
  String get dialogOutstandingDue => 'Outstanding due';

  @override
  String get dialogOwnerName => 'Owner name';

  @override
  String get dialogPayFullDue => 'Pay full due';

  @override
  String get dialogPaymentContacts => 'Payment contacts';

  @override
  String get dialogPaymentContactsSubtitle =>
      'Optional numbers used for payment and reminders.';

  @override
  String get dialogPaymentMethod => 'Payment method';

  @override
  String get dialogPaymentMethodBankTransfer => 'Bank transfer';

  @override
  String get dialogPaymentMethodCash => 'Cash';

  @override
  String get dialogPaymentMethodCheque => 'Cheque';

  @override
  String get dialogPaymentMethodOther => 'Other';

  @override
  String get dialogPaymentReceived => 'Payment received';

  @override
  String get dialogPersonInCharge => 'Person in charge';

  @override
  String get dialogPhoneTooManyDigits =>
      'Too many digits. Check the number and try again.';

  @override
  String dialogPickStoreMessage(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'This customer buys from $countString of your stores. Each store keeps its own ledger.';
  }

  @override
  String get dialogProductDescription => 'Product description';

  @override
  String get dialogProductDescriptionHint => 'Example: RFL mug × 20';

  @override
  String get dialogQuickAdd => 'Quick add';

  @override
  String get dialogRecordPayment => 'Record payment';

  @override
  String dialogRecordPaymentSubtitle(String store) {
    return 'Reduces the balance at $store.';
  }

  @override
  String get dialogRecordPaymentTitle => 'Record a payment';

  @override
  String get dialogRecordSale => 'Record sale';

  @override
  String dialogRecordSaleSubtitle(String store) {
    return 'Adds the amount to the balance at $store.';
  }

  @override
  String get dialogRecordSaleTitle => 'Record a sale';

  @override
  String get dialogSaleDefaultDescription => 'Goods sold';

  @override
  String get dialogSameAsPrimaryNumber => 'Same as the primary mobile number';

  @override
  String get dialogSaveChanges => 'Save changes';

  @override
  String get dialogSelectCustomer => 'Select a customer.';

  @override
  String get dialogSelectShop => 'Select a customer';

  @override
  String get dialogSendReminder => 'Send reminder';

  @override
  String get dialogSendRequest => 'Send request';

  @override
  String get dialogShareStatement => 'Share statement';

  @override
  String get dialogShopName => 'Shop name';

  @override
  String get dialogStoreAlreadyCustomer => 'Already a customer here';

  @override
  String get dialogStoreLocation => 'Store location';

  @override
  String get dialogStoreMobileNumber => 'Store mobile number';

  @override
  String get dialogStoreName => 'Store name';

  @override
  String get dialogStoreNameHint => 'Khan Glass';

  @override
  String get dialogStoreNotLinked => 'Not linked yet';

  @override
  String get dialogStoreRemovedEarlier => 'Removed earlier — tick to restore';

  @override
  String get dialogStoreRequestDetails => 'Store details';

  @override
  String get dialogStoreRequestDetailsSubtitle =>
      'What the controller needs to approve the store.';

  @override
  String get dialogStoreRequestNotes =>
      'Anything the controller should know (optional)';

  @override
  String get dialogStoreRequestSubtitle =>
      'Your controller reviews this before the store opens.';

  @override
  String get dialogStoreRequestTitle => 'Request a new store';

  @override
  String dialogStoreRequestUmbrella(String business) {
    return 'This store will sit under $business and keep its own customers, ledger and dues.';
  }

  @override
  String get dialogStoreSuspendedPaused => 'Suspended — assignments are paused';

  @override
  String get dialogStoreSuspendedReadOnly => 'Suspended • read only';

  @override
  String get dialogStoresSection => 'Stores';

  @override
  String get dialogStoresSectionSubtitle =>
      'Which of your stores does this customer buy from? Each store keeps its own ledger, dues and history.';

  @override
  String dialogTextTooLong(int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    return 'This must be under $maxString characters.';
  }

  @override
  String get dialogTooManyDecimals => 'Use no more than 2 decimal places.';

  @override
  String get dialogTotalReceived => 'Total received';

  @override
  String get dialogTotalSales => 'Total sales';

  @override
  String get dialogTransactionHistory => 'Transaction history';

  @override
  String get dialogWhatsappNumber => 'WhatsApp number';

  @override
  String fmtCrore(String amount) {
    return '$amount crore';
  }

  @override
  String fmtDueReminder(String ownerName, String amount, String closing) {
    return 'Assalamualaikum $ownerName bhai,\n\nApnar kache amar $amount taka pawna ache. Doya kore payment korar bebostha korben.\n\n$closing';
  }

  @override
  String fmtLakh(String amount) {
    return '$amount lakh';
  }

  @override
  String fmtReceipt(
      String ownerName, String body, String balance, String closing) {
    return 'Assalamualaikum $ownerName bhai,\n\n$body\n$balance\n\n$closing';
  }

  @override
  String fmtReceiptBalanceAdvance(String amount) {
    return 'Ekhon apnar ogrim joma $amount.';
  }

  @override
  String fmtReceiptBalanceDue(String amount) {
    return 'Ekhon apnar baki $amount.';
  }

  @override
  String get fmtReceiptBalanceSettled =>
      'Apnar hisab porishodh, kono baki nei.';

  @override
  String fmtReceiptPayment(String date, String amount) {
    return '$date tarikhe apnar kach theke $amount joma peyechi.';
  }

  @override
  String fmtReceiptPaymentBy(String date, String amount, String method) {
    return '$date tarikhe apnar kach theke $amount joma peyechi ($method).';
  }

  @override
  String fmtReceiptSale(String date, String amount) {
    return '$date tarikhe apnar hisabe $amount bikri lekha hoyeche.';
  }

  @override
  String get fmtReminderThanks => 'Dhonnobad.';

  @override
  String fmtReminderThanksSigned(String signature) {
    return 'Dhonnobad,\n\n$signature';
  }

  @override
  String get homeAccountMenu => 'Account menu';

  @override
  String get homeAccountingCalculator => 'Accounting calculator';

  @override
  String homeAccountsNeedCollection(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString active accounts need collection',
      one: '1 active account needs collection',
    );
    return '$_temp0';
  }

  @override
  String get homeAccountsNeedingAttention => 'Accounts needing attention';

  @override
  String homeAccountsWithOpenBalance(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString accounts have an open balance',
      one: '1 account has an open balance',
    );
    return '$_temp0';
  }

  @override
  String homeAcrossStores(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Across $countString stores';
  }

  @override
  String homeActiveCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString active';
  }

  @override
  String get homeActiveCustomerBalances => 'Active customer balances';

  @override
  String homeActiveInactiveCount(int active, int inactive) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat inactiveNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String inactiveString = inactiveNumberFormat.format(inactive);

    return '$activeString active • $inactiveString inactive';
  }

  @override
  String get homeAdd => 'Add';

  @override
  String get homeAddCustomer => 'Add customer';

  @override
  String get homeAddCustomerFirst =>
      'Add a customer before recording a transaction.';

  @override
  String get homeAddFirstCustomer => 'Add your first customer';

  @override
  String get homeAddsToBalance => 'Adds to the customer balance';

  @override
  String get homeAll => 'All';

  @override
  String get homeAllBalancesSettled =>
      'All active customer balances are settled';

  @override
  String get homeAllStores => 'All stores';

  @override
  String get homeAllStoresSuspendedMessage =>
      'Contact your controller to reactivate a store. You can still open a suspended store from the switcher to review its ledger and dues.';

  @override
  String get homeAllStoresSuspendedTitle => 'All stores are suspended';

  @override
  String get homeAllStoresSuspendedWrite =>
      'Every one of your stores is suspended. Contact your controller to reactivate one before recording anything.';

  @override
  String get homeAllSuspendedSubtitle => 'Every store is currently suspended';

  @override
  String get homeAnyDate => 'Any date';

  @override
  String get homeAppLock => 'App lock';

  @override
  String get homeApplyAgain => 'Apply again';

  @override
  String homeBalanceLabel(String label) {
    return '$label balance';
  }

  @override
  String get homeBusinessOverview => 'Business overview';

  @override
  String homeBusinessReceivables(String business) {
    return '$business outstanding due';
  }

  @override
  String homeCallOwner(String name) {
    return 'Call $name';
  }

  @override
  String get homeChangePassword => 'Change password';

  @override
  String homeChangePasswordMessage(String email) {
    return 'We will email a secure link to $email. Open it to choose a new password.';
  }

  @override
  String get homeChooseAllHint =>
      'Choose All to return to your complete customer list.';

  @override
  String get homeChooseStoreFirst =>
      'Choose which store this belongs to first.';

  @override
  String get homeChooseStoreForEntry =>
      'Each store keeps its own ledger. Choose the store this entry belongs to.';

  @override
  String get homeChooseWhatToRecord => 'Choose what you want to record.';

  @override
  String get homeClearFilters => 'Clear filters';

  @override
  String get homeCollect => 'Collect';

  @override
  String get homeCollectStoreSuspended =>
      'This store is suspended, so payments cannot be recorded';

  @override
  String get homeCombined => 'Combined';

  @override
  String get homeCombinedDue => 'Combined due';

  @override
  String homeCombinedView(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Combined view of $countString active stores';
  }

  @override
  String get homeControllerReviewsFirst => 'Your controller reviews it first';

  @override
  String get homeCouldNotOpenWhatsApp => 'Could not open WhatsApp.';

  @override
  String get homeCouldNotRecordTransaction =>
      'Could not record the transaction.';

  @override
  String get homeCouldNotSaveCustomer => 'Could not save the customer.';

  @override
  String get homeCouldNotSendStoreRequest =>
      'Could not send the store request.';

  @override
  String get homeCouldNotStartCall => 'Could not start the call.';

  @override
  String get homeCouldNotUndoStatus =>
      'Could not undo the customer status change.';

  @override
  String get homeCouldNotUpdateCustomerStatus =>
      'Could not update the customer status.';

  @override
  String get homeCouldNotUpdateEntry => 'Could not update the entry.';

  @override
  String get homeCurrentStore => 'Current store';

  @override
  String get homeCustomRange => 'Custom range…';

  @override
  String get homeCustomerActions => 'Customer actions';

  @override
  String homeCustomerActiveAgain(String shop) {
    return '$shop is active again.';
  }

  @override
  String homeCustomerAddedToStore(String shop, String store) {
    return '$shop added to $store.';
  }

  @override
  String homeCustomerAddedToStores(String shop, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$shop added to $countString stores.';
  }

  @override
  String homeCustomerCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString customers',
      one: '1 customer',
    );
    return '$_temp0';
  }

  @override
  String homeCustomerMarkedInactive(String shop) {
    return '$shop marked inactive.';
  }

  @override
  String homeCustomerSavedOffline(String shop) {
    return '$shop is saved on this device and will sync when the connection is back.';
  }

  @override
  String homeCustomerStatusChangedOffline(String shop) {
    return '$shop is changed on this device only and will sync when the connection is back.';
  }

  @override
  String homeCustomerStatusRestored(String shop) {
    return '$shop status restored.';
  }

  @override
  String homeCustomerStatusRestoredOffline(String shop) {
    return '$shop status is restored on this device only and will sync when the connection is back.';
  }

  @override
  String homeCustomerUpdated(String shop) {
    return '$shop updated.';
  }

  @override
  String homeCustomerUpdatedOffline(String shop) {
    return '$shop is updated on this device only and will sync when the connection is back.';
  }

  @override
  String homeCustomerUpdatedRemoved(String shop, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString stores',
      one: '1 store',
    );
    return '$shop updated and removed from $_temp0. Their history there is kept.';
  }

  @override
  String get homeCustomersEmptySubtitle =>
      'Add the retailers you supply on credit';

  @override
  String homeCustomersWithOpenBalance(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString with an open balance';
  }

  @override
  String homeDashboardSubtitle(String scope) {
    return '$scope • live ledger totals';
  }

  @override
  String homeDashboardSubtitleWithShop(String shop, String scope) {
    return '$shop • $scope • live ledger totals';
  }

  @override
  String get homeDeleteAccount => 'Delete account';

  @override
  String get homeDeletedCustomer => 'Deleted customer';

  @override
  String get homeDueManagement => 'Due management';

  @override
  String homeDuePausedAtStores(String shop, String stores) {
    return '$shop\'s due is at $stores, which is not taking new entries for them. Re-add them to that store, or wait for it to be reactivated, to record the payment.';
  }

  @override
  String homeDueSharePercent(String percent) {
    return '$percent% of total due';
  }

  @override
  String homeDueShareSemantics(String percent) {
    return '$percent percent of total outstanding due';
  }

  @override
  String homeDueShownSummary(String amount, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$amount shown • $countString accounts with a balance';
  }

  @override
  String get homeDuesEmptyAllSettled =>
      'Every customer has settled up. Balances appear here automatically when a credit sale is recorded.';

  @override
  String get homeDuesEmptyInactiveHint =>
      'Active customers are settled. Use Include inactive above to review archived balances.';

  @override
  String get homeDuesEmptyNoCustomers =>
      'Add customers and record sales to start tracking dues.';

  @override
  String get homeDuesSubtitle => 'Active customer balances and reminders';

  @override
  String get homeDuesSubtitleAll => 'Active and inactive customer balances';

  @override
  String get homeEditCustomer => 'Edit customer';

  @override
  String homeEntryCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get homeEntrySavedOffline =>
      'Entry saved on this device only. It will sync to the server when the connection is back.';

  @override
  String get homeEntryStoreUnavailable =>
      'The store this entry belongs to is no longer available.';

  @override
  String get homeEntryUpdated =>
      'Entry updated. All balances have been recalculated.';

  @override
  String get homeEntryUpdatedOffline =>
      'Entry updated on this device only. It will sync to the server when the connection is back.';

  @override
  String get homeEveryoneSettled => 'Every customer is settled up.';

  @override
  String get homeExportCustomersCsv => 'Export customers as CSV';

  @override
  String get homeExportEntriesCsv => 'Export entries as CSV';

  @override
  String get homeFallbackStoreName => 'the store';

  @override
  String homeFilterActive(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Active ($countString)';
  }

  @override
  String homeFilterAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All ($countString)';
  }

  @override
  String homeFilterInactive(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Inactive ($countString)';
  }

  @override
  String get homeFiltered => 'FILTERED';

  @override
  String homeGreetingAfternoon(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'Good evening, $name';
  }

  @override
  String homeGreetingMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String homeHeldAdvance(String amount) {
    return '$amount advance';
  }

  @override
  String homeHeldBoth(String due, String advance) {
    return '$due and $advance';
  }

  @override
  String homeHeldDue(String amount) {
    return '$amount due';
  }

  @override
  String get homeHighestDues => 'Highest dues';

  @override
  String get homeInactive => 'Inactive';

  @override
  String homeIncludeInactive(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Include inactive ($countString)';
  }

  @override
  String homeLastPaid(String date) {
    return 'Last paid $date';
  }

  @override
  String homeLastPaidWithAge(String date, String days) {
    return 'Last paid $date · $days days ago';
  }

  @override
  String get homeLatestActivity => 'Latest ledger activity';

  @override
  String get homeLedgerAction => 'Ledger';

  @override
  String get homeLedgerCustomerInactive =>
      'This customer is inactive. Reactivate them in Customers before adding an entry.';

  @override
  String homeLedgerCustomerUnassigned(String shop, String store) {
    return '$shop is no longer assigned to $store. Reactivate the store assignment before adding entries.';
  }

  @override
  String homeLedgerStoreSuspended(String store) {
    return '$store is suspended. Its history is available, but ledger changes are paused.';
  }

  @override
  String get homeLiveSnapshot => 'Live snapshot';

  @override
  String get homeMarkInactive => 'Mark inactive';

  @override
  String get homeMarkInactiveMessage =>
      'They will be removed from dashboard totals and activity in every store. You can reactivate them anytime from Customers.';

  @override
  String homeMarkInactiveMessageWithBalance(String balances) {
    return 'They will be removed from dashboard totals and activity in every store. Their $balances and full history will be kept. You can reactivate them anytime from Customers.';
  }

  @override
  String homeMarkInactiveTitle(String shop) {
    return 'Mark $shop inactive?';
  }

  @override
  String get homeMoveEntryMessage =>
      'Changing the customer or entry type recalculates both affected balances immediately.';

  @override
  String get homeMoveEntryTitle => 'Move this ledger entry?';

  @override
  String homeNeverPaidWithAge(String days) {
    return 'No payment yet · owing for $days days';
  }

  @override
  String get homeNewEntry => 'New entry';

  @override
  String get homeNewLedgerEntry => 'New ledger entry';

  @override
  String homeNoActiveCustomerInStore(String store) {
    return 'No active customer belongs to $store yet.';
  }

  @override
  String get homeNoActiveOutstandingDues => 'No active outstanding dues';

  @override
  String get homeNoActiveStores => 'No active stores yet.';

  @override
  String get homeNoCustomersInView => 'No customers in this view';

  @override
  String get homeNoCustomersMessage =>
      'Add the retailers you supply. Their sales, payments and dues are tracked automatically.';

  @override
  String get homeNoCustomersYet => 'No customers yet';

  @override
  String homeNoDueToCollectHere(String shop) {
    return '$shop has no outstanding due to collect here.';
  }

  @override
  String get homeNoInactiveCustomers => 'No inactive customers';

  @override
  String get homeNoMatchingCustomers => 'No matching customers';

  @override
  String get homeNoMatchingEntries => 'No matching entries';

  @override
  String get homeNoMobileNumber => 'No mobile number saved for this customer.';

  @override
  String get homeNoOutstandingDues => 'No outstanding dues';

  @override
  String get homeNoStoreApproved =>
      'No store has been approved for your account yet.';

  @override
  String get homeNoStoreMessage =>
      'Customers, sales and dues all belong to a store. Request one and your controller will review it.';

  @override
  String get homeNoStoreSubtitle =>
      'Your account is ready — it just needs a store';

  @override
  String get homeNoStoreYet => 'No store yet';

  @override
  String get homeNoTransactionsMessage =>
      'Record a credit sale or a collection and it appears here instantly.';

  @override
  String get homeNoTransactionsTitle => 'No transactions yet';

  @override
  String get homeNoTransactionsYet => 'No transactions yet.';

  @override
  String homeOfflineChangeRejected(String reason) {
    return 'A change saved while offline was rejected and has been rolled back. $reason';
  }

  @override
  String get homeOutstandingDue => 'Outstanding due';

  @override
  String get homeOutstandingReceivables => 'Outstanding due';

  @override
  String homePasswordLinkSent(String email) {
    return 'Password link sent to $email. Check the inbox and spam folder.';
  }

  @override
  String homePaymentRecorded(String amount) {
    return 'Payment of $amount recorded.';
  }

  @override
  String homePlusAdvance(String amount) {
    return '+ $amount advance';
  }

  @override
  String get homePrivacyPolicy => 'Privacy policy';

  @override
  String get homeReactivate => 'Reactivate';

  @override
  String get homeReactivateBeforeCollecting =>
      'Reactivate this customer before collecting';

  @override
  String homeReactivateBeforeEntry(String shop) {
    return 'Reactivate $shop before recording a new entry.';
  }

  @override
  String get homeReceived => 'Received';

  @override
  String homeReceivedAmount(String amount) {
    return 'received $amount';
  }

  @override
  String get homeRecentTransactions => 'Recent entries';

  @override
  String get homeRecordAPayment => 'Record a payment';

  @override
  String get homeRecordFirstSale => 'Record the first sale';

  @override
  String get homeRecordPayment => 'Record payment';

  @override
  String get homeRecordSale => 'Record sale';

  @override
  String get homeReducesBalance => 'Reduces the customer balance';

  @override
  String homeRejectionReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String homeReportsSubtitle(String scope) {
    return '$scope · sales, collections and follow-ups';
  }

  @override
  String get homeRequestNewStore => 'Request a new store';

  @override
  String get homeRequestStore => 'Request a store';

  @override
  String homeSaleRecorded(String amount) {
    return 'Sale of $amount recorded.';
  }

  @override
  String homeSalesAmount(String amount) {
    return 'sales $amount';
  }

  @override
  String get homeSaveChanges => 'Save changes';

  @override
  String get homeSearchCustomers => 'Search customers';

  @override
  String get homeSearchCustomersHint =>
      'Search shop, owner, mobile or location';

  @override
  String get homeSearchDuesCompact => 'Search shop, number or note';

  @override
  String get homeSearchDuesHint =>
      'Search shop, owner, number, location or note';

  @override
  String get homeSearchEntries => 'Search entries';

  @override
  String get homeSearchEntriesHint => 'Search shop, description or method';

  @override
  String get homeSectionCalculator => 'Calculator';

  @override
  String get homeSectionCustomers => 'Customers';

  @override
  String get homeSectionDashboard => 'Dashboard';

  @override
  String get homeSectionDues => 'Dues';

  @override
  String get homeSectionEntries => 'Entries';

  @override
  String get homeSectionReports => 'Reports';

  @override
  String homeSelectedStoreSuspended(String store) {
    return '$store is suspended. You can review its ledger and dues, but new entries and edits are paused until your controller reactivates it.';
  }

  @override
  String get homeSendLink => 'Send link';

  @override
  String get homeSendReceipt => 'Send receipt';

  @override
  String get homeSendReminder => 'Send reminder';

  @override
  String get homeServerRefusedQueuedChange =>
      'The server refused the queued change.';

  @override
  String get homeSettings => 'Settings';

  @override
  String get homeShowEntriesDated => 'Show entries dated';

  @override
  String get homeSignOutFailed =>
      'Could not sign out. Check your connection and try again.';

  @override
  String get homeSignOutMessage =>
      'You will need your email and password to sign back in.';

  @override
  String get homeSignOutTitle => 'Sign out of WholesaleMate?';

  @override
  String get homeSort => 'Sort';

  @override
  String get homeSortHighestDue => 'Highest due';

  @override
  String get homeSortLongestUnpaid => 'Longest unpaid';

  @override
  String get homeSortRecent => 'Recently added';

  @override
  String get homeSortShopName => 'Shop name';

  @override
  String get homeStoreActive => 'Active';

  @override
  String homeStoreActiveAt(String location) {
    return 'Active • $location';
  }

  @override
  String homeStoreAwaitingApproval(String store) {
    return '$store is awaiting approval';
  }

  @override
  String homeStoreNotApproved(String store) {
    return '$store was not approved';
  }

  @override
  String get homeStorePerformance => 'Store performance';

  @override
  String get homeStorePerformanceSubtitle =>
      'Each store\'s own books, side by side';

  @override
  String get homeStoreRequestDeclined =>
      'Your controller declined this request. You can correct the details and apply again.';

  @override
  String get homeStoreRequestReviewing =>
      'Your controller is reviewing this request. The store opens as soon as it is approved.';

  @override
  String get homeStoreRequestSavedOffline =>
      'Request saved on this device and will be sent when the connection is back.';

  @override
  String homeStoreRequestSent(String store) {
    return 'Request sent. $store opens once your controller approves it.';
  }

  @override
  String homeStoreRequestStillPending(String store) {
    return 'Your request for $store is still awaiting review.';
  }

  @override
  String homeStoreSuspendedCannotEdit(String store) {
    return '$store is suspended, so its entries cannot be edited right now.';
  }

  @override
  String homeStoreSuspendedEntriesPaused(String store) {
    return '$store is suspended, so new entries are paused.';
  }

  @override
  String homeStoreSuspendedNoNewEntries(String store) {
    return '$store is suspended. You can review its ledger, but new entries are not accepted until the controller reactivates it.';
  }

  @override
  String get homeStoreSuspendedReadOnly => 'Suspended • read only';

  @override
  String get homeStoreWaitingApproval => 'Waiting for approval';

  @override
  String get homeStores => 'Stores';

  @override
  String get homeSuspendedTag => 'suspended';

  @override
  String get homeSyncingLedger => 'Syncing your live business ledger';

  @override
  String homeTodayAmount(String amount) {
    return 'Today $amount';
  }

  @override
  String get homeTodayReceived => 'Today received';

  @override
  String get homeTodaySales => 'Today sales';

  @override
  String get homeTotalCustomers => 'Total customers';

  @override
  String get homeTotalOutstandingDue => 'Total outstanding due';

  @override
  String get homeTotalReceived => 'Total received';

  @override
  String get homeTotalSales => 'Total sales';

  @override
  String get homeTransactionsSubtitle => 'Every sale and payment, newest first';

  @override
  String get homeTransactionsTitle => 'Entries';

  @override
  String get homeTryAnotherSearch => 'Try another search term or filter.';

  @override
  String get homeTryDifferentCustomerSearch =>
      'Try a different shop name, owner or number.';

  @override
  String get homeTryDifferentShopOrOwner =>
      'Try a different shop or owner name.';

  @override
  String get homeUndo => 'Undo';

  @override
  String get homeUnknownStore => 'Unknown store';

  @override
  String get homeViewAll => 'View all';

  @override
  String get homeWaitingControllerApproval => 'Waiting for controller approval';

  @override
  String get homeWholesaler => 'Wholesaler';

  @override
  String get homeWorkspaceAwaitingMessage =>
      'Your controller is reviewing this request. The workspace opens as soon as the store is approved.';

  @override
  String get homeWorkspaceHeading => 'Workspace';

  @override
  String get homeWorkspaceRefreshFailed =>
      'Your workspace could not be refreshed';

  @override
  String get languageBangla => 'বাংলা';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHint =>
      'Changes the language on this phone only. Amounts, names and records are not changed.';

  @override
  String get languageSystem => 'Phone\'s language';

  @override
  String get languageTitle => 'Language';

  @override
  String get lockBody =>
      'Unlock with your fingerprint, face or screen lock to see your ledgers.';

  @override
  String get lockNotChanged => 'App lock was not changed.';

  @override
  String get lockPromptHint => 'Confirm it is you to continue';

  @override
  String get lockPromptTitle => 'Verify it’s you';

  @override
  String get lockReasonTurnOff => 'Confirm to turn off app lock';

  @override
  String get lockReasonTurnOn => 'Confirm to turn on app lock';

  @override
  String get lockReasonUnlock => 'Unlock WholesaleMate';

  @override
  String get lockSettingNote =>
      'This setting applies to this phone only. Your phone checks your fingerprint or face; WholesaleMate never receives it.';

  @override
  String get lockSettingOn =>
      'Ask for your fingerprint, face or screen lock when WholesaleMate opens and after a minute away.';

  @override
  String get lockSettingTitle => 'App lock';

  @override
  String get lockSettingUnavailable =>
      'Set up a screen lock in your phone\'s settings to use app lock.';

  @override
  String get lockSignOutInstead => 'Sign out instead';

  @override
  String get lockTitle => 'WholesaleMate is locked';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockUnlockFailedHint =>
      'Not unlocked. Tap Unlock to try again — your phone\'s PIN, pattern or password works too. Still stuck? Sign out, then sign in with your WholesaleMate password.';

  @override
  String get lockWaiting => 'Waiting for unlock…';

  @override
  String get msgCopied => 'Message copied.';

  @override
  String get msgCopy => 'Copy message';

  @override
  String get msgCouldNotOpenSms => 'Could not open the messaging app.';

  @override
  String get msgNoNumber => 'No number saved';

  @override
  String get msgReceiptTitle => 'Receipt';

  @override
  String get msgReminderTitle => 'Payment reminder';

  @override
  String get msgShare => 'Share with another app';

  @override
  String get msgSms => 'SMS';

  @override
  String msgTo(String shopName) {
    return 'To $shopName';
  }

  @override
  String get msgWhatsApp => 'WhatsApp';

  @override
  String get privacyChangesBody =>
      'If these practices change, this policy and its updated date will be revised in the app and on the WholesaleMate website.';

  @override
  String get privacyChangesTitle => 'Changes to this policy';

  @override
  String get privacyChildrenBody =>
      'WholesaleMate is a business bookkeeping tool for adult business operators. It is not directed to children, and accounts are only created through a business invitation.';

  @override
  String get privacyChildrenTitle => 'Children';

  @override
  String get privacyContactBody =>
      'For privacy questions, corrections, access or deletion requests, contact connect@impact-sol.com. WholesaleMate is a product of Impact Sol.';

  @override
  String get privacyContactTitle => 'Privacy contact';

  @override
  String get privacyCopyFailed =>
      'Could not copy. Select the request text below.';

  @override
  String get privacyCopyRequest => 'Copy deletion request';

  @override
  String get privacyCrashBody =>
      'When the Android app crashes or hits an unexpected error, Google Firebase Crashlytics receives a crash report so the problem can be found and fixed. A report contains the error description and stack trace, the app version, device model and operating system version, app session timing and other technical details at the time of the crash, and a random installation identifier used to count affected installations. WholesaleMate does not attach your account, customer or ledger records to crash reports, and they are not used for advertising. Crashlytics keeps crash reports and their identifiers for 90 days.';

  @override
  String get privacyCrashTitle => 'Crash reports';

  @override
  String get privacyDataBody =>
      'WholesaleMate stores your sign-in email, account identifier, business and store details, and the customer and ledger information you enter. Customer information can include names, phone numbers, addresses, optional national ID and payment contact numbers, notes, sales, payments and balances. Only enter information you are authorised to use; optional identity fields can be left blank.';

  @override
  String get privacyDataTitle => 'Data used by WholesaleMate';

  @override
  String get privacyDeleteAccount => 'Delete account';

  @override
  String get privacyDeleteHandling =>
      'Requests are handled manually. Send the email from your account’s email address so support can verify ownership. You can also request deletion by email without signing in or installing the app. Never include a password or national ID document.';

  @override
  String get privacyDeleteIntro =>
      'Request permanent deletion of your sign-in account and associated business, store, customer and ledger data. You will lose access to these records when deletion is completed. Save any records you need before submitting your request.';

  @override
  String get privacyDeleteRetention =>
      'If particular records must be retained by law, support will explain which records, why, and for how long. Suspending an account is not deletion. Support will confirm when your request is completed.';

  @override
  String get privacyDeleteTitle => 'Delete your WholesaleMate account';

  @override
  String privacyEmailNotOpened(String email) {
    return 'Could not open an email app. Copy the request below and email it to $email.';
  }

  @override
  String get privacyEmailOpened =>
      'Send the email in your email app to submit your request. Your account has not been deleted.';

  @override
  String get privacyEmailRequest => 'Email deletion request';

  @override
  String get privacyLockBody =>
      'If you turn on app lock, Android checks your fingerprint, face or screen lock before WholesaleMate opens. WholesaleMate only learns whether unlocking succeeded and never receives biometric data. The setting is stored on your device.';

  @override
  String get privacyLockTitle => 'App lock';

  @override
  String get privacyMenuTooltip => 'Privacy and account deletion';

  @override
  String get privacyOpeningEmail => 'Opening email…';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyPurposeBody =>
      'This information supports sign-in, account approval, store management and bookkeeping. Your business can access its records. The WholesaleMate system controller can access business and customer records to administer the service. This app does not integrate advertising or sell customer information.';

  @override
  String get privacyPurposeTitle => 'Purpose and access';

  @override
  String privacyRequestCopied(String email) {
    return 'Request copied. Email it to $email to submit it.';
  }

  @override
  String get privacyRequestDeletion => 'Request account deletion';

  @override
  String get privacyRequestText => 'Request text';

  @override
  String get privacyRetentionBody =>
      'Records are retained while your account is in use. Inactive customer records and suspended accounts keep their ledger history; making an account inactive does not delete its data. You can request deletion of your account and associated data below. Requests are handled manually after verifying account ownership. If a legal obligation requires retaining particular records, support will explain which records, the reason and the applicable period.';

  @override
  String get privacyRetentionTitle => 'Retention and deletion';

  @override
  String get privacySharingBody =>
      'If you open a WhatsApp reminder, the selected customer’s phone number and prepared reminder are passed to WhatsApp. You decide whether to send it. Opening support or deletion email passes your drafted message to your email app. Those services handle messages under their own privacy policies.';

  @override
  String get privacySharingTitle => 'Messages you choose to share';

  @override
  String get privacyStorageBody =>
      'Google Firebase Authentication manages sign-in and Cloud Firestore stores account and business records. Data is transmitted using encrypted connections. Firebase Authentication also processes IP addresses, app identifiers and SDK/device platform information to run the service and prevent abuse. Firestore may cache records on your device for offline use. Use a device screen lock and clear this app’s storage before giving your device to someone else.';

  @override
  String get privacyStorageTitle => 'Storage and service providers';

  @override
  String get privacyUpdated => 'Updated 23 November 2026';

  @override
  String reportBarTooltip(String label, String sales, String collected) {
    return '$label\nSales $sales\nCollected $collected';
  }

  @override
  String get reportByDay => 'By day';

  @override
  String get reportByMonth => 'By month';

  @override
  String get reportByStoreSubtitle =>
      'Activity in this period, with each store\'s due today';

  @override
  String get reportByStoreTitle => 'By store';

  @override
  String get reportCollectionRate => 'Collection rate';

  @override
  String get reportColumnDueNow => 'Due now';

  @override
  String get reportColumnPeriod => 'Period';

  @override
  String get reportColumnStore => 'Store';

  @override
  String reportCreditSaleCount(int count, String countText) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText credit sales',
      one: '1 credit sale',
    );
    return '$_temp0';
  }

  @override
  String get reportDuesChange => 'Dues change';

  @override
  String get reportEmptyMessage =>
      'Choose a longer period, or record sales and collections to see them here.';

  @override
  String get reportEmptyTitle => 'No entries in this period';

  @override
  String reportFollowUpNone(String days) {
    return 'Every customer who owes money has paid within the last $days days.';
  }

  @override
  String reportFollowUpSubtitle(String days) {
    return 'Owes money and no payment for $days+ days';
  }

  @override
  String get reportFollowUpTitle => 'Needs follow-up';

  @override
  String reportLastPaidDaysAgo(String days) {
    return 'Last paid $days days ago';
  }

  @override
  String get reportMethodNotSpecified => 'Not specified';

  @override
  String get reportMethodsTitle => 'Collections by method';

  @override
  String get reportNoChange => 'No change';

  @override
  String get reportNoPaymentRecorded => 'No payment recorded';

  @override
  String get reportNoSales => 'No sales in this period';

  @override
  String get reportOfSalesCollected => 'Of sales collected';

  @override
  String get reportOweLess => 'Customers owe less';

  @override
  String get reportOweMore => 'Customers owe more';

  @override
  String reportPaymentCount(int count, String countText) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText payments',
      one: '1 payment',
    );
    return '$_temp0';
  }

  @override
  String reportPeak(String amount) {
    return 'Peak $amount';
  }

  @override
  String get reportPeriodCustom => 'Custom';

  @override
  String get reportPeriodCustomPick => 'Custom…';

  @override
  String get reportPeriodHelp => 'Report period';

  @override
  String get reportPeriodLast7Days => 'Last 7 days';

  @override
  String get reportPeriodLastMonth => 'Last month';

  @override
  String get reportPeriodThisMonth => 'This month';

  @override
  String get reportPeriodThisYear => 'This year';

  @override
  String reportRangeDays(int count, String countText) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countText days',
      one: '1 day',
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
      other: '$countText sales',
      one: '1 sale',
    );
    return '$_temp0';
  }

  @override
  String get reportShowChart => 'Show chart';

  @override
  String get reportShowList => 'Show as list';

  @override
  String get reportTopBuyersSubtitle => 'Largest credit sales in this period';

  @override
  String get reportTopBuyersTitle => 'Top buyers';

  @override
  String get reportTrendTitle => 'Sales and collections';

  @override
  String get statementAllEntries => 'All entries';

  @override
  String statementAllEntriesTo(String date) {
    return 'All entries to $date';
  }

  @override
  String statementAmountAdvance(String amount) {
    return '$amount advance';
  }

  @override
  String statementAmountDue(String amount) {
    return '$amount due';
  }

  @override
  String get statementBalance => 'Balance';

  @override
  String get statementBalanceBroughtForward => 'Balance brought forward';

  @override
  String get statementBroughtForward => 'Brought forward';

  @override
  String get statementClosingBalance => 'Closing balance';

  @override
  String get statementColumnDate => 'Date';

  @override
  String get statementColumnDetails => 'Details';

  @override
  String statementContinued(String heading) {
    return '$heading (continued)';
  }

  @override
  String get statementExportFailed =>
      'Could not export the file. Please try again.';

  @override
  String statementExportSubject(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'customers': 'WholesaleMate customers export',
        'entries': 'WholesaleMate entries export',
        'other': 'WholesaleMate $kind export',
      },
    );
    return '$_temp0';
  }

  @override
  String statementFooter(String date) {
    return 'Generated $date with WholesaleMate. Please report any difference promptly.';
  }

  @override
  String get statementFor => 'Statement for';

  @override
  String get statementHeading => 'Account statement';

  @override
  String get statementNoEntries => 'No entries in this period.';

  @override
  String get statementNoWhatsApp =>
      'No WhatsApp number saved for this customer. Use Share text instead.';

  @override
  String get statementOpeningBalance => 'Opening balance';

  @override
  String statementPageOf(String page, String count) {
    return 'Page $page of $count';
  }

  @override
  String get statementPdfFailed =>
      'Could not create the PDF. Please try again.';

  @override
  String statementPdfTitle(String shop) {
    return 'Statement — $shop';
  }

  @override
  String get statementPeriodHelp => 'Statement period';

  @override
  String get statementPreparingPdf => 'Preparing PDF…';

  @override
  String get statementSendWhatsApp => 'Send on WhatsApp';

  @override
  String get statementShareFailed => 'Could not open the share sheet.';

  @override
  String get statementSharePdf => 'Share PDF';

  @override
  String get statementShareText => 'Share text';

  @override
  String statementTextBalance(String balance) {
    return 'Balance: $balance';
  }

  @override
  String statementTextBroughtForward(String balance) {
    return 'Brought forward: $balance';
  }

  @override
  String statementTextGenerated(String date) {
    return 'Generated $date with WholesaleMate';
  }

  @override
  String statementTextLatest(String shown, String total) {
    return 'Latest $shown of $total entries:';
  }

  @override
  String statementTextPayments(String amount) {
    return 'Payments: $amount';
  }

  @override
  String statementTextSales(String amount) {
    return 'Sales: $amount';
  }

  @override
  String get statementTitle => 'Account statement';

  @override
  String statementTitleFor(String shop) {
    return 'Account statement — $shop';
  }

  @override
  String get statementWhatsAppFailed => 'Could not open WhatsApp.';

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
  String get summaryShare => 'Share summary';

  @override
  String get svcAccountNotCreated => 'Firebase did not create the account.';

  @override
  String get svcAccountStatusFailed => 'Could not update account status.';

  @override
  String get svcApproveRequestFailed => 'Could not approve the store request.';

  @override
  String get svcAuthEmailInUse =>
      'An account already exists for this email. Use Sign in or Forgot password.';

  @override
  String get svcAuthIncorrectCredentials => 'Incorrect username or password.';

  @override
  String get svcAuthInvalidEmail => 'Enter a valid email address.';

  @override
  String get svcAuthNetwork => 'Please check your internet connection.';

  @override
  String get svcAuthSessionExpired =>
      'Your session has expired. Sign in again and try once more.';

  @override
  String get svcAuthTooManyRequests =>
      'Too many requests. Please wait a few minutes and try again.';

  @override
  String get svcAuthUserDisabled =>
      'This account has been disabled. Ask your controller for help.';

  @override
  String get svcAuthWeakPassword => 'Use a stronger password.';

  @override
  String get svcBusinessNameLength =>
      'Business name must be between 1 and 160 characters.';

  @override
  String get svcCancelInviteFailed => 'Could not cancel the invitation.';

  @override
  String get svcChooseActiveOrSuspended => 'Choose active or suspended.';

  @override
  String get svcControllerLoginRequired =>
      'Sign in as a controller to continue.';

  @override
  String get svcCreateAccountFailed =>
      'Could not create the account. Please try again.';

  @override
  String get svcCreateInviteFailed =>
      'Could not create the wholesaler invitation.';

  @override
  String get svcEmailInvalid => 'Enter a valid email address.';

  @override
  String get svcEmailNotVerified =>
      'Email is not verified yet. Open the link we sent, then try again.';

  @override
  String get svcEmailTooLong => 'The email address is too long.';

  @override
  String get svcEmailWithoutSlash => 'Enter a valid email without a slash.';

  @override
  String get svcInvitationExists =>
      'An invitation already exists for this email.';

  @override
  String get svcInvitationFailed =>
      'Could not complete the invitation. Check your connection and try again.';

  @override
  String get svcInvitationNotAllowed =>
      'This invitation cannot be completed. Ask your controller to check that the invitation is active and uses this email.';

  @override
  String get svcNoEmailForAccount =>
      'Firebase did not return an email for this account.';

  @override
  String get svcOwnerNameLength =>
      'Owner name must be between 1 and 120 characters.';

  @override
  String get svcPasswordResetFailed =>
      'Could not send the password reset email.';

  @override
  String get svcPhoneLength =>
      'Phone number must be between 7 and 32 characters.';

  @override
  String get svcReasonTooLong => 'The reason is too long.';

  @override
  String get svcRejectRequestFailed => 'Could not reject the store request.';

  @override
  String get svcRequestAlreadyReviewed =>
      'This request has already been reviewed.';

  @override
  String get svcRequestNoWholesaler =>
      'The request has no wholesaler attached.';

  @override
  String get svcResendVerificationFailed =>
      'Could not resend the verification email. Please try again.';

  @override
  String get svcResetEmailFailed =>
      'Could not send the reset email. Please try again.';

  @override
  String get svcSignInFailed => 'Could not sign in. Please try again.';

  @override
  String get svcSignInToVerify => 'Sign in again to verify your email.';

  @override
  String get svcSignUpFailed =>
      'Could not create your workspace. Check your connection and try again.';

  @override
  String get svcSignUpNotAllowed =>
      'This account could not be set up. If you were invited, ask your controller to check the invitation; otherwise sign out and try again.';

  @override
  String get svcStoreStatusFailed => 'Could not update the store status.';

  @override
  String get svcTooManyVerificationEmails =>
      'Too many verification emails were requested. Please wait and try again.';

  @override
  String get svcUpdateWholesalerFailed => 'Could not update wholesaler.';

  @override
  String get svcVerificationCheckFailed =>
      'Could not check email verification. Please try again.';

  @override
  String get svcVerificationEmailNotSent =>
      'Your account was created, but the verification email could not be sent. Choose Resend verification email to try again.';

  @override
  String get svcWholesalerExists =>
      'A wholesaler account already exists for this email.';

  @override
  String get svcWholesalerIdMissing => 'The wholesaler id is missing.';

  @override
  String svcWriteBusy(String fallback) {
    return '$fallback The service is busy right now. Please try again later.';
  }

  @override
  String svcWriteNotAllowed(String fallback) {
    return '$fallback This change is not allowed right now. Check that the store and customer are active, or ask your controller.';
  }

  @override
  String svcWriteNotFound(String fallback) {
    return '$fallback The record no longer exists.';
  }

  @override
  String svcWriteOffline(String fallback) {
    return '$fallback Check your internet connection and try again.';
  }

  @override
  String svcWriteRetry(String fallback) {
    return '$fallback Please try again.';
  }

  @override
  String svcWriteSignInAgain(String fallback) {
    return '$fallback Sign in again, then retry.';
  }

  @override
  String get termsCardTitle => 'Limit and promised date';

  @override
  String get termsChange => 'Change';

  @override
  String get termsCollectAction => 'View dues';

  @override
  String termsCollectMessage(int count, String amount) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString customers promised to pay by today',
      one: '1 customer promised to pay by today',
    );
    return '$_temp0 · $amount';
  }

  @override
  String get termsCollectTitle => 'Promised payments to collect';

  @override
  String get termsCouldNotSave => 'Could not save the limit and promised date.';

  @override
  String termsFilterPromised(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Promised by today ($countString)';
  }

  @override
  String termsInDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'In $countString days';
  }

  @override
  String get termsLimitHelper =>
      'Leave empty for no limit. A sale that goes above it shows a warning; it is never blocked.';

  @override
  String get termsLimitLabel => 'Credit limit (optional)';

  @override
  String get termsLimitSection => 'Credit limit';

  @override
  String get termsLimitSectionSubtitle =>
      'The most this customer may owe this store.';

  @override
  String termsLimitValue(String amount) {
    return 'Limit $amount';
  }

  @override
  String get termsNoLimit => 'No limit';

  @override
  String termsOverLimitBy(String amount) {
    return '$amount over the limit';
  }

  @override
  String get termsPromiseChoose => 'Choose the promised date';

  @override
  String get termsPromiseClear => 'Clear date';

  @override
  String get termsPromiseLabel => 'Promised date';

  @override
  String termsPromiseMissed(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Promised date passed $countString days ago',
      one: 'Promised date passed yesterday',
    );
    return '$_temp0';
  }

  @override
  String get termsPromiseNotSet => 'No date set';

  @override
  String get termsPromiseSection => 'Promised payment date';

  @override
  String get termsPromiseSectionSubtitle =>
      'The day the customer said they will pay.';

  @override
  String termsPromisedOn(String date) {
    return 'Promised to pay on $date';
  }

  @override
  String get termsPromisedToday => 'Promised to pay today';

  @override
  String get termsPromisedTomorrow => 'Promised to pay tomorrow';

  @override
  String termsSaleOverLimit(String due, String limit) {
    return 'This sale takes the due to $due, above the $limit credit limit.';
  }

  @override
  String get termsSave => 'Save';

  @override
  String get termsSaved => 'Limit and promised date saved.';

  @override
  String get termsSavedOffline =>
      'Saved on this device only. It will sync to the server when the connection is back.';

  @override
  String get termsSet => 'Set';

  @override
  String get termsSortPromised => 'Promised date';

  @override
  String termsSubtitle(String shop, String store) {
    return '$shop · $store';
  }

  @override
  String get termsTitle => 'Credit terms';

  @override
  String get termsTomorrow => 'Tomorrow';

  @override
  String get widgetClearSearch => 'Clear search';

  @override
  String get widgetErrorLoadMessage =>
      'The business data could not be loaded. Please try again. If the problem continues, contact support.';

  @override
  String get widgetErrorLoadTitle => 'Could not load business data';

  @override
  String get widgetErrorNoAccessMessage =>
      'Your account cannot open this information right now. Sign in again or ask your controller to check the account access.';

  @override
  String get widgetErrorNoAccessTitle => 'You do not have access to this data';

  @override
  String get widgetErrorOfflineMessage =>
      'Check the internet connection. The ledger reloads automatically once the connection returns.';

  @override
  String get widgetErrorOfflineTitle => 'No connection to Firebase';

  @override
  String get widgetLoading => 'Loading';
}
