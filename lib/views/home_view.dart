import 'package:flutter/material.dart';

import '../constants.dart';
import '../widgets/choices_modes.dart';
import '../widgets/metrics_container.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const SizedBox(height: 50),
          ChoicesModes(),
          const SizedBox(height: 50),
          const MetricsContainer(),

        ],
      ) ,
      backgroundColor: AppConstants.scaffoldBkg,
    );
  }
}




