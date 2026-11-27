# CP3A.261005.005 (`akita`)

## Build Assets

- `builds/CP3A.261005.005/root.sh` — build-specific Stage 1 + Stage 2 script 
- `builds/CP3A.261005.005/akita-CP3A.261005.005.ksym.tsv` — kernel symbols for `CP3A.261005.005`
- `builds/CP3A.261005.005/exploit/libtimer.so` — built from [Pixel-Timer](https://github.com/Sirpixelalittle/Pixel-Timer/tree/main) for `akita`

## Notes & Logs

Example successful root log:
```bash
$ ./get_root.sh --build CP3A.261005.005
[14:43:58] Using explicitly requested build: CP3A.261005.005
[14:43:58] Rebooting smartphone...
[14:44:02] Device is down, waiting for boot...
[14:44:02] Waiting for device to finish booting...
[14:44:32] Boot completed.
[14:44:32] Waiting 5s for the UI to settle...
[14:44:37] Done.
[14:44:37] Pushing exploit to the device...
[push libtimer.so] rc=0 <repo>/builds/CP3A.261005.005/exploit/libtimer.so: 1 file pushed, 0 skipped. 50.4 MB/s (8193160 bytes in 0.155s)
[14:44:38] Launching the exploit on the device...
[14:44:38] Session log: /tmp/session.rS8geM.log
[14:44:38] Waiting for the 'ROOT_SHELL_READY' pattern in exploit log...
[14:45:10] Success. Found the 'ROOT_SHELL_READY' pattern in exploit log.
[14:45:10] Exploit finished. Post-run steps...
[14:45:13] root verified
[14:45:13] The slide from exploit log: 0x1bd3c00000
[14:45:13] Patching the kernel module...
patched=209 missing=0
[14:45:29] The kernel module has been patched.
[14:45:29] Pushing patched module...
[push kernelsu-patched.ko] rc=0 <repo>/third_party/kernelsu-next/modules/kernelsu-patched.ko: 1 file pushed, 0 skipped. 19.0 MB/s (421800 bytes in 0.021s)
[14:45:30] Pushing ksud-pixel...
[push ksud-pixel] rc=0 <repo>/third_party/kernelsu-next/bin/ksud-pixel: 1 file pushed, 0 skipped. 63.3 MB/s (5014968 bytes in 0.075s)
[14:45:32] Executing <insmod allow_shell=1> command...
[14:45:32] insmod was successful! (kernelsu loaded in /proc/modules)
[14:45:32] Close connection.
[14:45:34] Session log: /tmp/session.rS8geM.log
[14:45:36] Verifying the <kernelsu> module on the device: kernelsu 319488 0 - Live 0x0000000000000000 (O)
[14:45:36] Executing <ksud-pixel su> command...
[14:45:37] The <ksud-pixel su> output: uid=0(root) gid=0(root) groups=0(root) context=u:r:ksu:s0
Enforcing
KSU_ROOT_OK
[14:45:37] === ROOT PIPELINE SUCCESS ===
```
