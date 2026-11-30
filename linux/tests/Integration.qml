import QtQuick
import "../contents/ui" as Widget
Item {
 id: test
 property int stage: 0
 Widget.ObsClient {
  id: obs
  serverUrl: "ws://127.0.0.1:14455"
  password: "test-пароль"
  microphone: "Test Mic"
  pollIntervalMs: 200
  stallTimeoutMs: 700
  actionTimeoutMs: 500
  unresponsiveTimeoutMs: 3000
 }
 Timer {
  interval: 100; repeat: true; running: true
  onTriggered: {
   if (!obs.connected || !obs.recordKnown || !obs.micKnown) return;
   if (test.stage <= 4 && obs.busy) return;
   if (test.stage === 0 && obs.duration >= 59 && !obs.paused && !obs.muted) {
    if (obs.hasAlert) { console.error("FAIL unexpected alert in healthy state"); Qt.exit(1); }
    test.stage = 1; obs.pauseOrResume();
   }
   else if (test.stage === 1 && obs.paused && !obs.pauseAlert) { test.stage = 2; obs.pauseOrResume(); }
   else if (test.stage === 2 && !obs.paused && !obs.pauseAlert) { test.stage = 3; obs.toggleMicrophone(); }
   else if (test.stage === 3 && obs.muted && !obs.micAlert) { test.stage = 4; obs.toggleMicrophone(); }
   else if (test.stage === 4 && !obs.muted && !obs.micAlert) { test.stage = 5; }
   // Stage 5: mock OBS freezes duration -> wait for recordingStalled
   else if (test.stage === 5 && obs.recordingStalled && obs.hasAlert) {
    test.stage = 6; obs.pauseOrResume(); // mock ignores PauseRecord in frozen mode
   }
   // Stage 6: pause did not take effect within actionTimeoutMs -> pauseAlert & busy released
   else if (test.stage === 6 && obs.pauseAlert && !obs.busy) {
    test.stage = 7; obs.toggleMicrophone(); // mock drops SetInputMute reply
   }
   // Stage 7: mic did not respond within actionTimeoutMs -> micAlert & busy released
   else if (test.stage === 7 && obs.micAlert && !obs.busy) {
    console.log("PASS: healthy flow + recordingStalled + pauseAlert + micAlert");
    Qt.quit();
   }
  }
 }
 Timer { interval: 12000; running: true; onTriggered: { console.error("FAIL stage=" + test.stage + " stalled=" + obs.recordingStalled + " pauseAlert=" + obs.pauseAlert + " micAlert=" + obs.micAlert + " busy=" + obs.busy + " err=" + obs.errorMessage); Qt.exit(1); } }
}
