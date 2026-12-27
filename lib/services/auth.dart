import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:speak_ai/screens/home_screen.dart';

import 'database.dart';

class AuthMethods {
  final FirebaseAuth auth = FirebaseAuth.instance;

  getCurrentUser() async {
    return auth.currentUser;
  }

  signInWithGoogle(BuildContext context) async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;

      await googleSignIn.initialize(
        serverClientId:
        '660282770461-bbm2kbv6lhqm9r2cmlvjrju1chn6bm6k.apps.googleusercontent.com',
      );

      final GoogleSignInAccount googleUser =
      await googleSignIn.authenticate();

      final GoogleSignInAuthentication googleAuth =
          googleUser.authentication;

      final AuthCredential credential =
      GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      UserCredential result =
      await auth.signInWithCredential(credential);

      User? userDetails = result.user;

      if (userDetails == null) return;

      Map<String, dynamic> userInfoMap = {
        "email": userDetails.email,
        "name": userDetails.displayName,
        "imgUrl": userDetails.photoURL,
        "id": userDetails.uid,
      };

      await DatabaseMethods()
          .addUser(userDetails.uid, userInfoMap);

      if (!context.mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(),
        ),
      );

    }catch (e, stackTrace) {
      debugPrint("LOGIN ERROR: $e");
      debugPrint("STACK TRACE: $stackTrace");

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$e")),
        );
      }
    }
  }
  signInWithFacebook(BuildContext context) async {
    try {
      final LoginResult result = await FacebookAuth.instance.login();

      if (result.status == LoginStatus.success) {
        final AccessToken accessToken = result.accessToken!;

        final OAuthCredential credential =
        FacebookAuthProvider.credential(accessToken.tokenString);

        final UserCredential userCredential =
        await auth.signInWithCredential(credential);

        User? userDetails = userCredential.user;

        if (userDetails == null) return;

        Map<String, dynamic> userInfoMap = {
          "email": userDetails.email,
          "name": userDetails.displayName,
          "imgUrl": userDetails.photoURL,
          "id": userDetails.uid,
        };

        await DatabaseMethods().addUser(
          userDetails.uid,
          userInfoMap,
        );

        if (!context.mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HomeScreen(),
          ),
        );
      } else if (result.status == LoginStatus.cancelled) {
        debugPrint("Facebook login cancelled");
      } else {
        throw Exception(result.message ?? "Facebook login failed");
      }
    } catch (e, stackTrace) {
      debugPrint("FACEBOOK LOGIN ERROR: $e");
      debugPrint("STACK TRACE: $stackTrace");

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$e")),
        );
      }
    }
  }
}