import 'package:flutter/material.dart';

import '../constants.dart';


class ModeContainer extends StatefulWidget {
  const ModeContainer({super.key, required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  State<ModeContainer> createState() => _ModeContainerState();
}

class _ModeContainerState extends State<ModeContainer> {
  bool isOn = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        setState(() {
          isOn = !isOn;
        });
      },
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 36),
        decoration: BoxDecoration(
          color: isOn ? AppConstants.primaryColor : AppConstants.offMode,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Row(
            children: [
              Icon(
                widget.icon,
                color: isOn? Colors.white : AppConstants.primaryColor,
              ),
              const SizedBox(width: 10),
              Text(
                widget.title,
                style: TextStyle(
                  color: isOn ? Colors.white : AppConstants.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ) ,
      ),
    );
  }
}
