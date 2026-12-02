import AppKit
import ApplicationServices
import Foundation

func attr(_ e:AXUIElement,_ name:String) -> CFTypeRef? {var v:CFTypeRef?;return AXUIElementCopyAttributeValue(e,name as CFString,&v) == .success ? v:nil}
func label(_ e:AXUIElement,_ n:String)->String{(attr(e,n) as? String) ?? ""}
func writable(_ e:AXUIElement)->Bool{var v=DarwinBoolean(false);return AXUIElementIsAttributeSettable(e,kAXValueAttribute as CFString,&v) == .success && v.boolValue}
func lines(_ root:AXUIElement)->[AXUIElement]{
    var queue=[root],i=0,seen=Set<AXUIElement>(),found=[AXUIElement]()
    while i<queue.count && i<500 {
        let e=queue[i];i+=1
        if !seen.insert(e).inserted{continue}
        found.append(e)
        for k in ["AXChildren","AXSheets"] {if let arr=attr(e,k) as? [AXUIElement]{queue+=arr}}
    }
    return found
}
struct Identity:Decodable{let username:String;let password:String}
let home=ProcessInfo.processInfo.environment["RUNNER_TEMP"]!
let request=CommandLine.arguments.dropFirst().first ?? "observe"
guard AXIsProcessTrusted() else {print("Credentials UI has no existing Accessibility permission");exit(0)}
let candidates=NSWorkspace.shared.runningApplications.filter{a in
    let path=a.bundleURL?.standardizedFileURL.path ?? ""
    let service=(a.bundleIdentifier ?? "").lowercased()
    return path.hasPrefix("/System/Library/") && (service.contains("localauthentication") || service.contains("securityagent") || service.contains("authorizationhost"))
}
for app in candidates {
    let root=AXUIElementCreateApplication(app.processIdentifier);AXUIElementSetMessagingTimeout(root,1)
    guard let windows=attr(root,"AXWindows") as? [AXUIElement] else {continue}
    for window in windows {
        let nodes=lines(window)
        var ordinary=[AXUIElement](),secure=[AXUIElement](),ok=[AXUIElement](),other=[AXUIElement]()
        for n in nodes {
            let role=label(n,"AXRole"),sub=label(n,"AXSubrole")
            if ["AXTextField","AXTextArea","AXComboBox"].contains(role) {
                if sub=="AXSecureTextField"{secure.append(n)} else {ordinary.append(n)}
                continue
            }
            if role=="AXButton" {
                // Button titles are controls. Never read values or existing account names from any field.
                let caps=[label(n,"AXTitle"),label(n,"AXDescription")]
                if caps.contains("OK") || caps.contains("Allow") || caps.contains("Authorize") {ok.append(n)}
                if caps.contains(where:{["Other User","Other User…","Other User...","Use Another Account","Use Another Administrator","Other…"].contains($0)}) {other.append(n)}
            }
        }
        if secure.isEmpty{continue}
        let userInputs=ordinary.filter(writable),passwordInputs=secure.filter(writable)
        print("Native authorization form: ordinaryFields=\(ordinary.count) editableOrdinary=\(userInputs.count) secureFields=\(secure.count) editableSecure=\(passwordInputs.count) explicitlyLabeledOtherUserButton=\(other.count) confirmationControls=\(ok.count)")
        if request=="choose" && userInputs.isEmpty && other.count==1 {
            print("Other User selection AXPress rc=\(AXUIElementPerformAction(other[0],kAXPressAction as CFString).rawValue)")
            exit(0)
        }
        guard request=="submit",userInputs.count==1,passwordInputs.count==1,ok.count==1 else{continue}
        // Only enter the newly provisioned test username first. Do not query any field's existing value.
        let data=try Data(contentsOf:URL(fileURLWithPath:home+"/qa-test-identity.json"))
        let account=try JSONDecoder().decode(Identity.self,from:data)
        guard account.username.hasPrefix("pkuguiqa"),account.username.count==18,account.password.count>=30 else{exit(2)}
        let usernameSet=AXUIElementSetAttributeValue(userInputs[0],kAXValueAttribute as CFString,account.username as CFString)
        print("Set dedicated test identity in native editable user field rc=\(usernameSet.rawValue)")
        guard usernameSet == .success else{exit(0)}
        // The field is set to our own account. Read only the result of our own successful write before submitting.
        guard label(userInputs[0],"AXValue")==account.username else {print("Dedicated test user was not selected; no password submitted");exit(0)}
        let passwordSet=AXUIElementSetAttributeValue(passwordInputs[0],kAXValueAttribute as CFString,account.password as CFString)
        print("Set dedicated test password in its native secure field rc=\(passwordSet.rawValue)")
        guard passwordSet == .success else{exit(0)}
        Thread.sleep(forTimeInterval:0.3)
        let enabled=(attr(ok[0],"AXEnabled") as? NSNumber)?.boolValue ?? false
        if !enabled {print("Apple authorization button remains disabled; stopping");exit(0)}
        let pressed=AXUIElementPerformAction(ok[0],kAXPressAction as CFString)
        print("Dedicated test identity authorization submitted through visible OS button rc=\(pressed.rawValue)")
        exit(0)
    }
}
print("No eligible native authorization form with editable test username")
