import QtQuick
import "../contents/ui" as Widget
Item {
 id: test
 property int stage: 0
 Widget.ObsClient { id: obs; serverUrl: "ws://127.0.0.1:14455"; password: "test-пароль"; microphone: "Test Mic" }
 Timer {
  interval: 100; repeat: true; running: true
  onTriggered: {
   if (!obs.connected || !obs.recordKnown || !obs.micKnown || obs.busy) return;
   if (test.stage === 0 && obs.duration === 59 && !obs.paused && !obs.muted) { test.stage=1; obs.pauseOrResume(); }
   else if (test.stage === 1 && obs.paused) { test.stage=2; obs.pauseOrResume(); }
   else if (test.stage === 2 && !obs.paused) { test.stage=3; obs.toggleMicrophone(); }
   else if (test.stage === 3 && obs.muted) { test.stage=4; obs.toggleMicrophone(); }
   else if (test.stage === 4 && !obs.muted) { console.log("PASS: authenticate, status, pause, resume, mute, unmute"); Qt.quit(); }
  }
 }
 Timer { interval: 10000; running: true; onTriggered: { console.error("FAIL stage=" + test.stage + " " + obs.errorMessage); Qt.exit(1); } }
}
