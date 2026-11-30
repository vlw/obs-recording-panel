const fs=require('fs'),path=require('path'),vm=require('vm'),crypto=require('crypto'),assert=require('assert');
const c={};vm.createContext(c);vm.runInContext(fs.readFileSync(path.join(__dirname,'..','contents','code','Logic.js'),'utf8'),c);
for(const s of ['', 'abc','пароль🔴','x'.repeat(1000)]) assert.equal(c.sha256Base64(s),crypto.createHash('sha256').update(s).digest('base64'));
for(const [s,w] of [[0,'00:00'],[59,'00:59'],[60,'00:01'],[3599,'00:59'],[3600,'01:00'],[28800,'08:00'],[-1,'00:00']])assert.equal(c.formatTime(s),w);
assert.equal(c.authentication('supersecretpassword','lM1GncleQOaCu9lT1yeUZhFYnqhsLLP1G5lAGo3ixaI=','+IxH4CnCiqpX1rM9scsNynZzbOe4KhDeYcTNS3PDaeY='),crypto.createHash('sha256').update(crypto.createHash('sha256').update('supersecretpassword'+'lM1GncleQOaCu9lT1yeUZhFYnqhsLLP1G5lAGo3ixaI=').digest('base64')+'+IxH4CnCiqpX1rM9scsNynZzbOe4KhDeYcTNS3PDaeY=').digest('base64'));

// Freeze detector state transitions
let st = c.nextProgressState(null, true, 100, 1000, 5000);
assert.equal(st.stalled, false);
st = c.nextProgressState(st, true, 101, 2000, 5000);
assert.equal(st.stalled, false);
st = c.nextProgressState(st, true, 101, 6999, 5000);
assert.equal(st.stalled, false);
st = c.nextProgressState(st, true, 101, 7000, 5000);
assert.equal(st.stalled, true);
assert.equal(st.stalledForMs, 5000);
// Recovery when duration advances again
st = c.nextProgressState(st, true, 102, 8000, 5000);
assert.equal(st.stalled, false);
// Pause never triggers stall
st = c.nextProgressState(st, false, 102, 20000, 5000);
assert.equal(st.stalled, false);
// Unpause starts a fresh grace window
st = c.nextProgressState(st, true, 102, 25000, 5000);
assert.equal(st.stalled, false);
st = c.nextProgressState(st, true, 102, 30000, 5000);
assert.equal(st.stalled, true);

console.log('PASS: SHA256, UTF8, OBS challenge, time boundaries, freeze detector');
