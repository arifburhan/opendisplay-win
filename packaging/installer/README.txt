OpenDisplay for Windows
=======================
by Arif Burhan TARHAN - TARHAN AI WORKS

Use an iPad, iPhone or Android tablet/phone as a second screen for this
Windows PC, over a USB cable or Wi-Fi, with the free OpenDisplay app
(https://opendisplay.app). Touch and scrolling work on the device, and
Apple Pencil on an iPad.

Setup already installed everything: the app, the virtual screen driver (it
makes the device an EXTRA screen instead of a copy of your main one) and,
for Android devices on USB, Android's adb tool.


Requirements on the device
--------------------------
- iPad/iPhone: the OpenDisplay app from the App Store. For USB, Windows also
  needs Apple's device support: install the "Apple Devices" app from the
  Microsoft Store (or iTunes).
- Android: the OpenDisplay app from Google Play. For USB, turn on USB
  debugging once: Settings > About > tap "Build number" 7 times, then
  Settings > Developer options > USB debugging. Plug in the cable and tap
  "Allow" when the device asks.
- Wi-Fi: the PC and the device on the same network (see Troubleshooting).


Use
---
1. Open OpenDisplay on the device. Plug in the cable, or stay on Wi-Fi.
2. Start OpenDisplay from the Start menu. It runs in the background with an
   icon in the notification area (bottom right; it may sit under the ^
   arrow). Within a few seconds the device becomes a second screen.

The icon shows the state:
   grey   waiting for a device (open OpenDisplay on it)
   blue   streaming: the device is your second screen
   amber  mirroring although "Extend" is selected, or a problem
Click it for the menu: Extend / Mirror a screen, Connection (Automatic,
USB cable only, Wi-Fi only), Battery saver, Start with Windows, log file,
Quit.

Leave it running: when the device locks, the app is closed or the cable is
pulled, it reconnects by itself. Arrange the screen left or right of your
monitor in Windows Settings > System > Display; Windows remembers it.

Touch drives the mouse: tap = click, drag = drag, two fingers scroll.


Troubleshooting
---------------
- Icon stays grey on Wi-Fi: OpenDisplay must be open in the foreground on
  the device. On an iPad, allow Settings > Privacy & Security > Local
  Network > OpenDisplay. The PC and the device must be on the same subnet:
  compare the first three numbers of their IP addresses. A mesh system or
  range extender can put them on different ones; then use the cable, or
  connect directly from a command prompt:
      "C:\Program Files\OpenDisplay\opendisplay-win.exe" run --to 192.168.1.50 --stay --wait
  (quit the tray app first; only one can run at a time).
- Android not found on USB: check USB debugging is on and you allowed this
  PC on the device. "opendisplay-win.exe list" shows what is found.
- See what is happening: tick "Write log file" in the tray menu, then
  "Open log file".
- Text too small or too big on the device: Windows Settings > Display >
  select the extra screen > Scale.


Uninstall
---------
Settings > Apps > Installed apps > OpenDisplay for Windows > Uninstall.
This also removes the virtual screen driver if this Setup installed it.
Your settings stay in %APPDATA%\OpenDisplay.


Privacy
-------
Everything stays between this PC and your device: no account, no cloud.
The picture is sent unencrypted, so use the cable or a network you trust.


Credits and licenses
--------------------
OpenDisplay for Windows is developed and published by TARHAN AI WORKS:
Android support, the Windows installer, packaging and fixes.
Copyright (C) 2026 Arif Burhan TARHAN, TARHAN AI WORKS.

It is free software under the GNU GPL v3 (LICENSE.txt). It builds on:
- opendisplay-win by vhdlmike-labs, the Windows sender it started from
  (https://github.com/vhdlmike-labs/opendisplay-win);
- the OpenDisplay project's protocol code and device apps
  (https://github.com/peetzweg/opendisplay, GPL-3.0).
The virtual display driver is "Virtual Display Driver" by
VirtualDrivers/MikeTheTech (MIT, driver\LICENSE.txt).
adb is part of Android SDK Platform-Tools by Google (adb\NOTICE.txt).
