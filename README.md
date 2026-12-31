<p align="center">
  <img src="iMirror/Assets.xcassets/AppIcon.appiconset/icon_256.png" width="128" alt="iMirror icon">
</p>

<h1 align="center">iMirror</h1>

<p align="center">Your iPhone's screen on your Mac, controlled with your mouse, trackpad, and keyboard. No cable, and nothing to install on your phone.</p>

<p align="center"><strong>English</strong> · <a href="README.pl.md">Polski</a></p>

<p align="center">
  <img src="docs/imirror-en.png" width="820" alt="The iMirror window with an iPhone's screen, the menu bar panel, and the list of iPhones">
  <br>
  <em>The picture shows a sample screen.</em>
</p>

<p align="center">
  <a href="https://github.com/mikiniemikolaj/iMirror/releases/latest/download/iMirror.dmg"><strong>Download iMirror</strong></a>
  <br>
  Free, for macOS 14.2 or later.
</p>

## What it does

- **Wireless screen:** shows your iPhone's screen in a phone-shaped window, at up to 60 frames per second. The window rotates with your phone and resizes smoothly.
- **Screen over a cable:** when you plug your iPhone into your Mac, iMirror switches to the cable by itself, because that gives the fastest picture.
- **Automatic connection:** when you open iMirror, it turns on Screen Mirroring on your unlocked iPhone by itself. Apple's own window stays out of sight, so all you see is iMirror. If there's a TV or another AirPlay receiver nearby, iMirror only opens the list, and you choose your Mac on the iPhone yourself. That way your screen won't end up on the TV.
- **Several iPhones:** iMirror remembers your phones and shows which ones are nearby. Open the list with <kbd>⌘</kbd> <kbd>3</kbd> or from the bar above the window, then click the one you want to connect to.
- **The shape of your model:** the window looks like your iPhone, with a Dynamic Island, a notch, or a Home button. iMirror recognizes the model by its screen size, and you can also pick it in the phone's menu on the list.
- **Control:** a click is a tap. You can also press and hold, drag, and scroll with your trackpad or mouse wheel.
- **Typing:** your Mac's keyboard types on your iPhone, including Polish letters.
- **Quick buttons:** Home Screen, App Switcher, and Lock Screen.
- **Sound:** your iPhone plays through your Mac, and one click mutes it.
- **Screenshots and recordings:** they're saved in the Pictures/iMirror folder. You can drag the thumbnail straight into another app.
- **Always on top:** the pin in the bar above the window keeps iMirror above your other apps, including full-screen ones.
- **Menu bar:** the icon shows the connection status and opens iMirror with one click.
- **Updates:** when a new version appears on GitHub, iMirror tells you in its window and with a dot on the menu bar icon. One click installs it.
- **Problem reports:** when something doesn't work, choose **iMirror → Report a Problem…** and describe what happened. If iMirror quits unexpectedly, it offers to send a report the next time you open it.
- **Guide:** it walks you through the first launch step by step. You can come back to it in **iMirror → Setup Guide**.
- **English and Polish:** iMirror picks the language by itself, and you can change it in **iMirror → Language**.

## Requirements

| | macOS 27.3 or later | macOS 14.2–27.2 |
|---|---|---|
| Screen over a cable, control, typing, screenshots, and recordings | yes | yes |
| Wireless screen and automatic connection | yes | no |

Your iPhone needs AssistiveTouch with mouse support, which means iOS 13.4 or later. Your Mac can have an Apple or Intel processor, but macOS 27 runs only on Apple processors, so on an Intel Mac you get the screen only over a cable.

On real devices, iMirror has only been tested on a MacBook Air with macOS 27.3 and an iPhone 16 Pro with iOS 27.2. Other models and older systems should work the same way, but nobody has confirmed that yet.

## Installation

**[Download iMirror.dmg](https://github.com/mikiniemikolaj/iMirror/releases/latest/download/iMirror.dmg)**, open it, and drag iMirror to the Applications folder.

The app doesn't have a paid Apple certificate, so macOS blocks the first launch. Do this once:

1. Open iMirror from the Applications folder and close the message saying that it wasn't opened. Don't move it to the Trash.
2. Go to **System Settings → Privacy & Security** and scroll all the way down.
3. Click **Open Anyway** next to iMirror and confirm.

After that, iMirror installs newer versions by itself, without these steps.

If iMirror doesn't open at all, describe the problem in the [report form](https://docs.google.com/forms/d/e/1FAIpQLSeMpExHRF-gbm-YInRFCDkGMUng2Mb6WXTYOBHf1WoCVi3D0g/viewform).

To remove iMirror, quit it and move it from the Applications folder to the Trash. On your iPhone, turn off AssistiveTouch and delete the two shortcuts if you made them.

## Keyboard shortcuts

| Shortcut | What it does |
|---|---|
| <kbd>⌘</kbd> <kbd>1</kbd> | Home Screen |
| <kbd>⌘</kbd> <kbd>2</kbd> | App Switcher |
| <kbd>⌘</kbd> <kbd>3</kbd> | Your iPhones |
| <kbd>⌘</kbd> <kbd>L</kbd> | Lock the screen |
| <kbd>⌘</kbd> <kbd>S</kbd> | Take a screenshot |
| <kbd>⌘</kbd> <kbd>R</kbd> | Start and stop recording |
| <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>M</kbd> | Mute the sound |
| <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>T</kbd> | Keep the window on top |
| <kbd>⌘</kbd> <kbd>+</kbd> / <kbd>⌘</kbd> <kbd>−</kbd> / <kbd>⌘</kbd> <kbd>0</kbd> | Larger window, smaller window, actual size |

All other shortcuts with <kbd>⌘</kbd>, such as copy and paste, go to your iPhone.

## First launch

The guide in the app shows you the same steps:

1. Pair your iPhone with your Mac over Bluetooth.
2. On your iPhone, turn on **AssistiveTouch** in **Settings → Accessibility → Touch**.
3. Allow iMirror to use Bluetooth and screen recording on your Mac.
4. On your iPhone, open **Control Center**, tap **Screen Mirroring**, and choose your Mac. If your Mac shows a code, enter it on your iPhone.
5. Click **Find the Button** and let iMirror access your local network. Next time, it will show your screen by itself.
6. Make two shortcuts on your iPhone, so that AssistiveTouch is on only while you're connected. They're described below.

You only do this once. If you skip step 5, you turn on Screen Mirroring on your iPhone every time. If you rearrange the buttons in Control Center, choose **iMirror → Find the Screen Mirroring Button**. Without step 6, AssistiveTouch has to stay on all the time.

Your Mac isn't on the list? In your Mac's settings, under **AirDrop & Continuity**, turn on **AirPlay Receiver** and choose **Anyone on the Same Network**.

On macOS older than 27.3, plug in your iPhone and tap **Trust** on it instead of doing steps 4 and 5.

### Shortcuts that turn AssistiveTouch on and off

The first shortcut turns on AssistiveTouch when iMirror connects to your iPhone:

1. On your iPhone, open **Shortcuts**, tap **+** at the bottom, then tap **Edit** in the top-right corner.
2. Tap **Automation**, scroll to **Connectivity**, and choose **Bluetooth**.
3. Tap **Any Device**, select only your Mac, and tap the blue checkmark at the top.
4. In the **Search** field at the bottom, type AssistiveTouch and choose **Set AssistiveTouch**. The shortcut now has two lines: “When … is Connected” and “Turn AssistiveTouch On”.
5. Tap the arrow in the top-left corner.

The second shortcut turns off AssistiveTouch when you close iMirror. Make it the same way, but change **Connected** to **Disconnected** and **On** to **Off**.

A copy made with **Duplicate** has its automation turned off, so it's better to make the second shortcut from scratch.

## What iOS doesn't allow

- Two-finger gestures, such as pinching to zoom in on a photo.
- Hiding the pointer circle. AssistiveTouch draws it.
- Showing the on-screen keyboard while connected. Your iPhone hides it when a keyboard is connected.
- Mirroring a screen that's off. When you lock your iPhone, the picture may stop, and sometimes you have to turn it on again.
- Showing videos with copy protection. You see a black picture instead.

## Privacy

Your iPhone's picture and sound stay on your Mac. iMirror saves only the screenshots and recordings that you make.

It uses the internet for only two things:

- **Updates:** it checks GitHub for a new version and downloads it. It does this when you open it and about every 15 minutes while it's running. You can turn off the automatic checks in **iMirror → Check for Updates Automatically**.
- **Problem reports:** it sends a report through Google Forms, but only when you click **Send**. The report goes only to the author of iMirror.

A report has your description, your email if you add it, and technical details: the versions of iMirror and macOS, your Mac's model, the connection status, recent events, and the crash report if there was one. They don't include your iPhone's picture, name, or address. You can see them before sending, and you can leave them out. iMirror keeps the recent events on your Mac in `~/Library/Caches/pl.michal.iMirror/journal.txt`.

## How it works

- **The wireless screen** arrives over AirPlay. macOS receives it, and iMirror captures the system window with ScreenCaptureKit and draws it in its own.
- **An invisible display** keeps Apple's window out of sight. While iMirror is open, it adds an extra display to your Mac, where that window opens, and removes it when you close iMirror. It also turns off full screen for AirPlay during that time, then restores your setting. While that display exists, <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>3</kbd> saves a screenshot of it too.
- **The screen over a cable** comes from the iPhone screen capture built into macOS, the same one QuickTime Player uses. Your iPhone shows 9:41 as the time while it's on.
- **Automatic connection** works the way a person would do it: iMirror opens Control Center on your iPhone and taps Screen Mirroring. iOS doesn't give apps any other way.
- **Local network access** is only for checking which AirPlay receivers are nearby. iMirror doesn't send anything to them. Without it, you choose your Mac from the list yourself.
- **Control** works over Bluetooth. Your Mac acts as a mouse and keyboard for your iPhone, and AssistiveTouch does the tapping.
- **An update** downloads the DMG file from the latest release on GitHub. iMirror installs it only if the file is complete and signed by the same author. If you run iMirror straight from the DMG file, it opens the release page instead, so move it to the Applications folder first.
- **Muting** uses Core Audio process taps, a macOS feature that captures the sound of a chosen app.

iMirror doesn't use Apple's iPhone Mirroring and doesn't change any system security settings.

## License

You can download and use iMirror for free. The code is here for viewing only: you may not copy or reuse it without the author's permission. See the [LICENSE](LICENSE) file for details.
