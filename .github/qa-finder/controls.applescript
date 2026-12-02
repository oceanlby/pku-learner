on run argv
  set verb to item 1 of argv
  set report to {}
  with timeout of 12 seconds
    tell application "System Events"
      repeat with procName in {"CoreServicesUIAgent", "Finder", "System Settings", "SecurityAgent", "PKU Learner"}
        if exists application process (contents of procName) then
          set procRef to a reference to application process (contents of procName)
          if procName as text is "SecurityAgent" and (count windows of procRef) > 0 then
            set end of report to "Authentication sheet present: requires an actual authorized user"
          else
            repeat with currentWindow in (get windows of procRef)
              try
                set itemsList to entire contents of currentWindow
                set appMention to false
                set isSecure to false
                set candidates to {}
                repeat with e in itemsList
                  try
                    set theRole to role of e
                    if theRole is "AXTextField" then
                      if subrole of e is "AXSecureTextField" then set isSecure to true
                    end if
                    if theRole is "AXStaticText" or theRole is "AXButton" or theRole is "AXHeading" then
                      set labelText to name of e
                      if labelText is missing value and theRole is "AXStaticText" then set labelText to value of e
                      if labelText is missing value and theRole is "AXButton" then set labelText to description of e
                      if labelText is not missing value then
                        set labelText to labelText as text
                        if labelText contains "PKU Learner" then
                           set appMention to true
                           set end of report to ((contents of procName) & " text: " & labelText)
                        end if
                        if theRole is "AXButton" and labelText is in {"Open Anyway", "Open Anyway…", "Open Anyway...", "Open", "Done", "Cancel", "OK", "Move to Trash"} then
                          set end of report to ((contents of procName) & " button: " & labelText)
                          set end of candidates to {labelText, contents of e}
                        end if
                      end if
                    end if
                  end try
                end repeat
                if isSecure then
                  set end of report to "Secure input: stopping before authentication"
                else if appMention and verb is not "inspect" then
                  set permitted to {}
                  if verb is "dismiss" and (contents of procName) is in {"CoreServicesUIAgent","Finder"} then set permitted to {"Done","OK","Cancel"}
                  if verb is "exception" and (contents of procName) is "System Settings" then set permitted to {"Open Anyway","Open Anyway…","Open Anyway..."}
                  if verb is "confirm" and (contents of procName) is in {"CoreServicesUIAgent","System Settings"} then set permitted to {"Open Anyway","Open"}
                  repeat with labelGoal in permitted
                    repeat with b in candidates
                      if item 1 of b is (contents of labelGoal) then
                        click (item 2 of b)
                        set end of report to ((contents of procName) & " selected: " & (contents of labelGoal))
                        return report
                      end if
                    end repeat
                  end repeat
                end if
              end try
            end repeat
          end if
        end if
      end repeat
    end tell
  end timeout
  return report
end run
