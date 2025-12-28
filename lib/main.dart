import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const BrickBreakerApp());
}

class BrickBreakerApp extends StatelessWidget {
  const BrickBreakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Brick Mania Master',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0a0e27),
      ),
      home: const BrickBreakerGame(),
    );
  }
}

class BrickBreakerGame extends StatefulWidget {
  const BrickBreakerGame({super.key});

  @override
  _BrickBreakerGameState createState() => _BrickBreakerGameState();
}

class _BrickBreakerGameState extends State<BrickBreakerGame>
    with TickerProviderStateMixin {
  static const double playerWidth = 0.3;
  double playerX = 0;
  double ballX = 0;
  double ballY = 0;
  double ballXDirection = 0.01;
  double ballYDirection = -0.01;
  bool gameStarted = false;
  bool autoPilot = false;
  int score = 0;
  int highScore = 0;

  static const int rows = 5;
  static const int cols = 6;
  static const double brickWidth = 0.28;
  static const double brickHeight = 0.05;
  static const double gap = 0.025;

  List<List<dynamic>> bricks = [];
  late AnimationController _pulseController;
  late AnimationController _ballTrailController;
  late AudioPlayer _audioPlayer;
  bool soundEnabled = true;

  final List<Color> brickColors = [
    const Color(0xFFff6b9d),
    const Color(0xFFc06c84),
    const Color(0xFF6c5b7b),
    const Color(0xFF355c7d),
    const Color(0xFF2a9d8f),
  ];

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _audioPlayer.setReleaseMode(ReleaseMode.stop);

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _ballTrailController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    )..repeat();

    resetGame();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _ballTrailController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void resetGame() {
    bricks = [];
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        bricks.add([
          -0.85 + j * (brickWidth + gap),
          -0.6 + i * (brickHeight + gap),
          false,
          brickColors[i % brickColors.length],
        ]);
      }
    }
    setState(() {
      ballX = 0;
      ballY = 0.7;
      playerX = 0;
      gameStarted = false;
      if (score > highScore) highScore = score;
      score = 0;
    });
  }

  void startGame() {
    setState(() {
      gameStarted = true;
    });
    _playSound('start');
    Timer.periodic(const Duration(milliseconds: 10), (timer) {
      if (!gameStarted) {
        timer.cancel();
        return;
      }
      updateGame();
    });
  }

  void updateGame() {
    setState(() {
      if (autoPilot) {
        playerX = ballX;
        if (playerX < -1 + playerWidth / 2) playerX = -1 + playerWidth / 2;
        if (playerX > 1 - playerWidth / 2) playerX = 1 - playerWidth / 2;
      }

      ballX += ballXDirection;
      ballY += ballYDirection;

      if (ballX >= 1 || ballX <= -1) {
        ballXDirection = -ballXDirection;
        _playSound('wall');
      }
      if (ballY <= -1) {
        ballYDirection = -ballYDirection;
        _playSound('wall');
      }

      if (ballY >= 0.85 &&
          ballX >= playerX - playerWidth / 2 &&
          ballX <= playerX + playerWidth / 2) {
        ballYDirection = -ballYDirection;
        ballY = 0.84;
        _playSound('paddle');

        // Add spin effect based on paddle hit position
        double hitPosition = (ballX - playerX) / (playerWidth / 2);
        ballXDirection += hitPosition * 0.003;
      }

      for (var brick in bricks) {
        if (!brick[2]) {
          if (ballX >= brick[0] - brickWidth / 2 &&
              ballX <= brick[0] + brickWidth / 2 &&
              ballY <= brick[1] + brickHeight / 2 &&
              ballY >= brick[1] - brickHeight / 2) {
            brick[2] = true;
            ballYDirection = -ballYDirection;
            score += 10;
            _playSound('brick');
            break;
          }
        }
      }

      if (ballY >= 1) {
        gameStarted = false;
        _playSound('gameover');
        Future.delayed(const Duration(milliseconds: 300), _showGameOverDialog);
      }

      if (bricks.every((b) => b[2])) {
        gameStarted = false;
        _playSound('win');
        Future.delayed(const Duration(milliseconds: 300), _showWinDialog);
      }
    });
  }

  void _playSound(String soundType) async {
    if (!soundEnabled) return;

    try {
      String url = '';

      switch (soundType) {
        case 'paddle':
          url = 'https://actions.google.com/sounds/v1/alarms/beep_short.ogg';
          break;
        case 'brick':
          url = 'https://actions.google.com/sounds/v1/impacts/crash.ogg';
          break;
        case 'wall':
          url = 'https://actions.google.com/sounds/v1/impacts/hit_wood.ogg';
          break;
        case 'gameover':
          url = 'https://actions.google.com/sounds/v1/alarms/alarm_clock.ogg';
          break;
        case 'win':
          url =
              'https://actions.google.com/sounds/v1/human_voices/crowd_celebration.ogg';
          break;
        case 'start':
          url =
              'https://actions.google.com/sounds/v1/alarms/digital_watch_alarm_long.ogg';
          break;
      }

      if (url.isNotEmpty) {
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(url), volume: 0.3);
      }
    } catch (e) {
      debugPrint('Sound error: $e');
    }
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.sentiment_dissatisfied,
                size: 60,
                color: Color(0xFFff6b9d),
              ),
              const SizedBox(height: 20),
              const Text(
                "GAME OVER",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Score: $score",
                style: const TextStyle(fontSize: 24, color: Color(0xFF64ffda)),
              ),
              if (highScore > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    "Best: $highScore",
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  resetGame();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF64ffda),
                  foregroundColor: const Color(0xFF0a0e27),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "TRY AGAIN",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWinDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2a9d8f), Color(0xFF355c7d)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.emoji_events,
                size: 60,
                color: Color(0xFFffd700),
              ),
              const SizedBox(height: 20),
              const Text(
                "VICTORY!",
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Final Score: $score",
                style: const TextStyle(fontSize: 24, color: Color(0xFFffd700)),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  resetGame();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFffd700),
                  foregroundColor: const Color(0xFF0a0e27),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "PLAY AGAIN",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0a0e27), Color(0xFF16213e), Color(0xFF0f3460)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: GestureDetector(
          onHorizontalDragUpdate: (details) {
            if (!autoPilot && gameStarted) {
              setState(() {
                playerX +=
                    details.delta.dx / (MediaQuery.of(context).size.width / 2);
                if (playerX < -1) playerX = -1;
                if (playerX > 1) playerX = 1;
              });
            }
          },
          onTap: () {
            if (!gameStarted) startGame();
          },
          child: Stack(
            children: [
              // Stars background effect
              ...List.generate(30, (index) {
                final random = Random(index);
                return Positioned(
                  left: random.nextDouble() * MediaQuery.of(context).size.width,
                  top: random.nextDouble() * MediaQuery.of(context).size.height,
                  child: Container(
                    width: random.nextDouble() * 3 + 1,
                    height: random.nextDouble() * 3 + 1,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(
                        random.nextDouble() * 0.5 + 0.3,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              }),

              // Bricks
              ...bricks.map(
                (brick) => Container(
                  alignment: Alignment(brick[0], brick[1]),
                  child: !brick[2]
                      ? Container(
                          width:
                              MediaQuery.of(context).size.width *
                              brickWidth /
                              2,
                          height: 22,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                brick[3],
                                (brick[3] as Color).withOpacity(0.7),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: (brick[3] as Color).withOpacity(0.5),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1.5,
                            ),
                          ),
                        )
                      : Container(),
                ),
              ),

              // Ball with glow
              Container(
                alignment: Alignment(ballX, ballY),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [
                        Color(0xFFffd700),
                        Color(0xFFffed4e),
                        Color(0xFFffa500),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFffd700).withOpacity(0.8),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                ),
              ),

              // Paddle with gradient
              Container(
                alignment: Alignment(playerX, 0.9),
                child: Container(
                  width: MediaQuery.of(context).size.width * playerWidth / 2,
                  height: 16,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF64ffda),
                        Color(0xFF46b5d1),
                        Color(0xFF3282b8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF64ffda).withOpacity(0.6),
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ],
                    border: Border.all(
                      color: Colors.white.withOpacity(0.4),
                      width: 2,
                    ),
                  ),
                ),
              ),

              // Top UI Panel
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 40,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF0a0e27).withOpacity(0.9),
                        Colors.transparent,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "SCORE",
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF64ffda),
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "$score",
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          if (highScore > 0)
                            Text(
                              "Best: $highScore",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.5),
                              ),
                            ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: autoPilot
                              ? const Color(0xFF64ffda).withOpacity(0.2)
                              : Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: autoPilot
                                ? const Color(0xFF64ffda)
                                : Colors.white.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.smart_toy,
                              color: autoPilot
                                  ? const Color(0xFF64ffda)
                                  : Colors.white.withOpacity(0.6),
                              size: 24,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              "AUTO",
                              style: TextStyle(fontSize: 10, letterSpacing: 1),
                            ),
                            const SizedBox(height: 4),
                            Switch(
                              value: autoPilot,
                              onChanged: (val) {
                                setState(() {
                                  autoPilot = val;
                                });
                              },
                              activeColor: const Color(0xFF64ffda),
                              inactiveThumbColor: Colors.white.withOpacity(0.6),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Sound toggle button
              Positioned(
                top: 50,
                right: 130,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      soundEnabled = !soundEnabled;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: soundEnabled
                          ? const Color(0xFF64ffda).withOpacity(0.2)
                          : Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: soundEnabled
                            ? const Color(0xFF64ffda)
                            : Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      soundEnabled ? Icons.volume_up : Icons.volume_off,
                      color: soundEnabled
                          ? const Color(0xFF64ffda)
                          : Colors.white.withOpacity(0.6),
                      size: 28,
                    ),
                  ),
                ),
              ),

              // Start message
              if (!gameStarted)
                Center(
                  child: AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: 0.6 + (_pulseController.value * 0.4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF64ffda).withOpacity(0.3),
                                const Color(0xFF3282b8).withOpacity(0.3),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFF64ffda),
                              width: 3,
                            ),
                          ),
                          child: Text(
                            score == 0 ? "TAP TO START" : "TAP TO RESTART",
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 4,
                              color: Color(0xFF64ffda),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
