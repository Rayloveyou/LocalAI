# LocalAI - Complete Setup Guide

> LocalAI server chạy hoàn toàn local trên macOS (CPU only) với 3 tính năng AI: GPT, Embeddings, và Reranker

---

## 📋 Tổng quan

### ✅ Tính năng đã cài đặt

| Tính năng | Model | Backend | Size | Performance |
|-----------|-------|---------|------|-------------|
| **Text Generation (GPT)** | TinyLlama 1.1B | llama-cpp | 638 MB | ~3-4s/response |
| **Embeddings** | all-MiniLM-L6-v2 | llama-cpp | 20 MB | <0.1s/request |
| **Reranker** | jina-reranker-v1-tiny | llama-cpp | 64 MB | ~0.1-0.5s |

**Tổng dung lượng**: ~722 MB | **Platform**: macOS CPU-only | **API**: OpenAI-compatible

---

## 🚀 Quick Start

### Cài đặt lần đầu (Tự động)

```bash
./setup-all.sh
```

Script này sẽ:
1. Kiểm tra Docker, curl, jq  
2. Start LocalAI container
3. Đợi models load
4. Chạy validation tests
5. Hiển thị kết quả

### Cài đặt thủ công

```bash
# 1. Start container
docker-compose up -d

# 2. Đợi container ready (~30s)
sleep 30

# 3. Test APIs
./test.sh
```

### Quản lý service

```bash
# Start
docker-compose up -d

# Stop
docker-compose down

# Restart
docker-compose restart

# View logs
docker-compose logs -f

# Check status
docker-compose ps
```

---

## 📖 Sử dụng APIs

Xem file README.md đầy đủ với đầy đủ examples, use cases, troubleshooting guide.

**Quick test:**
```bash
./test.sh
```

---

✅ **Setup hoàn tất! Đọc README.md để biết cách sử dụng chi tiết.**
