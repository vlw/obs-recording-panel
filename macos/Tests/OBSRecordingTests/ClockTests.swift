import XCTest
@testable import OBSRecording

final class ClockTests: XCTestCase {
    func testRequestedMinuteBoundary() {
        for (seconds, expected) in [(0.0,"00:00"),(59,"00:59"),(60,"00:01"),(3599,"00:59"),(3600,"01:00"),(28800,"08:00"),(-1,"00:00")] {
            XCTAssertEqual(ClockText.compact(seconds), expected)
        }
        XCTAssertEqual(ClockText.exact(3661), "01:01:01")
        XCTAssertEqual(ClockText.compact(.nan), "00:00")
    }
    func testOBSAuthentication() {
        // Expected digest calculated independently with Python hashlib.
        XCTAssertEqual(ClockText.authentication(password: "supersecretpassword", salt: "lM1GncleQOaCu9lT1yeUZhFYnqhsLLP1G5lAGo3ixaI=", challenge: "+IxH4CnCiqpX1rM9scsNynZzbOe4KhDeYcTNS3PDaeY="), "1Ct943GAT+6YQUUX47Ia/ncufilbe6+oD6lY+5kaCu4=")
    }
    func testSettingsContainNoPassword() throws {
        let settings = Settings()
        XCTAssertEqual(settings.targetMinutes, 480)
        XCTAssertEqual(settings.fontSize, 12)
        let data = try JSONEncoder().encode(settings)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertNil(object["password"])
    }
}
