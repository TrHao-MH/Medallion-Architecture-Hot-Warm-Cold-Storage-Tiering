# Medallion Architecture & Hot–Warm–Cold Storage Tiering (On-Premise Docker)

Dự án triển khai mô hình **Kiến trúc Medallion (Bronze → Silver → Gold)** kết hợp **Phân tầng lưu trữ 3 tầng Nóng – Ấm – Lạnh (Hot – Warm – Cold)** trên máy chủ tại chỗ (On-Premise) bằng **Docker Compose**, **ClickHouse** và **SeaweedFS (S3 Object Storage)**.

## 1. Kiến trúc hệ thống
- **`clickhouse-onprem`**: Nút phân tích OLAP hướng cột vận hành 3 database `bronze`, `silver`, `gold`; quản lý đĩa cục bộ tầng **Hot** (`hot_disk`), **Warm** (`warm_disk`) và tự động luân chuyển dữ liệu cũ sang tầng **Cold** qua luật `TTL`.
- **`seaweedfs-cold`**: Máy chủ lưu trữ đối tượng chuẩn S3 độc lập đảm nhiệm **Tầng Lạnh** (`cold_s3_disk`).
- **`seaweedfs-init`**: Container khởi tạo tự động tạo bucket `clickhouse-cold` trước khi ClickHouse khởi động.

## 2. Docker Hub Images
- ClickHouse (đã tích hợp `storage_policy.xml` và kịch bản khởi tạo Medallion): `https://hub.docker.com/r/TEN_DOCKERHUB/medallion-clickhouse`
- SeaweedFS S3 Cold Tier (đã tích hợp `s3.json`): `https://hub.docker.com/r/TEN_DOCKERHUB/medallion-seaweedfs`

## 3. Hướng dẫn chạy nhanh (1 lệnh)

```bash
git clone https://github.com/TrHao-MH/Medallion-Architecture-Hot-Warm-Cold-Storage-Tiering.git
cd Medallion-Architecture-Hot-Warm-Cold-Storage-Tiering
docker compose up -d