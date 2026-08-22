package com.example.wiz_player

import com.ryanheise.audioservice.AudioServiceActivity

// audio_service requires MainActivity to extend AudioServiceActivity (not FlutterActivity)
// so that it can bind to the background MediaBrowserService correctly.
class MainActivity : AudioServiceActivity()
