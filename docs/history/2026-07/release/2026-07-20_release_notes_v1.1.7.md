# Yocto WSL Docker Environment v1.1.7

v1.1.7は、v1.1.6公開後のLevel 2A Live検証で判明した環境・検証運用上の問題を修正したメンテナンスReleaseです。

## 主な変更

- Validator ScopeをRepository-owned sourceへ限定し、Yocto生成物の`*.sh`誤検査を修正
- `qemu-default`と`l2a-systemd` Build Profileを分離し、systemd Live評価前提をpreflight
- Host Pythonをdeterministicに選択し、`pyenv`/PATHと`python3-yaml`のInterpreter mismatchを防止
- Version fingerprintでPackage/Git/Docker/Poky/Build Profileの世代差を可視化
- Evidence初期化をRUN_ID単位で共通化し、Host→Containerへ同一Runを引継ぎ

## v1.1.6からの更新

既存`docker/.env`は保護のため自動上書きされません。旧Image tagが残っている場合は次を実行してください。

```bash
FORCE_ENV_REGENERATE=1 ./setup.sh --skip-clone
```

その後、次でVersion/Environment identityを確認してください。

```bash
./scripts/version-fingerprint.sh
./scripts/status.sh
```

## Validation boundary

Package静的Validationとmocked regressionは実施済みです。Package生成環境にDocker daemon、BitBake runtime、QEMU、Raspberry Pi hardwareがない場合、それらのLive PASSは新規には主張しません。詳細は`VALIDATION_REPORT.md`を参照してください。
