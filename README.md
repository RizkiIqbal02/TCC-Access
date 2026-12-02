# TCC • Access

Small macOS GUI to list installed apps and manage their privacy (TCC) permissions:
Allow / Deny / Not set for Microphone, Camera, Screen Recording, Accessibility,
Input Monitoring, Full Disk Access, Photos, Contacts, Calendars and folders.

Built for Hackintosh setups where AMFI is disabled and macOS denies third-party
permission prompts. Uses the private `TCC.framework` (`TCCAccessSetForBundle`,
`TCCAccessResetForBundle`, `TCCAccessCopyInformation`) and therefore needs the
`com.apple.private.tcc.manager` entitlement, which only works ad-hoc signed with AMFI disabled.

## Build

    ./build.sh            # -> build/TCC • Access.app
    ./build.sh install    # also copies to /Applications

Requires Xcode command line tools (swiftc). Restart the target app after changing its permission.
