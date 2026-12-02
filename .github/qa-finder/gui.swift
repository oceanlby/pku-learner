import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

func attr(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var out: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &out) == .success else { return nil }
    return out
}
func label(_ element: AXUIElement, _ name: String) -> String {
    (attr(element, name) as? String) ?? ""
}
let action = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "inspect"
let trusted = AXIsProcessTrusted()
let screen = CGPreflightScreenCaptureAccess()
print("AX trusted=\(trusted) ScreenCapture granted=\(screen)")
if action == "capabilities" { exit(0) }
let apps = NSWorkspace.shared.runningApplications
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements], kCGNullWindowID) as? [[String:Any]] ?? []
let matchNames = ["Finder","System Settings","System Preferences","CoreServicesUIAgent","SecurityAgent","SecurityAgentHelper","Security UI Service","UserNotificationCenter","PKU Learner","XProtect","LocalAuthenticationRemoteService","universalAccessAuthWarn"]
func related(_ name:String) -> Bool { matchNames.contains{name.localizedCaseInsensitiveContains($0)} }
print("Visible window count=\(windows.count)")
for w in windows {
    let name = w[kCGWindowOwnerName as String] as? String ?? ""
    if related(name) {
        let title = w[kCGWindowName as String] as? String ?? "(title unavailable)"
        let number = w[kCGWindowNumber as String] as? Int ?? -1
        print("Window: \(name) #\(number)" + (title.localizedCaseInsensitiveContains("PKU Learner") ? " for PKU Learner" : ""))
        if screen, let dir = ProcessInfo.processInfo.environment["QA_SCREENSHOTS"],
           let stage = ProcessInfo.processInfo.environment["QA_STAGE"], number > 0,
           (name == "PKU Learner" || (name == "CoreServicesUIAgent" && title.localizedCaseInsensitiveContains("PKU Learner"))) {
            let p=Process();p.executableURL=URL(fileURLWithPath:"/usr/sbin/screencapture")
            p.arguments=["-x","-l","\(number)",dir + "/" + stage + "-\(number).png"]
            try? p.run();p.waitUntilExit()
        }
    }
}
var inspected=0
for app in apps {
    let name=app.localizedName ?? "", id=app.bundleIdentifier ?? "", pid=app.processIdentifier
    if !related(name) && !(id.localizedCaseInsensitiveContains("coreservices.uiagent") || id.localizedCaseInsensitiveContains("localAuthentication") || id.localizedCaseInsensitiveContains("xprotect")) {continue}
    print("Application: \(name) \(id) PID=\(pid)")
    if !trusted {continue}
    let root=AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(root, 1)
    var queue=(attr(root,"AXWindows") as? [AXUIElement]) ?? [],index=0, seen=Set<AXUIElement>()
    var found:[(AXUIElement,String,String)] = []
    var protected=false, mentionsApp=false
    while index<queue.count && index<1600 {
        let e=queue[index];index+=1
        if !seen.insert(e).inserted { continue }
        let role=label(e,"AXRole")
        let subrole=label(e,"AXSubrole")
        if subrole=="AXSecureTextField" {protected=true}
        let words=[label(e,"AXTitle"),label(e,"AXDescription"),label(e,"AXValue")].filter{!$0.isEmpty}
        if words.contains(where:{$0.localizedCaseInsensitiveContains("PKU Learner")}) {mentionsApp=true}
        let report=words.filter{w in ["Open","Open Anyway","Open Anyway…","Done","Cancel","Move to Trash","Allow","OK"].contains(w) || w.localizedCaseInsensitiveContains("PKU Learner")}
        if !report.isEmpty {print("  \(role) \(report.joined(separator:" | ").prefix(250))")}
        if role=="AXButton" {for w in words {found.append((e,w,role))}}
        if let children=attr(e,"AXChildren") as? [AXUIElement] {queue+=children}
        if let sheets=attr(e,"AXSheets") as? [AXUIElement] {queue+=sheets}
    }
    inspected+=1
    if action=="inspect" {continue}
    if protected || name.contains("SecurityAgent") || id.localizedCaseInsensitiveContains("LocalAuthentication") {
        print("Authentication UI: requires an actual authorized user")
        continue
    }
    guard mentionsApp else { continue }
    var permitted: [String] = []
    if action=="dismiss", name=="CoreServicesUIAgent" || name=="Finder" || id.localizedCaseInsensitiveContains("coreservices.uiagent") {permitted=["Done","OK","Cancel"]}
    if action=="exception", name=="System Settings" || name=="System Preferences" {permitted=["Open Anyway","Open Anyway…","Open Anyway..."]}
    if action=="confirm", name=="CoreServicesUIAgent" || name=="System Settings" || id.localizedCaseInsensitiveContains("coreservices.uiagent") {permitted=["Open Anyway","Open"]}
    for wanted in permitted {
        if let item=found.first(where: {$0.1==wanted}) {
            print("Invoking visible \(name) button \(wanted) for PKU Learner -> \(AXUIElementPerformAction(item.0,kAXPressAction as CFString).rawValue)")
            exit(0)
        }
    }
}
print("Inspected applications via AX=\(inspected)")
