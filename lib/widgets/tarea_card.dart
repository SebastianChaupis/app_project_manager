import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TareaCard extends StatefulWidget {
  final String userId;
  final String taskKey;
  final Map<String, dynamic> taskData;

  const TareaCard({
    super.key,
    required this.userId,
    required this.taskKey,
    required this.taskData,
  });

  @override
  State<TareaCard> createState() => _TareaCardState();
}

class _TareaCardState extends State<TareaCard> {
  Timer? _timer;
  late bool _isRunning;
  late Duration _totalDuration;
  DateTime? _lastStartTime;

  DocumentReference get _taskRef =>
      FirebaseFirestore.instance.collection('users').doc(widget.userId);

  @override
  void initState() {
    super.initState();
    _initializeState();
  }

  void _initializeState() {
    _isRunning = widget.taskData['is_running'] ?? false;
    _totalDuration = Duration(seconds: widget.taskData['total_duration_seconds'] ?? 0);

    final lastStart = widget.taskData['last_start_time'];
    if (lastStart != null) {
      _lastStartTime = (lastStart as Timestamp).toDate();
    } else {
      _lastStartTime = null;
    }

    if (_isRunning && _lastStartTime != null) {
      final now = DateTime.now();
      final elapsedSinceLastStart = now.difference(_lastStartTime!);
      _totalDuration += elapsedSinceLastStart;
      _startTimer();
    }
  }

  @override
  void didUpdateWidget(covariant TareaCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _timer?.cancel();
    _initializeState();
  }

  void _startTimer() {
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (!mounted || !_isRunning) {
        timer.cancel();
        return;
      }
      setState(() {});
    });
  }

  Future<void> _togglePlayPause() async {
    if (_isRunning) {
      _timer?.cancel();
      final now = DateTime.now();
      final elapsed = now.difference(_lastStartTime!);
      final newTotalDuration = _totalDuration + elapsed;

      setState(() {
        _isRunning = false;
        _totalDuration = newTotalDuration;
      });

      await _taskRef.update({
        'works.${widget.taskKey}.is_running': false,
        'works.${widget.taskKey}.total_duration_seconds': newTotalDuration.inSeconds,
        'works.${widget.taskKey}.last_start_time': null,
      });
    } else {
      final now = DateTime.now();
      setState(() {
        _isRunning = true;
        _lastStartTime = now;
      });
      _startTimer();

      await _taskRef.update({
        'works.${widget.taskKey}.is_running': true,
        'works.${widget.taskKey}.last_start_time': Timestamp.fromDate(now),
      });
    }
  }

  Future<void> _finishTask() async {
    _timer?.cancel();
    Duration finalDuration = _totalDuration;

    if (_isRunning && _lastStartTime != null) {
      final now = DateTime.now();
      final elapsed = now.difference(_lastStartTime!);
      finalDuration += elapsed;
    }

    setState(() {
      _isRunning = false;
      _totalDuration = finalDuration;
    });

    await _taskRef.update({
      'works.${widget.taskKey}.is_running': false,
      'works.${widget.taskKey}.is_completed': true,
      'works.${widget.taskKey}.time_end': Timestamp.now(),
      'works.${widget.taskKey}.total_duration_seconds': finalDuration.inSeconds,
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  Duration get _displayDuration {
    if (_isRunning && _lastStartTime != null) {
      return _totalDuration + DateTime.now().difference(_lastStartTime!);
    }
    return _totalDuration;
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.taskData['name'] ?? 'Sin nombre';
    final isCompleted = widget.taskData['is_completed'] ?? false;

    return Card(
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        leading: CircleAvatar(
          backgroundColor: isCompleted ? Colors.grey.shade300 : Colors.blue.shade100,
          child: Icon(
            isCompleted ? Icons.check : Icons.work,
            color: isCompleted ? Colors.grey.shade800 : Colors.blue.shade800,
          ),
        ),
        title: Text(
          name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
            color: isCompleted ? Colors.grey.shade600 : Colors.black87,
          ),
        ),
        subtitle: Padding(
          padding: EdgeInsets.only(top: 4.0),
          child: Text(
            'Tiempo: ${_formatDuration(_displayDuration)}',
            style: TextStyle(color: isCompleted ? Colors.grey.shade600 : Colors.black54),
          ),
        ),
        trailing: isCompleted
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(_isRunning ? Icons.pause_circle_filled : Icons.play_circle_filled, color: _isRunning ? Colors.orange.shade600 : Colors.green.shade600),
                    onPressed: _togglePlayPause,
                    tooltip: _isRunning ? 'Pausar' : 'Iniciar',
                    iconSize: 32,
                  ),
                  IconButton(
                    icon: Icon(Icons.check_circle, color: Colors.blue.shade700),
                    onPressed: _finishTask,
                    tooltip: 'Finalizar',
                    iconSize: 32,
                  ),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}