# JetFUEL

<p align="center">
  <img src="assets/icon.png" alt="JetFUEL logo" width="180">
</p>

JetFUEL is a Windows 10/11 setup wizard for full-size JetKVM, JetKVM Mini (Ethernet) and JetKVM Mini W (Wi-Fi).

Run preflight with the device's LAN address. Full-size devices use the Linux and SSH setup below. Minis use the firmware's network interfaces.

## Quick Start

Open PowerShell as Administrator, then run:

```powershell
irm https://raw.githubusercontent.com/GoblinRules/JetFUEL/main/Install-JetFuel.ps1 | iex
```

That bootstrap downloads JetFUEL into:

```text
%LOCALAPPDATA%\JetFUEL
```

Then it launches the wizard.

Administrator PowerShell is recommended because the bootstrap may need to install or detect Windows prerequisites such as Git Bash.

## Run From A Local Clone

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\JetFuel.ps1
```

## What It Does

### Mini setup and fleet profiles

1. Connect the wired Mini to Ethernet, or complete Mini W Wi-Fi onboarding. Enter its LAN address on **Setup** and select **Run preflight**, or use **Web UI → Scan network → Use selected**. The Mini reports its SKU before SSH or Git is needed.
2. For a fresh Mini, enter a **Web UI password** and choose **Set up access**, or complete onboarding in the device UI. Install JetFUEL's **Web UI** support and open the device there once to establish the authenticated session used for configuration.
3. Load a saved profile, check its target address, and choose **Settings → Apply settings**. The Mini accepts auto update, keyboard layout, display brightness, dim/off timers, HDMI sleep and an optional network hostname. JetFUEL logs each acknowledged change. If a later setting fails, inspect the log and retry the profile. The Wake-on-LAN action also saves a target through the Mini session. Firmware controls domain, mDNS and IPv6. Linux file overrides, force reboot and Rockchip recovery tools are full-size features.
4. **Diagnostics → Quick check** reads the Mini's own firmware diagnostics. **Save full report** exports its diagnostic JSON. **Inventory** includes the reported MAC, hostname and firmware version. A password-protected Mini requires the local password on Setup for these HTTP reads.

**For tailnets with more than 64 peers**, leave **Use external Tailscale subnet router** selected. **Show subnet route** prints the route for the selected Mini. Use a separate always-on Tailscale router with IP forwarding on the Mini's LAN. Reserve the Mini's IPv4 address, advertise its `/32` alongside any existing routes, approve it in Tailscale and allow the intended admins access. One router can serve multiple Minis at that site. From an off-site client accepting subnet routes, open the Mini's LAN IP and run **Check routed access**. An on-site LAN check alone cannot verify the remote path. JetFUEL saves this choice in the profile and leaves router configuration to the router administrator. [Tailscale subnet routers](https://tailscale.com/docs/features/subnet-routers)

For **native Tailscale**, clear the subnet-router option and choose **Enable Mini Tailscale**. Use an auth key or check status for a browser sign-in link. An optional Tailscale name updates the device network hostname. The Mini persists its own enrollment. **Check Tailscale** shows the firmware's connection state, peer warnings and assigned IP. The embedded client is experimental and has a 64-peer table. A firmware update can change which peers get a slot. JetFUEL cannot increase the table. [Mini Tailscale instructions](https://jetkvm.com/docs/networking/tailscale)

Mini settings use JSON-RPC over the WebRTC connection in JetFUEL's embedded Web UI, through the same dashboard hook used by the vendor's automation. If a firmware version omits a method or the session disconnects, JetFUEL reports the failure. The stock UART console provides log output. USB recovery uses the firmware image for the specific wired or wireless model. [Vendor RPC client](https://github.com/jetkvm/mini/blob/28bf553f9154e2a36250ee7191098e5b5d00713c/tools/e2e/rpc_call.mjs) · [Mini recovery guide](https://jetkvm.com/docs/advanced-usage/factory-reset-mini)

### Full-size setup and shared Windows tools

- Checks for Git Bash or WSL bash.
- Offers to install Git for Windows with `winget` if Git Bash is missing.
- Checks for Windows SSH tools.
- Creates an SSH key pair when needed.
- Copies the public key so it can be pasted into JetKVM Developer Mode.
- Checks JetKVM network, web UI, and SSH reachability.
- Guides the required JetKVM UI steps.
- Runs the JetKVM Tailscale installer.
- Supports optional Tailscale auth keys.
- Supports optional Tailscale hostname naming.
- Supports clean Tailscale installs.
- Provides Tailscale check, repair, and remove actions.
- Checks and repairs the JetKVM Tailscale boot hook at `/userdata/init.d/S22tailscale`.
- Provides a Web UI tab that embeds the official JetKVM interface directly inside JetFUEL using verified Microsoft WebView2 support.
- Provides a Diagnostics tab for health checks, D-state process detection, JetKVM app/crash logs, saveable support reports, reboot tools, OTA access, and guarded DFU recovery resources.
- Provides an Inventory tab that combines JetKVM identity with a local Windows PC hardware/network summary, displays both in JetFUEL, and lets the user explicitly save or copy the report.
- Keeps colour-coded logs and a copy-log button.
- Provides an Identity tab for JetKVM MAC status, generated local-administered MAC profiles, custom MAC override, and clearing the user override.
- Loads JetKVM's default EDID/USB identity presets, scans the Windows PC for monitor EDID and USB keyboard/mouse VID/PID candidates, then lets you choose human-readable display and USB identity candidates.
- Applies selected EDID and USB identity values to JetKVM by backing up and updating `/userdata/kvm_config.json` over SSH, then offering to reboot JetKVM so the values load.
- Scans this Windows PC for network adapters, optionally enables Wake-on-LAN on the selected adapter, and adds the PC as a JetKVM Wake on LAN target.
- Provides an opt-in `BIOS - WARNING` tab for supported Dell, HP, and Lenovo PCs to scan local BIOS settings and apply Wake-on-LAN / AC power recovery prep using bundled ConfigJon Firmware-Management scripts.
- Applies optional JetKVM device defaults for auto update, keyboard layout, display brightness/timers, HDMI sleep, network hostname/domain, mDNS, and IPv6 mode.
- When a network hostname is enabled, writes JetKVM's runtime `/etc/hostname` and `/etc/hosts` as well as config, then offers a reboot so DHCP startup can use the new name.

## EDID And USB Identity

JetFUEL can scan the Windows machine running the wizard for monitor EDID records and USB keyboard/mouse/HID VID/PID candidates.

On the Identity tab:

- `Scan PC` loads JetKVM's built-in EDID/USB presets, then reads local monitor EDID and USB input candidates. USB candidates include a Windows serial or instance value when Windows exposes one.
- `Apply EDID` writes the selected EDID hex content to JetKVM's `hdmi_edid_string` config value. This is the same content JetKVM's web UI labels as `EDID File`.
- `Apply USB` writes the selected VID/PID/manufacturer/product to JetKVM's `usb_config` value.

Both apply actions create a timestamped backup of `/userdata/kvm_config.json` first, then offer to reboot JetKVM so the KVM service reloads the setting.

USB identity changes the JetKVM composite USB gadget identity. It does not fully clone every descriptor from a separate physical keyboard or mouse.

See [docs/edid-selector-plan.md](docs/edid-selector-plan.md).

JetFUEL is also tracking broader JetKVM identity options for display EDID, USB keyboard/mouse identity, and advanced MAC address override. See [docs/device-identity-plan.md](docs/device-identity-plan.md).

Current identity support includes generated MAC profiles such as Android/media, Fire TV/streaming, TP-Link smart plug/IoT, and generic IoT. These profiles use local-administered generated MAC addresses by default; JetFUEL does not clone the Windows PC MAC address.

## Wake-on-LAN Target Setup

JetFUEL can help set up the JetKVM Wake on LAN button for the Windows PC running the wizard.

On the Identity tab:

- `Scan NICs` finds physical Windows network adapters, prefers active/default-route wired adapters, formats the MAC address, and calculates the IPv4 broadcast address.
- `Set up WOL` can optionally enable Wake-on-LAN on the selected Windows adapter, then writes the PC name, MAC, and broadcast IP into JetKVM's `wake_on_lan_devices` config list.

Local WOL enablement requires PowerShell as Administrator and a NIC driver that exposes Wake-on-Magic-Packet settings. Many PCs also need Wake-on-LAN enabled in BIOS/UEFI. Wired Ethernet is usually more reliable than Wi-Fi for WOL.

The JetKVM target write creates a timestamped backup of `/userdata/kvm_config.json` and then offers to reboot JetKVM so the web UI reloads the Wake on LAN device list.

## BIOS Prep (Dell/HP/Lenovo)

The `BIOS - WARNING` tab is optional and only affects the Windows PC running JetFUEL. It is not part of the Tailscale installation workflow and never runs automatically.

JetFUEL bundles pinned copies of ConfigJon Firmware-Management scripts for Dell, HP, and Lenovo so it can:

- Scan supported local BIOS/UEFI settings.
- Preview planned changes before anything is written.
- Enable BIOS Wake-on-LAN support where the model exposes a matching setting.
- Set power-on-after-AC-restore where the model exposes a matching setting.
- Disable known deep sleep / maximum power saving settings that can block Wake-on-LAN.

JetFUEL does not change PXE/network boot order.

BIOS passwords are typed only for the current run. JetFUEL passes them to the child PowerShell process through environment variables, redacts them from logs, and does not save them.

Credit: BIOS scan/apply support uses [ConfigJon Firmware-Management](https://github.com/ConfigJon/Firmware-Management), bundled under its MIT license.

Useful vendor resources:

- Lenovo direct download: https://download.lenovo.com/pccbbs/thinkvantage_en/system_update_5.08.03.59.exe
- Lenovo download page: https://support.lenovo.com/gb/en/solutions/ht037099
- HP direct download: https://ftp.hp.com/pub/softpaq/sp143501-144000/sp143621.exe
- HP download page: https://ftp.ext.hp.com/pub/caps-softpaq/cmit/HP_BCU.html
- Dell direct download: model-specific; use Dell Support for the target model/service tag.
- Dell download page: https://www.dell.com/support/contents/en-uk/article/product-support/self-support-knowledgebase/fix-common-issues/bios-uefi
- ConfigJon site: https://www.configjon.com/

## Wizard Flow

1. In `1 - Deployment details`, enter the JetKVM address, optional Tailscale name/auth key, SSH key, and installer options.
2. In `2 - Preflight checks`, click `Run preflight`.
3. In `3 - Developer Mode SSH required`, click `Copy public key` and open the JetKVM UI.
4. In JetKVM Settings > Advanced, enable Developer Mode, paste the SSH public key, and save.
5. Click `4 - Install Tailscale`.

After Tailscale is online, you can remove the SSH public key from JetKVM or disable Developer Mode again if you do not need SSH access.

Preflight also reads the JetKVM hardware SKU, app version, and system version over SSH. The Setup status indicators therefore show which JetKVM hardware variant is connected when the device exposes its SKU. If Tailscale is already connected, JetFUEL captures its `100.x` IPv4 address and enables `Open remote UI`.

For a verified full-size JetKVM, preflight compares the device clock with the Windows PC's UTC time over SSH. If the difference exceeds 60 seconds in either direction, JetFUEL sets the device clock and reads it back to verify the correction. The official and bundled installer flows repeat this check after the installation reboot, before enrollment. **Repair Tailscale** also checks UTC before repairing an existing installation. Ensure the deployment PC shows the correct time.

On a full-size unit, a successful SSH preflight also installs `/userdata/init.d/S21jetfuel-clock` and seeds `/userdata/.jetfuel-last-utc`. At boot, before the Tailscale hook, the device recovers a reset clock from an RTC that JetFUEL successfully set if available, or from its last saved UTC. A local worker rechecks every 30 seconds in case the clock is reset again after startup. For a later recovery without a usable RTC, it also counts time elapsed on the current boot. The persistent checkpoint is refreshed after six hours of clock advance and on an orderly shutdown. Quick Diagnostics shows the latest recovery decision. This runs with the Windows PC disconnected.

A saved checkpoint cannot account for time spent powered off. For accurate UTC after a cold boot, leave the firmware's time synchronization enabled and configure a reachable time source. Repeated NTP refusals or timeouts in the app log mean the KVM received no usable reply from those servers on UDP 123. If UTC is correct and Tailscale still times out fetching its control key, check outbound HTTPS from the KVM to `controlplane.tailscale.com` on TCP 443.

## Saved Deployment Profiles

The compact profile picker at the top of Setup can save the current values, load a named profile, or delete a profile. Profiles are stored per Windows user under `%APPDATA%\JetFUEL\Profiles` and remain available after JetFUEL cleanup.

Profiles save reusable deployment choices: JetKVM and Tailscale addresses, Tailscale name/version, SSH key path and creation choices, installer source, device settings, MAC profile, Wake-on-LAN target, and BIOS-prep selections. They never save Tailscale auth keys, SSH key passphrases, BIOS passwords, logs, generated identities, or SSH key contents.

The optional JetKVM Web UI password is saved only when `Save securely` is selected. It is encrypted with Windows DPAPI for the current user and normally cannot be decrypted by another Windows account or on another Windows installation.

On exit, JetFUEL offers to name and save the current session. It can then create a Desktop shortcut using the JetFUEL icon. The shortcut launcher is stored under `%APPDATA%\JetFUEL\Launcher`, downloads the latest `main` bootstrap when launched, and uses the local bootstrap copy as a fallback when available.

## JetFUEL Web UI

The `Web UI` tab loads the JetKVM's official web interface directly inside the JetFUEL window. Video, keyboard/mouse input, settings, and authentication therefore use the same interface served by the selected JetKVM.

- `Install Web UI` downloads the pinned `Microsoft.Web.WebView2` SDK package from NuGet, verifies its SHA-256, and installs the private WinForms support files under `%LOCALAPPDATA%\JetFUEL\tools\webview2`.
- If the shared Microsoft Edge WebView2 Runtime is missing, JetFUEL downloads Microsoft's Evergreen installer and verifies its Microsoft Corporation Authenticode signature before running it.
- Enter a device address or reuse the Setup address, then select `Open`. The toolbar also provides Back, Forward, Refresh, and `Open externally`.
- `Scan network` performs a one-time manual probe of the active local `/24`, then lists web servers that return JetKVM's `/device/status` response. It runs only when clicked, never scans in the background, and does not depend on mDNS discovery.
- `Remove support` closes the embedded control and removes JetFUEL's private support files and browser cache. It leaves the shared WebView2 Runtime installed because Windows and other applications may use it.

Authentication remains inside the embedded JetKVM web session. If a Web UI password is entered on Setup, JetFUEL uses it only for a same-origin local-login request and never writes it to the log. It is persisted only when `Save securely` is selected, as current-user Windows DPAPI ciphertext. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for the WebView2 SDK notice.

## JetKVM And Local PC Inventory

The `Inventory` tab uses the JetKVM address and SSH private key entered on the `Setup` tab. Select `Collect details` to read and display:

- KVM make and model, JetKVM app version, and system version.
- Hardware serial number and Ethernet MAC address.
- JetKVM hostname and Tailscale hostname.
- Whether JetKVM cloud access is configured.
- The local Windows PC name, make, model, Windows 10/11 edition and build, BIOS serial number, and primary active physical network-adapter MAC address. PCI/USB hardware is preferred over virtual adapters such as Tailscale, Hyper-V, or VMware.
- The local PC processor and installed physical memory.
- The current external IP address. This lookup uses `api.ipify.org` with a short timeout; a failed lookup is recorded as `Unavailable` without stopping the report.

Collection does not write a file automatically. `Save report` opens a standard Windows Save dialog with a suggested timestamped filename, `Copy details` copies the same formatted report to the clipboard, and `Open saved report` opens the most recently saved file.

Developer Mode SSH must be enabled while collecting the JetKVM inventory. Local PC fields are collected with Windows CIM and do not require JetKVM access.

The report contains device serial numbers, MAC addresses, hostnames, and network-related identifiers, so review it before sharing. It does not include SSH keys, passwords, Tailscale auth keys, or the JetKVM cloud token; cloud status is reported only as configured or not configured.

## Installer Script Sources

The `Install script` field in Deployment details lets you choose which install script to use:

- `Official JetKVM`: downloads JetKVM's current hosted installer script.
- `JetFUEL repo`: uses the local reference copy stored in this repository.
- `Custom URL`: downloads a compatible custom script URL configured in Settings.
- `Local file`: runs a compatible local script configured in Settings.

The default is `Official JetKVM`.

The repository includes a copy of JetKVM's installer script as `install-tailscale.sh`. It is included as a reference/fallback in case JetKVM changes the hosted script later. Because the upstream script does not publish a separate script version, JetFUEL records a fetch timestamp and SHA256 hash in `install-tailscale.metadata.json`.

Custom scripts must keep the same command-line contract:

```text
[-v|--version <tailscale-version>] [-y|--yes] [-c|--clean] <JetKVM-IP> [-- <tailscale up args...>]
```

They must install/configure Tailscale on the JetKVM, handle reboot/return, and print any Tailscale login URL.

## JetKVM Device Settings

The Settings tab can apply a small set of JetKVM config-backed defaults by editing `/userdata/kvm_config.json` over SSH and then offering to reboot the JetKVM.

Current settings include:

- General: auto update enabled/disabled.
- Keyboard: English (UK) or English (US) keyboard layout.
- Hardware: display brightness, dim timer, off timer, and HDMI sleep mode.
- Network: optional hostname, domain mode, mDNS mode, and IPv6 mode.

Hostname changes are written to `/userdata/kvm_config.json`, `/etc/hostname`, and `/etc/hosts`. Reboot the JetKVM after applying if you need the DHCP lease name to change; with `udhcpc`, a simple lease renew can keep the old lease hostname until startup uses the new hostname.

JetFUEL does not currently set the local JetKVM password. Use JetKVM Settings > Access for that flow. JetKVM's Hide Header and Hide Status Bar options are browser UI preferences, not device config values, so JetFUEL does not push them globally over SSH.

## Diagnostics, Updates, And Recovery

The `Diagnostics` tab uses the Setup tab JetKVM address and SSH key. Its health actions are read-only:

- `Quick check` fills a compact summary box with the JetKVM app/system versions, hardware model/SKU, revision, storage type/capacity/usage, and RAM total/used/allocated/available/cache figures. It also collects detailed uptime and load, uninterruptible D-state processes, important services, network, Tailscale state, JetFUEL boot-hook/watchdog state, and recent kernel messages.
  RAM `used` excludes reusable cache/buffers; `allocated` is total RAM minus the kernel's `MemAvailable` estimate.
- `Save full report` adds the process list, `/userdata/jetkvm/last.log`, text crash logs from `/userdata/jetkvm/crashdump`, display/USB state, thermal readings, persistent-file inventory, and the full kernel log.
- `View app log` and `View crash logs` load the relevant debug text into JetFUEL's colour-coded status log.

Diagnostic reports can contain IP and MAC addresses, device identifiers, and application log content. Review a saved report before sharing it.

Restart and update actions have different scopes:

- `Reboot JetKVM` requests a normal Linux reboot.
- `Force reboot` uses `reboot -f`, skips the normal orderly shutdown path, and is only for a device that will not recover with a normal reboot.
- A true electrical power cycle cannot be performed by software running on the JetKVM after its own input power has been removed. Use switched USB/PoE power, an independent smart plug, or physically disconnect and restore power.
- `Open OTA settings` opens the JetKVM UI. Settings > General > Check for Updates is the recommended update path.
- `Manual app update` is an advanced fallback. It queries JetKVM's official release API for the detected hardware SKU, verifies the app SHA-256, stages the app, and reboots. It updates the app component only and bypasses the normal staged rollout.

The recovery downloads are not routine update tools:

- [DriverAssistant v5.14](https://github.com/jetkvm/rv1106-system/releases/download/v0.2.5/DriverAssitant_v5.14.zip) installs the Rockchip USB recovery driver on Windows.
- [SocToolKit v2.5](https://github.com/jetkvm/rv1106-system/releases/download/v0.2.5/SocToolKit_v2.5_20250701_01_win.zip) flashes a recovery image while the JetKVM is physically placed into Maskrom/DFU mode.
- The [latest jetkvm-v2 recovery image](https://api.jetkvm.com/releases/system_recovery/latest?sku=jetkvm-v2) must only be used for the matching hardware SKU.
- Follow the [official JetKVM factory reset/DFU guide](https://jetkvm.com/docs/advanced-usage/factory-reset-dfu). Recovery flashing can erase or reset the device.

## Tailscale Auth Key Notes

Tailscale auth keys are optional.

Use the auth key checkbox only when you have a pre-authentication key from the Tailscale admin console. It should usually start with:

```text
tskey-auth-
```

The key ID shown in the Tailscale admin table, often ending in `CNTRL`, is not enough.

## Exit and cleanup

Use the red `EXIT` button in the wizard header when you are finished.

- `No` exits only.
- `Yes` removes JetFUEL temp folders and the downloaded `%LOCALAPPDATA%\JetFUEL` bootstrap copy when present.
- This cleanup closes the embedded Web UI and removes its private SDK files and browser cache below `%LOCALAPPDATA%\JetFUEL`. The shared Microsoft Edge WebView2 Runtime is not uninstalled.
- SSH keys are left in place.
- Git for Windows / Git Bash is only uninstalled after a second confirmation because other tools may depend on it.

## Troubleshooting

- Run PowerShell as Administrator for the smoothest setup.
- If Git Bash is missing, JetFUEL can install Git for Windows only when `winget` is installed and working.
- If `winget` says the application cannot be started, use the wizard's App Installer repair option to open the Microsoft Store and install/reinstall App Installer, or choose the Git download option and install Git for Windows manually.
- If the JetKVM stays in `NeedsLogin`, use `Check Tailscale` and look for a login URL in the status log.
- If Tailscale goes offline after a reboot, use `Check Tailscale` to verify `/userdata/init.d/S22tailscale`, then use `Repair Tailscale` to recreate JetFUEL's robust boot hook/watchdog and rerun `tailscale up`.
- If Tailscale says `failed to connect to local tailscaled`, the daemon did not start, its socket was not ready, or its LocalAPI is hung. `Repair Tailscale` writes a boot hook that waits for networking and `/dev/net/tun` before starting `tailscaled`. Its watchdog restarts an exited daemon, a daemon with no socket, or a daemon whose health probe times out three times consecutively.
- If `Repair Tailscale` says JetKVM must restart, allow the reboot. After the JetKVM comes back, run `Check Tailscale`; if it still shows `NeedsLogin`, run `Repair Tailscale` again with a reusable `tskey-auth-...` key or use the browser login URL.
- Tailscale auth keys must be full pre-authentication secrets beginning with `tskey-auth-`. The key ID ending in `CNTRL` is not enough.
- Newer OpenSSH clients can print `connection is not using a post-quantum key exchange algorithm` when talking to JetKVM SSH. JetFUEL suppresses it where supported; it is an SSH warning and should not be treated as the Tailscale install failure.
- Tailscale installation may fail if the JetKVM itself is set up/authenticated using Google auth. Use local JetKVM authentication for this SSH/Developer Mode flow.
- If SSH login fails, confirm Developer Mode is enabled, the public key was saved in JetKVM Settings > Advanced, and the selected private key matches the public key.
- If Wake-on-LAN does not wake the Windows PC, confirm WOL is enabled in BIOS/UEFI, Windows adapter power management, and the NIC advanced driver settings. Prefer wired Ethernet. Some Wi-Fi adapters and USB Ethernet adapters cannot wake a fully powered-off PC.
- If BIOS prep reports unsupported or missing settings, the local model may use different firmware setting names. Check the vendor BIOS tool/download page for that model and use the BIOS UI manually where needed.
- If the BIOS tab reports a bundled ConfigJon script is missing, rerun the latest `irm https://tails.revhooks.cc | iex` bootstrap so the `third_party\ConfigJon-Firmware-Management` files are downloaded.
- If JetKVM video or services become slow or unresponsive, run Diagnostics > Quick check and inspect `UPTIME AND LOAD` plus `D-STATE PROCESSES`. Save a full report before rebooting if the fault is repeatable.
- If the JetKVM app crashes, use Diagnostics > View app log and View crash logs. A saved full report includes those text logs and kernel messages for support analysis.
- Use normal OTA updates before the manual app updater. Use DriverAssistant/SocToolKit only for physical DFU recovery, not as general Windows or JetKVM update utilities.

## Disclaimer

JetFUEL is an unofficial helper tool. It is not made by, endorsed by, or supported by JetKVM or Tailscale.

This tool enables Developer Mode SSH on your JetKVM as part of the setup flow. Developer Mode can weaken device security while enabled. Review the steps before running them, and disable Developer Mode or remove the SSH key afterwards if you do not need ongoing SSH access.

Use at your own risk. You are responsible for reviewing scripts before running them, especially when using `irm | iex`, custom installer URLs, or local installer scripts.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).

Bundled ConfigJon Firmware-Management scripts are MIT licensed by ConfigJon. Their copied license is stored at [third_party/ConfigJon-Firmware-Management/LICENSE](third_party/ConfigJon-Firmware-Management/LICENSE).
