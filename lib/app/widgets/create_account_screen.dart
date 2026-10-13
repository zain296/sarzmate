import 'package:flutter/material.dart';


class CreateAccountScreen extends StatelessWidget {
  const CreateAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: Center(
        child: Text(
          'Signup form comes in the next chunk',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}