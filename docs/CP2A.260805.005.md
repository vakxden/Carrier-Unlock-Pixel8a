# CP2A.260805.005 (`akita`)

## Build Assets

- `builds/CP2A.260805.005/root.sh` — build-specific Stage 1 + Stage 2 script (migrated from original `scripts/get_root.sh` with updated build paths)
- `builds/CP2A.260805.005/akita-CP2A.260805.005.ksym.tsv` — kernel symbols for `CP2A.260805.005`
- `builds/CP2A.260805.005/exploit/akita-CP2A.260805.005.so` — extracted from Root-My-Pixel (`assets/exploits/akita-CP2A.260805.005.so`)
- `builds/CP2A.260805.005/exploit/exploit-helper` — taken from Root-My-Pixel-Pixel6a (`binaries/cve-2026-43499-root`)

## Notes & Logs

Example successful root log:

```bash
$ ./scripts/get_root.sh
[20:11:12] Rebooting smartphone...
[20:11:18] Device is down, waiting for boot...
[20:11:32] Reboot completed.
[20:11:32] Waiting 5s for the UI to settle...
[20:11:37] Done.
[20:11:37] Pushing exploit and helper to the device...
[push akita-CP2A.260805.005.so] rc=0 ./builds/CP2A.260805.005/exploit/akita-CP2A.260805.005.so: 1 file pushed, 0 skipped.
[push exploit-helper] rc=0 ./builds/CP2A.260805.005/exploit/exploit-helper: 1 file pushed, 0 skipped.
[20:11:37] Waiting for the 'constructor returned' pattern in exploit log...
adb shell ended rc=0 out= err=
[20:13:36] App constructor returned.
[20:13:36] Waiting for the exploit to finish...
[20:13:36] Exploit finished. Post-run steps...
/data/local/tmp/exploit.log: 1 file pulled, 0 skipped.
[20:13:36] Verified root: uid=0(root) gid=0(root) groups=0(root),1004(input),1007(log),1011(adb),1015(sdcard_rw),1028(sdcard_r),1078(ext_data_rw),1079(ext_obb_rw),3001(net_bt_admin),3002(net_bt),3003(inet),3006(net_bw_stats),3009(readproc),3011(uhid),3012(readtracefs) context=u:r:kernel:s0
Permissive
[20:13:36] The slide from exploit log: 0000001109200000
[20:13:36] Patching the kernel module...
patched=209 missing=0
[20:13:45] The kernel module has been patched.
[20:13:45] Pushing patched module...
[20:13:45] Pushing ksud-pixel...
[20:13:46] Executing <insmod allow_shell=1> command...
[20:13:46] The <insmod allow_shell=1> command output: rc=0
[20:13:48] Verifying the <kernelsu> module on the device: kernelsu 319488 0 - Live 0x0000000000000000 (O)
[20:13:48] Executing <ksud-pixel su> command...
[20:13:48] The <ksud-pixel su> output: uid=0(root) gid=0(root) groups=0(root) context=u:r:ksu:s0
Enforcing
KSU_ROOT_OK
[20:13:48] === ROOT PIPELINE SUCCESS ===
```
