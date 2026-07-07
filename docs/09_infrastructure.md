# 要件定義書　タスク管理アプリ（Trello風）
# ⑧ インフラ構成

---

## 概要

個人利用・学校の課題としての利用を前提とし、AWSの無料枠に収まる範囲でシンプルなインフラ構成とした。認証機能やチーム利用は想定せず、複雑なCI/CDやコンテナレジストリ、HTTPS化などは行っていない。

インフラはTerraformでコード管理し、アプリ本体（フロントエンド・バックエンド）はDockerコンテナとしてEC2上で稼働させる構成とした。

## 全体構成図

```mermaid
flowchart LR
    User[自分のPC<br/>ブラウザ]

    subgraph AWS[AWS]
        subgraph EC2[EC2インスタンス]
            Nginx[nginxコンテナ<br/>フロントエンド配信 + APIリバースプロキシ]
            Backend[バックエンドコンテナ<br/>Spring Boot]
            Nginx -->|/api/へのリクエスト| Backend
        end
        RDS[(RDS<br/>PostgreSQL)]
    end

    User -->|HTTP 80番| Nginx
    Backend -->|5432番| RDS
```

## セキュリティ方針

- EC2: SSH（22番）・HTTP（80番）とも、自分のグローバルIPからのみアクセスを許可する。インターネット全体には公開しない
- RDS: パブリックアクセス不可に設定し、EC2のセキュリティグループからの通信のみ許可する（自分のPCから直接RDSへは接続できない）
- DB認証情報等の機密情報はコードに直書きせず、Git管理外のファイル（`tfvars`や`.env`）で管理する

## ディレクトリ構成（インフラ関連）

```
Tasukumanejimento/
├── infra/
│   ├── terraform/            # AWSインフラのコード管理（EC2・RDS・セキュリティグループ等）
│   │   ├── main.tf           # プロバイダ設定
│   │   ├── variables.tf      # 変数定義（リージョン・インスタンスタイプ・DB認証情報等）
│   │   ├── ec2.tf            # EC2・セキュリティグループ・キーペア・Elastic IP
│   │   ├── rds.tf            # RDS・DBサブネットグループ・セキュリティグループ
│   │   ├── outputs.tf        # 作成結果の出力（パブリックIP・RDSエンドポイント等）
│   │   └── terraform.tfvars.example  # 変数のサンプル（実値はGit管理外）
│   └── docker/                # アプリのデプロイ用構成（EC2上で使用）
│       ├── docker-compose.prod.yml  # backend・nginxコンテナの定義
│       ├── nginx.prod.conf          # 本番用nginx設定（backendコンテナ名で接続）
│       └── .env.example             # DB接続用環境変数のサンプル
└── backend/
    └── Dockerfile             # バックエンドのコンテナ化定義
```

具体的なTerraformコードの内容は [infra/terraform/](../infra/terraform/) を、デプロイ用Docker構成は [infra/docker/](../infra/docker/) を直接参照する。

## インフラ構成の要点

| 項目 | 内容 |
|---|---|
| クラウド | AWS（無料枠の範囲内で構成） |
| ネットワーク | デフォルトVPCを利用（新規VPCは作成しない） |
| コンピューティング | EC2 1台（無料枠対象インスタンスクラス） |
| データベース | RDS（PostgreSQL、無料枠対象インスタンスクラス、パブリックアクセス不可） |
| アプリの実行方式 | Docker Compose（backend・nginxの2コンテナ、共通のDockerネットワークで接続） |
| インフラ管理 | Terraform（IaC）でコード管理し、GitHubフローでレビューする運用 |

## デプロイの流れ（概要）

1. ローカルPCでフロントエンド（React）・バックエンド（Spring Boot）をそれぞれビルドする
2. バックエンドはDockerイメージ化し、フロントエンドはビルド成果物（静的ファイル）としてEC2へ転送する
3. EC2上でDocker Composeにより、nginxコンテナ（フロントエンド配信・APIプロキシ）とbackendコンテナを起動する
4. backendコンテナはRDSに接続し、アプリとして動作する

コンテナレジストリは使用せず、ビルド済みの成果物を直接EC2へ転送する簡易的な方法を採用している（個人利用の学習用途のため）。
