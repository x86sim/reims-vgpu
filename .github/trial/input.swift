// Real mouse and keyboard input to a window on macOS, and where the window is.
//   input trusted            whether macOS takes this program's input
//   input mode WIDTH HEIGHT  the screen's mode nearest that size, not smaller
//   input window PID         ID X Y WIDTH HEIGHT of the process's largest window
//   input click X Y
//   input key CODE [cmd] [shift]
import AppKit
import CoreGraphics

let a = Array(CommandLine.arguments.dropFirst())
func number(_ i: Int) -> Int { i < a.count ? Int(a[i]) ?? 0 : 0 }
func post(_ e: CGEvent?) { e?.post(tap: .cghidEventTap); usleep(60_000) }

switch a.first ?? "" {
case "trusted":
    print("accessibility \(AXIsProcessTrusted()), input \(CGPreflightPostEventAccess())")
case "mode":
    let all = (CGDisplayCopyAllDisplayModes(CGMainDisplayID(), nil) as? [CGDisplayMode]) ?? []
    let fit = all.filter { $0.width >= number(1) && $0.height >= number(2) && $0.isUsableForDesktopGUI() }
        .min { $0.width * $0.height < $1.width * $1.height }
    if let fit {
        var c: CGDisplayConfigRef?
        CGBeginDisplayConfiguration(&c)
        CGConfigureDisplayWithDisplayMode(c, CGMainDisplayID(), fit, nil)
        CGCompleteDisplayConfiguration(c, .forSession)
        sleep(2)
    }
    let b = CGDisplayBounds(CGMainDisplayID())
    print("the screen is \(Int(b.width))x\(Int(b.height)), of \(all.count) modes")
case "window":
    let list = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
        as? [[String: Any]]) ?? []
    var best: (Int, CGRect)?
    for w in list where w[kCGWindowOwnerPID as String] as? Int == number(1)
        && w[kCGWindowLayer as String] as? Int == 0 {
        guard let d = w[kCGWindowBounds as String] as? NSDictionary,
            let r = CGRect(dictionaryRepresentation: d as CFDictionary),
            let id = w[kCGWindowNumber as String] as? Int else { continue }
        if best == nil || r.width * r.height > best!.1.width * best!.1.height { best = (id, r) }
    }
    guard let (id, r) = best else { exit(1) }
    print(id, Int(r.minX), Int(r.minY), Int(r.width), Int(r.height))
case "click":
    let at = CGPoint(x: number(1), y: number(2))
    let from = CGPoint(x: at.x + 3, y: at.y + 2)
    for (t, p) in [(CGEventType.mouseMoved, from), (.mouseMoved, at), (.leftMouseDown, at), (.leftMouseUp, at)] {
        post(CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left))
    }
case "key":
    var flags: CGEventFlags = []
    if a.contains("cmd") { flags.insert(.maskCommand) }
    if a.contains("shift") { flags.insert(.maskShift) }
    for down in [true, false] {
        let e = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(number(1)), keyDown: down)
        e?.flags = flags
        post(e)
    }
default:
    print("input trusted | mode W H | window PID | click X Y | key CODE [cmd] [shift]")
    exit(2)
}
