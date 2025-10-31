#!/bin/bash

echo "========================================="
echo "LocalAI API Testing Suite"
echo "========================================="
echo ""

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Test 1: GPT
echo -e "${BLUE}[1/3] Testing Text Generation (GPT)...${NC}"
GPT_RESPONSE=$(curl -s http://localhost:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [{"role": "user", "content": "Say hi in one word"}],
    "temperature": 0.7
  }')

if echo "$GPT_RESPONSE" | grep -q "choices"; then
  echo -e "${GREEN}✓ GPT API Working${NC}"
  echo "$GPT_RESPONSE" | jq -r '.choices[0].message.content' | head -1
else
  echo -e "${RED}✗ GPT API Failed${NC}"
fi
echo ""

# Test 2: Embeddings
echo -e "${BLUE}[2/3] Testing Embeddings...${NC}"
EMB_RESPONSE=$(curl -s http://localhost:8080/v1/embeddings \
  -H "Content-Type: application/json" \
  -d '{
    "model": "text-embedding-ada-002",
    "input": "test embedding"
  }')

if echo "$EMB_RESPONSE" | grep -q "embedding"; then
  echo -e "${GREEN}✓ Embeddings API Working${NC}"
  DIMS=$(echo "$EMB_RESPONSE" | jq -r '.data[0].embedding | length')
  echo "  Vector dimensions: $DIMS"
else
  echo -e "${RED}✗ Embeddings API Failed${NC}"
fi
echo ""

# Test 3: Reranker
echo -e "${BLUE}[3/3] Testing Reranker...${NC}"
RERANK_RESPONSE=$(curl -s http://localhost:8080/v1/rerank \
  -H "Content-Type: application/json" \
  -d '{
    "model": "jina-reranker-v1-base-en",
    "query": "Organic skincare products for sensitive skin",
    "documents": [
      "Eco-friendly kitchenware for modern homes",
      "Natural organic skincare range for sensitive skin",
      "Tech gadgets for smart homes: 2024 edition",
      "Sensitive skin-friendly facial cleansers and toners",
      "Yoga mats made from recycled materials"
    ],
    "top_n": 3
  }')

if echo "$RERANK_RESPONSE" | grep -q "relevance_score"; then
  echo -e "${GREEN}✓ Reranker API Working${NC}"
  echo "$RERANK_RESPONSE" | jq -r '.results[] | "  [\(.index)] Score: \(.relevance_score | tonumber | . * 100 | round / 100) - \(.document.text)"'
else
  echo -e "${RED}✗ Reranker API Failed${NC}"
fi
echo ""

# Summary
echo "========================================="
echo -e "${GREEN}All Tests Completed!${NC}"
echo "========================================="
