import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

func attr(_ e:AXUIElement,_ k:String)->CFTypeRef? {var v:CFTypeRef?;return AXUIElementCopyAttributeValue(e,k as CFString,&v) == .success ? v:nil}
func str(_ e:AXUIElement,_ k:String)->String {(attr(e,k) as? String) ?? ""}
func snapshot(_ number:Int,_ suffix:String) {
    guard CGPreflightScreenCaptureAccess(), let dir=ProcessInfo.processInfo.environment["QA_SCREENSHOTS"],let stage=ProcessInfo.processInfo.environment["QA_STAGE"] else{return}
    let p=Process();p.executableURL=URL(fileURLWithPath:"/usr/sbin/screencapture");p.arguments=["-x","-l",String(number),dir+"/"+stage+"-"+suffix+".png"];try? p.run();p.waitUntilExit()
}
let action=CommandLine.arguments.dropFirst().first ?? "inspect"
let trusted=AXIsProcessTrusted()
print("AX trusted=\(trusted) ScreenCapture granted=\(CGPreflightScreenCaptureAccess())")
if action=="capabilities" {exit(0)}
let quartz=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] ?? []
var appReady=false,targetPresent=false,blockedUI=false,pending=false,auth=false,exceptionUI=false,confirmUI=false
let keywords=["damaged","not opened","could not verify","cannot verify","can’t be opened","cannot be opened","will damage","cannot check","unidentified developer","unable to verify","was blocked","blocked to protect","was prevented","was not opened","is corrupted"]
for app in NSWorkspace.shared.runningApplications {
    let id=app.bundleIdentifier ?? "",name=app.localizedName ?? "",pid=app.processIdentifier
    let lid=id.lowercased()
    let target=id=="app.byocean.desktop" && app.bundleURL?.standardizedFileURL.path=="/Applications/PKU Learner.app"
    if target{targetPresent=true}
    let settings=id=="com.apple.systempreferences"
    let finder=id=="com.apple.finder"
    let isAuth=lid.contains("securityagent") || lid.contains("localauthentication") || lid.contains("authorizationhost")
    let agent=lid.contains("coreservices.uiagent") || lid.contains("xprotect") || lid.contains("usernotificationcenter") || lid.contains("syspolicy")
    guard target || settings || finder || agent || isAuth else {continue}
    let visible=quartz.filter{($0[kCGWindowOwnerPID as String] as? Int)==Int(pid) && ($0[kCGWindowLayer as String] as? Int)==0}
    let owned=quartz.filter{($0[kCGWindowOwnerPID as String] as? Int)==Int(pid) && (($0[kCGWindowBounds as String] as? [String:Any])?["Width"] as? Double ?? 0)>50}
    let modalImages=owned.filter{ w in
        guard let r=w[kCGWindowBounds as String] as? [String:Any],let width=r["Width"] as? Double,let height=r["Height"] as? Double else{return false}
        return width>=200 && width<=760 && height>=80 && height<=700
    }
    if isAuth && !owned.isEmpty {print("AUTH_WINDOW_ONSCREEN owner=\(name) count=\(owned.count)")}
    if !visible.isEmpty || target || settings {print("Application: \(name) \(id) PID=\(pid) onscreen-normal-windows=\(visible.count)")}
    if target {print("PKU bundle path=\(app.bundleURL?.path ?? "?"), finishedLaunching=\(app.isFinishedLaunching)")}
    guard trusted else {continue}
    let root=AXUIElementCreateApplication(pid);AXUIElementSetMessagingTimeout(root,1)
    var windows=(attr(root,"AXWindows") as? [AXUIElement]) ?? []
    if windows.isEmpty, let focus=attr(root,"AXFocusedWindow"),CFGetTypeID(focus)==AXUIElementGetTypeID(){windows=[unsafeBitCast(focus,to:AXUIElement.self)]}
    if isAuth && !owned.isEmpty && windows.isEmpty {auth=true;print("AUTH_UI protected on-screen authorization UI; field details unavailable");continue}
    for (index,win) in windows.enumerated() {
        var queue=[(win,0,false)],i=0,seen=Set<AXUIElement>()
        var texts=[String](), buttons=[(AXUIElement,String,Bool)](), secure=false, controls=0, hasWeb=false
        var passwordLabel=false, touchID=false, administratorLabel=false, accountChooser=false, credentialError=false
        while i<queue.count && i<2400 {
            let (e,d,parentSheet)=queue[i];i+=1
            if !seen.insert(e).inserted {continue}
            let role=str(e,"AXRole"),sub=str(e,"AXSubrole")
            let sheet=parentSheet || role=="AXSheet" || sub=="AXDialog" || sub=="AXSystemDialog" || sub=="AXSystemFloatingWindow" || role=="AXAlert"
            if sub=="AXSecureTextField" {secure=true}
            if role=="AXTextField" || role=="AXButton" || role=="AXLink" || role=="AXCheckBox" {controls+=1}
            if role=="AXWebArea" {hasWeb=true}
            let credentialField=isAuth && ["AXTextField","AXTextArea","AXComboBox","AXPopUpButton","AXTable","AXRow"].contains(role)
            let words=credentialField ? [] : [str(e,"AXTitle"),str(e,"AXDescription"),str(e,"AXValue")].filter{!$0.isEmpty}
            if words.contains(where:{$0.localizedCaseInsensitiveContains("password")}) {passwordLabel=true}
            if words.contains(where:{$0.localizedCaseInsensitiveContains("Touch ID")}) {touchID=true}
            if words.contains(where:{$0.localizedCaseInsensitiveContains("administrator")}) {administratorLabel=true}
            if words.contains(where:{$0.localizedCaseInsensitiveContains("other user") || $0.localizedCaseInsensitiveContains("switch user")}) {accountChooser=true}
            if isAuth, words.contains(where:{t in ["incorrect","wrong password","failed","try again","not authorized","not allowed","not permitted","could not authenticate"].contains(where:{t.localizedCaseInsensitiveContains($0)})}){credentialError=true}
            if role=="AXButton" {for w in Set(words){buttons.append((e,w,sheet))}}
            for w in words where (w.localizedCaseInsensitiveContains("PKU Learner") || keywords.contains(where:{w.localizedCaseInsensitiveContains($0)}) || w.contains("Privacy & Security")) {
                if texts.count<42 && !texts.contains(w){texts.append(w)}
            }
            if d<33 {
                for k in ["AXChildren","AXSheets"] {if let arr=attr(e,k) as? [AXUIElement] {for child in arr {queue.append((child,d+1,sheet))}}}
            }
        }
        let ext=Set(buttons.map{$0.1})
        let filtered=ext.filter{["OK","Done","Cancel","Move to Trash","Open","Open Anyway","Open Anyway…","Open Anyway...","Allow"].contains($0)}
        let mentioned=texts.contains{$0.localizedCaseInsensitiveContains("PKU Learner")}
        let specificBlock=texts.contains{v in v.localizedCaseInsensitiveContains("PKU Learner") && keywords.contains(where:{v.localizedCaseInsensitiveContains($0)})}
        let block=mentioned && (specificBlock || texts.contains{v in keywords.contains(where:{v.localizedCaseInsensitiveContains($0)})} || (agent && ext.contains("Move to Trash")))
        if !texts.isEmpty || !filtered.isEmpty || secure || target || isAuth {
            print("Window#\(index) \(name) title=\(target ? str(win,"AXTitle").prefix(60).description : "(restricted)") texts=\(texts.map{String($0.prefix(230))}) buttons=\(filtered.sorted()) controls=\(controls) webArea=\(hasWeb) secure=\(secure)")
        }
        if secure || (isAuth && !windows.isEmpty) {
            print("AUTH_UI secureInput=\(secure) passwordLabel=\(passwordLabel) touchID=\(touchID) administratorLabel=\(administratorLabel) otherUserOption=\(accountChooser) explicitCredentialError=\(credentialError)")
            auth=true;continue
        }
        if target && app.isFinishedLaunching && !visible.isEmpty && (controls>0 || hasWeb) && !str(win,"AXTitle").isEmpty {
            appReady=true
            if action=="inspect",let w=visible.first,let n=w[kCGWindowNumber as String] as? Int{snapshot(n,"target-window")}
            if action=="interact" {
                let activated=app.activate(options:[.activateIgnoringOtherApps])
                let raised=AXUIElementPerformAction(win,kAXRaiseAction as CFString)
                Thread.sleep(forTimeInterval:0.5)
                print("TARGET_WINDOW activation=\(activated) AXRaise=\(raised.rawValue) active=\(app.isActive) main=\(String(describing: attr(win,"AXMain"))) controls=\(controls) webArea=\(hasWeb)")
            }
            if action=="quit" {print("Ordinary Quit request on target app=\(app.terminate())");exit(0)}
        }
        if agent && texts.contains(where:{$0.localizedCaseInsensitiveContains("verifying") && $0.localizedCaseInsensitiveContains("PKU Learner")}) {pending=true}
        if (agent || finder) && block {
            blockedUI=true
            if action=="inspect" && agent,modalImages.count==1,let n=modalImages[0][kCGWindowNumber as String] as? Int{snapshot(n,"gatekeeper")}
        }
        if settings && specificBlock && filtered.contains(where:{$0.hasPrefix("Open Anyway")}) {exceptionUI=true}
        let newConfirm=mentioned && (agent || settings) && buttons.contains{ ($0.1=="Open" || $0.1.hasPrefix("Open Anyway")) && ($0.2 || agent) }
        if newConfirm {
            confirmUI=true
            if agent && action=="inspect" && modalImages.count==1,let n=modalImages[0][kCGWindowNumber as String] as? Int{snapshot(n,"confirmation")}
        }
        if action=="inspect" || action=="interact" {continue}
        var allowed=[String]()
        if action=="dismiss" && block && (agent || finder) {allowed=["Done","OK","Cancel"]}
        if action=="exception" && settings && specificBlock {allowed=["Open Anyway","Open Anyway…","Open Anyway..."]}
        if action=="confirm" && mentioned && (agent || settings) {allowed=["Open Anyway","Open Anyway…","Open"]}
        for label in allowed {
            let matches=buttons.filter{$0.1==label && (action != "confirm" || $0.2 || agent)}
            let unique=Set(matches.map{$0.0})
            if unique.count != 1 {continue}
            let rc=AXUIElementPerformAction(matches[0].0,kAXPressAction as CFString)
            print("AX_ACTION window=\(index) owner=\(name) label=\(label) role=\(action) rc=\(rc.rawValue)")
            if rc == .success {exit(0)}
        }
    }
}
print("GUI_STATE ready=\(appReady) blocker=\(blockedUI) verifying=\(pending) auth=\(auth) exception=\(exceptionUI) confirmation=\(confirmUI) targetPresent=\(targetPresent)")
