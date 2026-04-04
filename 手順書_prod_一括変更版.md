# prod環境 GitHub レポジトリ移行手順書（一括変更版）

## 1. 文書情報

| 項目 | 内容 |
|------|------|
| 文書名 | prod環境 GitHub レポジトリ移行手順書（一括変更版） |
| 版数 | 1.0 |
| 作成日 | YYYY/MM/DD |
| 実行環境 | **AWS CloudShell** |

---

## 2. 作業概要

### 2.1 目的
prod環境のCodePipelineのソースステージを個人用GitHubリポジトリから組織用GitHubリポジトリへ変更する。

### 2.2 変更内容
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

| 時刻 | 作業内容 | 所要時間 |
|------|----------|----------|
| 09:00 | 作業開始・CloudShell起動・スクリプトアップロード | 30分 |
| 09:30 | 環境変数設定・パイプライン一覧取得 | 15分 |
| 09:45 | バックアップ取得・検証 | 60分 |
| 10:45 | 変更用JSON作成・差分確認 | 30分 |
| 11:15 | パイプライン一括更新 | 90分 |
| 12:45 | 設定確認 | 30分 |
| 13:15 | サンプリング実行テスト | 60分 |
| 14:15 | 結果サマリ作成・報告 | 15分 |

---

## 5. 詳細手順

---

### Step 0: CloudShell起動・スクリプトアップロード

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
| 2 | `get_pipeline_list.sh` | prod/ |
| 3 | `backup_pipelines.sh` | prod/ |
| 4 | `verify_backup.sh` | prod/ |
| 5 | `create_updated_json.sh` | prod/ |
| 6 | `verify_changes.sh` | prod/ |
| 7 | `execute_update.sh` | prod/ |
| 8 | `verify_settings.sh` | prod/ |
| 9 | `test_pipeline_execution.sh` | prod/ |
| 10 | `create_summary.sh` | prod/ |
| 11 | `rollback_setup.sh` | prod/rollback/ |
| 12 | `backup_current_state.sh` | prod/rollback/ |
| 13 | `execute_rollback.sh` | prod/rollback/ |
| 14 | `verify_rollback.sh` | prod/rollback/ |
| 15 | `test_rollback_pipeline.sh` | prod/rollback/ |

#### 5.0.4 スクリプト配置

```bash
# ディレクトリ構造を作成
mkdir -p ~/scripts/prod/rollback

# アップロードしたファイルを配置
mv ~/setup_prod.sh ~/scripts/prod/
mv ~/get_pipeline_list.sh ~/scripts/prod/
mv ~/backup_pipelines.sh ~/scripts/prod/
mv ~/verify_backup.sh ~/scripts/prod/
mv ~/create_updated_json.sh ~/scripts/prod/
mv ~/verify_changes.sh ~/scripts/prod/
mv ~/execute_update.sh ~/scripts/prod/
mv ~/verify_settings.sh ~/scripts/prod/
mv ~/test_pipeline_execution.sh ~/scripts/prod/
mv ~/create_summary.sh ~/scripts/prod/

# rollbackファイル
mv ~/rollback_setup.sh ~/scripts/prod/rollback/
mv ~/backup_current_state.sh ~/scripts/prod/rollback/
mv ~/execute_rollback.sh ~/scripts/prod/rollback/
mv ~/verify_rollback.sh ~/scripts/prod/rollback/
mv ~/test_rollback_pipeline.sh ~/scripts/prod/rollback/

# 実行権限付与
chmod +x ~/scripts/prod/*.sh
chmod +x ~/scripts/prod/rollback/*.sh

# 改行コード変換
for f in ~/scripts/prod/*.sh ~/scripts/prod/rollback/*.sh; do
    sed -i 's/\r$//' "$f"
done

# 確認
ls -la ~/scripts/prod/*.sh
ls -la ~/scripts/prod/rollback/*.sh
```

---

### Step 1: 環境変数の設定

```bash
source ~/scripts/prod/setup_prod.sh
```

**確認ポイント**:
- [ ] `NEW_CONNECTION_ARN` がprod環境の値であること
- [ ] `TARGET_ENV` が `prod` であること
- [ ] `WORK_DIR` が作成されていること

---

### Step 2: パイプライン一覧の取得

```bash
bash ~/scripts/prod/get_pipeline_list.sh
```

**確認ポイント**:
- [ ] 対象パイプライン数が想定通りであること

---

### Step 3: バックアップ取得・検証

```bash
bash ~/scripts/prod/backup_pipelines.sh
bash ~/scripts/prod/verify_backup.sh
```

**確認ポイント**:
- [ ] 全パイプラインのバックアップが「成功」であること
- [ ] バックアップ件数が一致すること

---

### Step 4: 変更用JSON作成・差分確認

```bash
bash ~/scripts/prod/create_updated_json.sh
bash ~/scripts/prod/verify_changes.sh
```

**確認ポイント**:
- [ ] 全パイプラインで ConnectionArn が新しい組織用ARNに変わっていること
- [ ] 全パイプラインで FullRepositoryId が `new-org-name/リポジトリ名` に変わっていること
- [ ] リポジトリ名部分は変更されていないこと

---

### Step 5: パイプライン一括更新

```bash
bash ~/scripts/prod/execute_update.sh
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

---

### Step 6: 設定確認

```bash
bash ~/scripts/prod/verify_settings.sh
```

**確認ポイント**:
- [ ] 全パイプラインで `ConnectionArn: OK` であること
- [ ] 全パイプラインで `FullRepositoryId: OK` であること

---

### Step 7: 実行テスト（サンプリング）

```bash
# ★ テスト対象パイプラインを事前に編集
vi ~/scripts/prod/test_pipeline_execution.sh

# テスト実行
bash ~/scripts/prod/test_pipeline_execution.sh
```

**確認ポイント**:
- [ ] 全テスト対象パイプラインが `Succeeded` になること

---

### Step 8: 作業完了

#### 5.8.1 結果サマリ作成

```bash
bash ~/scripts/prod/create_summary.sh
cat ${WORK_DIR}/logs_summary_${WORK_DATE}.md
```

#### 5.8.2 バックアップの保管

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

### 6.1 切り戻し実行

```bash
source ~/scripts/prod/rollback/rollback_setup.sh

bash ~/scripts/prod/rollback/backup_current_state.sh
bash ~/scripts/prod/rollback/execute_rollback.sh
bash ~/scripts/prod/rollback/verify_rollback.sh
```

### 6.2 切り戻し後の動作確認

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

### 7.2 作業完了後チェック
- [ ] 全パイプラインの変更成功
- [ ] 設定確認で全件OK
- [ ] サンプリングテスト成功
- [ ] 結果サマリ作成
- [ ] バックアップ保管（ダウンロードまたはS3）
- [ ] 関係者への作業完了連絡
- [ ] 関係者への報告

---

## 8. トラブルシューティング

stg環境の手順書（`移行手順書.md`）の「8. トラブルシューティング」を参照。

prod固有の注意点:
- 途中で失敗が発生した場合、失敗分のみ個別に再実行 or 切り戻しを判断する
- CloudShellセッションタイムアウト後は `source ~/scripts/prod/setup_prod.sh` で環境変数を再設定する

---

## 9. スクリプト実行フロー図

```
Step 0: CloudShell起動・スクリプトアップロード
    ↓
Step 1: source setup_prod.sh                    ... 環境変数設定
    ↓
Step 2: bash get_pipeline_list.sh               ... パイプライン一覧取得
    ↓
Step 3: bash backup_pipelines.sh                ... バックアップ
        bash verify_backup.sh                   ... バックアップ検証
    ↓
Step 4: bash create_updated_json.sh             ... 変更JSON作成
        bash verify_changes.sh                  ... 差分確認
    ↓
Step 5: bash execute_update.sh                  ... 更新実行
    ↓
Step 6: bash verify_settings.sh                 ... 設定確認
    ↓
Step 7: bash test_pipeline_execution.sh         ... サンプリングテスト
    ↓
Step 8: bash create_summary.sh                  ... サマリ作成
        バックアップ保管・ダウンロード
```

---

## 更新履歴

| 日付 | 版 | 更新内容 | 更新者 |
|------|-----|----------|--------|
| YYYY/MM/DD | 1.0 | 初版作成（一括変更版） | |
