# prod環境 GitHub レポジトリ移行手順書

## 1. 文書情報

| 項目 | 内容 |
|------|------|
| 文書名 | prod環境 GitHub レポジトリ移行手順書 |
| 版数 | 1.0 |
| 作成日 | YYYY/MM/DD |
| 実行環境 | **AWS CloudShell** |

---

## 2. 作業概要

### 2.1 目的
prod環境のCodePipelineのソースステージを個人用GitHubリポジトリから組織用GitHubリポジトリへ変更する。

### 2.2 作業戦略
**2段階に分けて実施する**:

| Phase | 内容 | 対象 | 目的 |
|-------|------|------|------|
| Phase 1: 事前検証 | 除外対象パイプライン3本を先行変更 | prod-s3-event-* の3本 | prod環境での接続・動作確認 |
| Phase 2: 一括変更 | 残り全パイプラインを一括変更 | Phase 1以外の全パイプライン | 本番移行 |

### 2.3 事前検証対象パイプライン（Phase 1）
- prod-s3-event-service-a-website-pipeline
- prod-s3-event-service-b-website-pipeline
- prod-s3-event-service-c-website-pipeline

### 2.4 変更内容
| パラメータ | 変更前 | 変更後 |
|-----------|--------|--------|
| ConnectionArn | 個人用接続ARN | 組織用接続ARN |
| FullRepositoryId | old-account-name/repo | new-org-name/repo |

---

## 3. 前提条件

### 3.1 事前完了事項
- [ ] stg環境での移行・検証完了
- [ ] prod環境の組織用CodeStar Connectionの作成・承認確認
- [ ] prod環境のパイプラインにアタッチされているロールに新規接続権限があること
- [ ] `setup_prod.sh` の `NEW_CONNECTION_ARN` をprod環境の値に設定済み

### 3.2 作業環境
- AWS CloudShell（ap-northeast-1）
- prodアカウントのマネジメントコンソールにログインした状態で起動

---

## 4. スケジュール

### 4.1 Phase 1: 事前検証（Day 1 午前）

| 時刻 | 作業内容 | 所要時間 |
|------|----------|----------|
| 09:00 | 作業開始・CloudShell起動・スクリプトアップロード | 30分 |
| 09:30 | 環境変数設定・パイプライン一覧取得 | 15分 |
| 09:45 | バックアップ取得・検証 | 15分 |
| 10:00 | 変更用JSON作成・差分確認 | 15分 |
| 10:15 | パイプライン更新実行 | 15分 |
| 10:30 | 設定確認・実行テスト（3本全件） | 60分 |
| 11:30 | 事前検証結果確認・Phase 2実施判断 | 30分 |

### 4.2 Phase 2: 一括変更（Day 1 午後 または Day 2）

| 時刻 | 作業内容 | 所要時間 |
|------|----------|----------|
| 13:00 | パイプライン一覧取得 | 15分 |
| 13:15 | バックアップ取得・検証 | 60分 |
| 14:15 | 変更用JSON作成・差分確認 | 30分 |
| 14:45 | パイプライン一括更新 | 90分 |
| 16:15 | 設定確認 | 30分 |
| 16:45 | サンプリング実行テスト | 60分 |
| 17:45 | 結果サマリ作成・報告 | 15分 |

---

## 5. 詳細手順

---

### Phase 0: CloudShell起動・スクリプトアップロード

#### 5.0.1 CloudShellの起動

1. **prodアカウント**のAWSマネジメントコンソールにログインする
2. リージョン **「アジアパシフィック（東京） ap-northeast-1」** を選択する
3. **`>_` アイコン**をクリックしてCloudShellを起動する

#### 5.0.2 CloudShell環境の確認

```bash
aws configure get region
aws sts get-caller-identity
jq --version
df -h $HOME
```

**確認ポイント**:
- [ ] リージョンが `ap-northeast-1` であること
- [ ] prodアカウントのIAMユーザー/ロールであること

#### 5.0.3 スクリプトファイルのアップロード

※アップロード前に `setup_prod.sh` の `NEW_CONNECTION_ARN` がprod環境の値であることを確認する。

以下のファイルをCloudShellにアップロードします。

| No | ファイル | フォルダ |
|----|---------|---------|
| 1 | `setup_prod.sh` | prod/ |
| 2 | `get_preverify_list.sh` | prod/01_preverify/ |
| 3 | `backup_pipelines.sh` | prod/01_preverify/ |
| 4 | `verify_backup.sh` | prod/01_preverify/ |
| 5 | `create_updated_json.sh` | prod/01_preverify/ |
| 6 | `verify_changes.sh` | prod/01_preverify/ |
| 7 | `execute_update.sh` | prod/01_preverify/ |
| 8 | `verify_settings.sh` | prod/01_preverify/ |
| 9 | `test_pipeline_execution.sh` | prod/01_preverify/ |
| 10 | `get_pipeline_list.sh` | prod/02_bulk_change/ |　OK
| 11 | `backup_pipelines.sh` | prod/02_bulk_change/ |　OK
| 12 | `verify_backup.sh` | prod/02_bulk_change/ |　OK
| 13 | `create_updated_json.sh` | prod/02_bulk_change/ |　OK
| 14 | `verify_changes.sh` | prod/02_bulk_change/ |　OK
| 15 | `execute_update.sh` | prod/02_bulk_change/ |　OK
| 16 | `verify_settings.sh` | prod/02_bulk_change/ |　OK
| 17 | `test_pipeline_execution.sh` | prod/02_bulk_change/ |　OK
| 18 | `create_summary.sh` | prod/02_bulk_change/ |　OK
| 19 | `rollback_setup.sh` | prod/rollback/ |　OK
| 20 | `backup_current_state.sh` | prod/rollback/ |　OK
| 21 | `execute_rollback.sh` | prod/rollback/ |　OK
| 22 | `verify_rollback.sh` | prod/rollback/ |　OK
| 23 | `test_rollback_pipeline.sh` | prod/rollback/ |　

#### 5.0.4 スクリプト配置

```bash
# ディレクトリ構造を作成
mkdir -p ~/scripts/prod/{01_preverify,02_bulk_change,rollback}

# アップロードしたファイルを配置
mv ~/setup_prod.sh ~/scripts/prod/
mv ~/get_preverify_list.sh ~/scripts/prod/01_preverify/
mv ~/backup_pipelines.sh ~/scripts/prod/01_preverify/  # 同名ファイルがあるため1フェーズずつ
mv ~/verify_backup.sh ~/scripts/prod/01_preverify/
mv ~/create_updated_json.sh ~/scripts/prod/01_preverify/
mv ~/verify_changes.sh ~/scripts/prod/01_preverify/
mv ~/execute_update.sh ~/scripts/prod/01_preverify/
mv ~/verify_settings.sh ~/scripts/prod/01_preverify/
mv ~/test_pipeline_execution.sh ~/scripts/prod/01_preverify/

# ★ 02_bulk_changeのファイルをアップロードしてから以下を実行
mv ~/get_pipeline_list.sh ~/scripts/prod/02_bulk_change/
mv ~/backup_pipelines.sh ~/scripts/prod/02_bulk_change/
mv ~/verify_backup.sh ~/scripts/prod/02_bulk_change/
mv ~/create_updated_json.sh ~/scripts/prod/02_bulk_change/
mv ~/verify_changes.sh ~/scripts/prod/02_bulk_change/
mv ~/execute_update.sh ~/scripts/prod/02_bulk_change/
mv ~/verify_settings.sh ~/scripts/prod/02_bulk_change/
mv ~/test_pipeline_execution.sh ~/scripts/prod/02_bulk_change/
mv ~/create_summary.sh ~/scripts/prod/02_bulk_change/

# rollbackファイル
mv ~/rollback_setup.sh ~/scripts/prod/rollback/
mv ~/backup_current_state.sh ~/scripts/prod/rollback/
mv ~/execute_rollback.sh ~/scripts/prod/rollback/
mv ~/verify_rollback.sh ~/scripts/prod/rollback/
mv ~/test_rollback_pipeline.sh ~/scripts/prod/rollback/

# 実行権限付与
chmod +x ~/scripts/prod/*.sh
chmod +x ~/scripts/prod/01_preverify/*.sh
chmod +x ~/scripts/prod/02_bulk_change/*.sh
chmod +x ~/scripts/prod/rollback/*.sh

# 改行コード変換
for f in ~/scripts/prod/*.sh ~/scripts/prod/01_preverify/*.sh ~/scripts/prod/02_bulk_change/*.sh ~/scripts/prod/rollback/*.sh; do
    sed -i 's/\r$//' "$f"
done

# 確認
ls -la ~/scripts/prod/*.sh
ls -la ~/scripts/prod/01_preverify/*.sh
ls -la ~/scripts/prod/02_bulk_change/*.sh
ls -la ~/scripts/prod/rollback/*.sh
```

> **注意**: CloudShellでは同名ファイルのアップロードで上書きされるため、
> 01_preverifyのファイルを全てアップロード・移動した後に、02_bulk_changeのファイルをアップロード・移動してください。

---

### Phase 1: 事前検証（除外対象パイプライン3本）

#### 5.1.1 環境変数の設定

```bash
source ~/scripts/prod/setup_prod.sh
```

**確認ポイント**:
- [ ] `NEW_CONNECTION_ARN` がprod環境の値であること
- [ ] `TARGET_ENV` が `prod` であること
- [ ] `WORK_DIR` に `preverify/` と `bulk/` が作成されていること

#### 5.1.2 事前検証用パイプライン一覧の取得

```bash
bash ~/scripts/prod/01_preverify/get_preverify_list.sh
```

**確認ポイント**:
- [ ] 3本全てが「OK」（存在確認OK）であること
- [ ] `pipeline_list_preverify.txt` に3件記録されていること

#### 5.1.3 バックアップ取得・検証

```bash
bash ~/scripts/prod/01_preverify/backup_pipelines.sh
bash ~/scripts/prod/01_preverify/verify_backup.sh
```

**確認ポイント**:
- [ ] 3本全て「成功」であること
- [ ] 「OK: バックアップ件数一致 (3件)」と表示されること

#### 5.1.4 変更用JSON作成・差分確認

```bash
bash ~/scripts/prod/01_preverify/create_updated_json.sh
bash ~/scripts/prod/01_preverify/verify_changes.sh
```

**確認ポイント**:
- [ ] 3本全てでConnectionArnが新しい組織用ARNに変わっていること
- [ ] 3本全てでFullRepositoryIdが `new-org-name/リポジトリ名` に変わっていること
- [ ] リポジトリ名部分は変更されていないこと

#### 5.1.5 パイプライン更新実行

```bash
bash ~/scripts/prod/01_preverify/execute_update.sh
```

**確認ポイント**:
- [ ] 成功: 3件 / 失敗: 0件 であること

#### 5.1.6 設定確認

```bash
bash ~/scripts/prod/01_preverify/verify_settings.sh
```

**確認ポイント**:
- [ ] 3本全てで `ConnectionArn: OK` であること
- [ ] 3本全てで `FullRepositoryId: OK` であること

#### 5.1.7 実行テスト（3本全件）

```bash
bash ~/scripts/prod/01_preverify/test_pipeline_execution.sh
```

**確認ポイント**:
- [ ] 3本全てが `Succeeded` になること
- [ ] `Failed` の場合は詳細を調査

#### 5.1.8 Phase 1 完了判断

| 判断基準 | 結果 |
|---------|------|
| 3本全ての設定変更成功 | OK / NG |
| 3本全ての実行テスト成功 | OK / NG |
| **Phase 2 実施判断** | **実施する / 中断する** |

> **全てOKの場合のみ Phase 2 に進む**。NGがある場合は原因調査し、必要に応じて切り戻しを実施する。

---

### Phase 2: 一括変更（残り全パイプライン）

> **前提**: Phase 1 が全て成功していること

#### 5.2.1 パイプライン一覧の取得

```bash
bash ~/scripts/prod/02_bulk_change/get_pipeline_list.sh
```

**確認ポイント**:
- [ ] 除外対象3本が一覧に含まれていないこと
- [ ] 対象パイプライン数が想定通りであること（全体数 - 3本）

#### 5.2.2 バックアップ取得・検証

```bash
bash ~/scripts/prod/02_bulk_change/backup_pipelines.sh
bash ~/scripts/prod/02_bulk_change/verify_backup.sh
```

**確認ポイント**:
- [ ] 全パイプラインのバックアップが「成功」であること
- [ ] バックアップ件数が一致すること

#### 5.2.3 変更用JSON作成・差分確認

```bash
bash ~/scripts/prod/02_bulk_change/create_updated_json.sh
bash ~/scripts/prod/02_bulk_change/verify_changes.sh
```

**確認ポイント**:
- [ ] 全パイプラインで ConnectionArn が新しい組織用ARNに変わっていること
- [ ] 全パイプラインで FullRepositoryId が `new-org-name/リポジトリ名` に変わっていること
- [ ] リポジトリ名部分は変更されていないこと

#### 5.2.4 パイプライン一括更新

```bash
bash ~/scripts/prod/02_bulk_change/execute_update.sh
```

**確認ポイント**:
- [ ] 成功件数が対象パイプライン数と一致すること
- [ ] 失敗が0件であること
- [ ] 失敗がある場合はログを確認

```bash
# 失敗がある場合
grep FAILED ${WORK_DIR}/bulk/logs/result_${WORK_DATE}.csv
cat ${WORK_DIR}/bulk/logs/execute_${WORK_DATE}.log
```

#### 5.2.5 設定確認

```bash
bash ~/scripts/prod/02_bulk_change/verify_settings.sh
```

**確認ポイント**:
- [ ] 全パイプラインで `ConnectionArn: OK` であること
- [ ] 全パイプラインで `FullRepositoryId: OK` であること

#### 5.2.6 実行テスト（サンプリング）

```bash
# ★ テスト対象パイプラインを事前に編集
vi ~/scripts/prod/02_bulk_change/test_pipeline_execution.sh

# テスト実行
bash ~/scripts/prod/02_bulk_change/test_pipeline_execution.sh
```

**確認ポイント**:
- [ ] 全テスト対象パイプラインが `Succeeded` になること

---

### Phase 3: 作業完了

#### 5.3.1 結果サマリ作成

```bash
bash ~/scripts/prod/02_bulk_change/create_summary.sh
cat ${WORK_DIR}/logs_summary_${WORK_DATE}.md
```

#### 5.3.2 バックアップの保管

```bash
# 作業ディレクトリ全体を圧縮
tar -czvf ~/pipeline_backup_prod_${WORK_DATE}.tar.gz -C ~/pipeline-migration/ prod_${WORK_DATE}/

ls -lh ~/pipeline_backup_prod_${WORK_DATE}.tar.gz
```

Actions > Download file でダウンロード:
```
/home/cloudshell-user/pipeline_backup_prod_YYYYMMDD.tar.gz
```

---

## 6. 切り戻し手順

### 6.1 Phase 1（事前検証）の切り戻し

```bash
# rollback_setup.sh の ROLLBACK_PHASE を "preverify" に設定してから実行
source ~/scripts/prod/rollback/rollback_setup.sh

bash ~/scripts/prod/rollback/backup_current_state.sh
bash ~/scripts/prod/rollback/execute_rollback.sh
bash ~/scripts/prod/rollback/verify_rollback.sh
```

### 6.2 Phase 2（一括変更）の切り戻し

```bash
# rollback_setup.sh の ROLLBACK_PHASE を "bulk" に設定してから実行
source ~/scripts/prod/rollback/rollback_setup.sh

bash ~/scripts/prod/rollback/backup_current_state.sh
bash ~/scripts/prod/rollback/execute_rollback.sh
bash ~/scripts/prod/rollback/verify_rollback.sh
```

### 6.3 切り戻し後の動作確認

```bash
# test_rollback_pipeline.sh のTEST_PIPELINESを編集してから実行
bash ~/scripts/prod/rollback/test_rollback_pipeline.sh
```

---

## 7. 確認チェックリスト

### 7.1 作業前チェック
- [ ] stg環境移行完了・問題なし確認
- [ ] prodアカウントのCodeStar Connection承認確認
- [ ] パイプラインのロールに新規接続権限があること
- [ ] `setup_prod.sh` の `NEW_CONNECTION_ARN` 設定済み
- [ ] 関係者への作業開始連絡

### 7.2 Phase 1 完了チェック
- [ ] 3本の設定変更成功
- [ ] 3本の実行テスト成功
- [ ] Phase 2 実施のGo/No-Go判断

### 7.3 Phase 2 完了チェック
- [ ] 全パイプラインの変更成功
- [ ] 設定確認で全件OK
- [ ] サンプリングテスト成功

### 7.4 作業完了後チェック
- [ ] 結果サマリ作成
- [ ] バックアップ保管（ダウンロードまたはS3）
- [ ] 関係者への作業完了連絡
- [ ] 関係者への報告

---

## 8. トラブルシューティング

stg環境の手順書（`移行手順書.md`）の「8. トラブルシューティング」を参照。

prod固有の注意点:
- Phase 1で問題が発生した場合、Phase 2には進まず原因調査を行う
- Phase 2の途中で失敗が発生した場合、失敗分のみ個別に再実行 or 切り戻しを判断する
- CloudShellセッションタイムアウト後は `source ~/scripts/prod/setup_prod.sh` で環境変数を再設定する

---

## 9. スクリプト実行フロー図

```
Phase 0: CloudShell起動・スクリプトアップロード
    ↓
Phase 1: 事前検証（除外対象3本）
    ├── source setup_prod.sh                            ... 環境変数設定
    ├── bash 01_preverify/get_preverify_list.sh         ... 除外3本のリスト作成
    ├── bash 01_preverify/backup_pipelines.sh           ... バックアップ
    ├── bash 01_preverify/verify_backup.sh              ... バックアップ検証
    ├── bash 01_preverify/create_updated_json.sh        ... 変更JSON作成
    ├── bash 01_preverify/verify_changes.sh             ... 差分確認
    ├── bash 01_preverify/execute_update.sh             ... 更新実行
    ├── bash 01_preverify/verify_settings.sh            ... 設定確認
    └── bash 01_preverify/test_pipeline_execution.sh    ... 実行テスト（3本全件）
    │
    ├── 全件OK → Phase 2へ
    └── NG発見 → 原因調査 / 切り戻し
    │
Phase 2: 一括変更（残り全パイプライン）
    ├── bash 02_bulk_change/get_pipeline_list.sh         ... 残りパイプラインのリスト作成
    ├── bash 02_bulk_change/backup_pipelines.sh          ... バックアップ
    ├── bash 02_bulk_change/verify_backup.sh             ... バックアップ検証
    ├── bash 02_bulk_change/create_updated_json.sh       ... 変更JSON作成
    ├── bash 02_bulk_change/verify_changes.sh            ... 差分確認
    ├── bash 02_bulk_change/execute_update.sh            ... 更新実行
    ├── bash 02_bulk_change/verify_settings.sh           ... 設定確認
    └── bash 02_bulk_change/test_pipeline_execution.sh   ... サンプリングテスト
    │
Phase 3: 作業完了
    ├── bash 02_bulk_change/create_summary.sh            ... サマリ作成
    └── バックアップ保管・ダウンロード
```

---

## 更新履歴

| 日付 | 版 | 更新内容 | 更新者 |
|------|-----|----------|--------|
| YYYY/MM/DD | 1.0 | 初版作成（2段階移行方式） | |
