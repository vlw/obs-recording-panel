// SPDX-License-Identifier: MIT
function formatTime(seconds) {
    seconds = Math.max(0, Math.floor(seconds));
    function pad(n) { return String(n).padStart(2, "0"); }
    return seconds < 60 ? "00:" + pad(seconds)
                        : pad(Math.floor(seconds / 3600)) + ":" + pad(Math.floor(seconds / 60) % 60);
}
function exactTime(seconds) {
    seconds = Math.max(0, Math.floor(seconds));
    return [Math.floor(seconds / 3600), Math.floor(seconds / 60) % 60, seconds % 60]
        .map(function(n) { return String(n).padStart(2, "0"); }).join(":");
}
// SHA-256 over UTF-8, returned as base64. No dependency or external process.
function sha256Base64(text) {
    var bytes = unescape(encodeURIComponent(text)), words = [], bitLength = bytes.length * 8;
    for (var i = 0; i < bytes.length; ++i)
        words[i >> 2] = (words[i >> 2] || 0) | bytes.charCodeAt(i) << (24 - (i % 4) * 8);
    words[bitLength >> 5] = (words[bitLength >> 5] || 0) | 0x80 << (24 - bitLength % 32);
    words[(((bitLength + 64) >> 9) << 4) + 15] = bitLength;
    var h = [0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19];
    var k = [0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
        0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
        0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
        0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
        0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
        0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
        0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
        0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2];
    function r(x,n) { return (x >>> n) | (x << (32-n)); }
    for (var off = 0; off < words.length; off += 16) {
        var w = [], v = h.slice();
        for (i = 0; i < 64; ++i) {
            if (i < 16) w[i] = words[off+i] | 0;
            else { var x=w[i-15], y=w[i-2]; w[i]=((r(x,7)^r(x,18)^(x>>>3))+w[i-16]+(r(y,17)^r(y,19)^(y>>>10))+w[i-7])|0; }
            var t1=(v[7]+(r(v[4],6)^r(v[4],11)^r(v[4],25))+((v[4]&v[5])^(~v[4]&v[6]))+k[i]+w[i])|0;
            var t2=((r(v[0],2)^r(v[0],13)^r(v[0],22))+((v[0]&v[1])^(v[0]&v[2])^(v[1]&v[2])))|0;
            v=[(t1+t2)|0,v[0],v[1],v[2],(v[3]+t1)|0,v[4],v[5],v[6]];
        }
        for(i=0;i<8;++i) h[i]=(h[i]+v[i])|0;
    }
    var raw=[]; for(i=0;i<32;++i) raw.push((h[i>>2]>>>(24-(i%4)*8))&255);
    var alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", out="";
    for(i=0;i<raw.length;i+=3) {
        var n=(raw[i]<<16)|((raw[i+1]||0)<<8)|(raw[i+2]||0);
        out+=alphabet[(n>>>18)&63]+alphabet[(n>>>12)&63]+(i+1<raw.length?alphabet[(n>>>6)&63]:"=")+(i+2<raw.length?alphabet[n&63]:"=");
    }
    return out;
}
function authentication(password, salt, challenge) {
    return sha256Base64(sha256Base64(password + salt) + challenge);
}

// Use the current local timezone, including a possible daylight-saving transition.
function expectedFinish(nowMilliseconds, durationSeconds, targetMinutes) {
    var remaining = Math.max(0, targetMinutes * 60 - durationSeconds);
    var finish = new Date(nowMilliseconds + remaining * 1000);
    return String(finish.getHours()).padStart(2, "0") + ":"
        + String(finish.getMinutes()).padStart(2, "0");
}

// Pure step function for detecting a frozen recording clock while OBS reports active recording.
function nextProgressState(state, activeRecording, durationSeconds, nowMs, stallTimeoutMs) {
    if (!activeRecording) {
        return { active: false, lastDuration: durationSeconds, lastProgressAt: nowMs, stalled: false, stalledForMs: 0 };
    }
    if (!state || !state.active || Math.abs(durationSeconds - state.lastDuration) > 0.001) {
        return { active: true, lastDuration: durationSeconds, lastProgressAt: nowMs, stalled: false, stalledForMs: 0 };
    }
    var elapsed = Math.max(0, nowMs - state.lastProgressAt);
    return {
        active: true,
        lastDuration: state.lastDuration,
        lastProgressAt: state.lastProgressAt,
        stalled: elapsed >= stallTimeoutMs,
        stalledForMs: elapsed
    };
}
