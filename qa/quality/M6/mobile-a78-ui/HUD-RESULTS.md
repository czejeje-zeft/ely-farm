# A78 actual HUD quality, layout and Jump QA

- Actual Windows Godot 4.8 Compatibility / Intel UHD, separate QA settings/save path, no production source edits by this task.
- Clean native exit 0. Six actual GUI states (Eco fixed, Balanced fixed, Balanced adaptive, Detail with effective adaptive disabled, Eco adaptive, Eco fixed) persisted and matched scale, MSAA, frame cap, shadow range/budget on underlying geometry quality 0.
- Fixed Eco 0.8 scale remained unchanged for 6.207 s / 150 actual frames; time advanced 4.969 simulated minutes. Not a controlled performance test.
- Actual output / nominal 3D estimate (not queried GL buffer):
  - 1280x720 / 1024x576
  - 1280x576 / 1024x461
  - 1200x600 / 960x480
  - 1024x768 / 819x614
- All eight real pause/gameplay screenshot layouts passed, zero clipped controls/labels. Actual screenshots show full edge-to-edge scene, no internal letterboxing.
- Forced mobile layout QA: actual Jump GUI button caused 0.8917 m upward displacement, physical landing, released action; phases Ascend, Apex, Descend, Land. A desktop mouse click is not a physical Android touch or simultaneous joystick test.
- Synthetic cutout test: 2400x1080 screen, safe (100,20,2220,1040), mapped to logical 1600x720. All 13 real gameplay HUD labels/buttons within proposed margins, zero overflow. QA restored margins; no production safe-area integration.
- Cloud A78 exact independent headless test also passed 6 settings, 2 actual layouts, physical Jump, synthetic cutout, fixed Eco.
- 206 animal agents, 60 fish, original A55 facade/45 fixture setup held. Ordinary ObjectDB leak warning remains.
- Visual limits: scene does not meet hyperrealism; Eco 80% shows aliased roof/windows and noisy foliage. Mobile buttons are visible but small/translucent over busy vegetation. Physical Android fullscreen, safe area, multitouch, device FPS and sustained thermal behavior remain open.

Evidence: hud-native/hud-settings.json, native-hud-retry.txt, A78-native-aspect-contact.jpg, headless-hud-verified/log-retry.txt. Exact QA script tested in both: SHA256 0dd65f733cdb12167e15b04d01d263145d4cff3f35e8c92daa795a57cd1ddacd.
