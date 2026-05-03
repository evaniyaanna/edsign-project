import 'user_model.dart';

class UserStorage {
  static final List<User> _users = [];

  static void addUser(User user) {
    _users.add(user);
  }

  static User? getUserByEmail(String email) {
    try {
      return _users.firstWhere((user) => user.email == email);
    } catch (e) {
      return null;
    }
  }
}
