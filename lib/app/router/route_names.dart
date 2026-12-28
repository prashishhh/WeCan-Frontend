/// Names of the app's routes, for navigating by name.
abstract final class RouteNames {
  static const launch = 'launch';
  static const startRegistration = 'startRegistration';
  static const verifyCode = 'verifyCode';
  static const aboutYou = 'aboutYou';
  static const chooseUsername = 'chooseUsername';
  static const createPassword = 'createPassword';
  static const signUpReview = 'signUpReview';
  static const signIn = 'signIn';
  static const providerHandoff = 'providerHandoff';
  static const resetPassword = 'resetPassword';
  static const resetCode = 'resetCode';
  static const resetNewPassword = 'resetNewPassword';
  static const home = 'home';
  static const profile = 'profile';
  static const item = 'item';
  static const list = 'list';
  static const now = 'now';
  static const freeNow = 'freeNow';
  static const freePerson = 'freePerson';
  static const nowInvitations = 'nowInvitations';
  static const nowInvitation = 'nowInvitation';
  static const styleGuide = 'styleGuide';
}

/// Paths of the app's routes.
abstract final class RoutePaths {
  static const launch = '/launch';
  static const startRegistration = '/';
  static const verifyCode = '/verify';
  static const aboutYou = '/about';
  static const chooseUsername = '/username';
  static const createPassword = '/password';
  static const signUpReview = '/sign-up/review';
  static const signIn = '/sign-in';
  static const providerHandoff = '/sign-up/continue';
  static const resetPassword = '/reset';
  static const resetCode = '/reset/code';
  static const resetNewPassword = '/reset/password';
  static const home = '/home';
  static const profile = '/profile';
  static const item = '/items/:type/:id';
  static const list = '/lists/:section';
  static const now = '/now';
  static const freeNow = '/now/people';
  static const freePerson = '/now/people/:id';
  static const nowInvitations = '/now/invitations';
  static const nowInvitation = '/now/invitations/:id';
  static const styleGuide = '/styles';
}
