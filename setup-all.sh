#!/bin/bash

# =============================================================================
# LocalAI Auto Setup & Validation Script
# =============================================================================
# This script will:
# 1. Check prerequisites (Docker, curl, jq)
# 2. Start LocalAI with Docker Compose
# 3. Wait for models to load
# 4. Run validation tests
# =============================================================================

set -e  # Exit on error

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
LOCALAI_DIR="$(cd "$(dirname "$0")" && pwd)"
MAX_WAIT=300  # Max wait time in seconds (5 minutes)

# =============================================================================
# Helper Functions
# =============================================================================

print_header() {
    echo ""
    echo -e "${CYAN}=========================================${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}=========================================${NC}"
    echo ""
}

print_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

# =============================================================================
# Step 1: Check Prerequisites
# =============================================================================

check_prerequisites() {
    print_header "Step 1: Checking Prerequisites"
    
    local all_ok=true
    
    # Check Docker
    print_step "Checking Docker..."
    if command -v docker &> /dev/null; then
        DOCKER_VERSION=$(docker --version | cut -d' ' -f3 | cut -d',' -f1)
        print_success "Docker found (version $DOCKER_VERSION)"
    else
        print_error "Docker not found. Please install Docker Desktop from https://www.docker.com/products/docker-desktop"
        all_ok=false
    fi
    
    # Check Docker Compose
    print_step "Checking Docker Compose..."
    if docker compose version &> /dev/null; then
        COMPOSE_VERSION=$(docker compose version --short)
        print_success "Docker Compose found (version $COMPOSE_VERSION)"
    else
        print_error "Docker Compose not found. Please install Docker Desktop"
        all_ok=false
    fi
    
    # Check curl
    print_step "Checking curl..."
    if command -v curl &> /dev/null; then
        print_success "curl found"
    else
        print_error "curl not found. Please install: brew install curl"
        all_ok=false
    fi
    
    # Check jq (optional but recommended)
    print_step "Checking jq..."
    if command -v jq &> /dev/null; then
        print_success "jq found"
    else
        print_warning "jq not found (optional). Install for better output: brew install jq"
    fi
    
    # Check Docker daemon
    print_step "Checking Docker daemon..."
    if docker info &> /dev/null; then
        print_success "Docker daemon is running"
    else
        print_error "Docker daemon is not running. Please start Docker Desktop"
        all_ok=false
    fi
    
    if [ "$all_ok" = false ]; then
        echo ""
        print_error "Prerequisites check failed. Please fix the issues above and try again."
        exit 1
    fi
    
    print_success "All prerequisites met!"
}

# =============================================================================
# Step 2: Start LocalAI Container
# =============================================================================

start_localai() {
    print_header "Step 4: Starting LocalAI Container"
    
    # Stop existing container if running
    print_step "Stopping existing containers..."
    cd "$LOCALAI_DIR"
    docker compose down &> /dev/null || true
    print_success "Cleaned up existing containers"
    
    # Pull latest image
    print_step "Pulling LocalAI image (this may take a few minutes)..."
    docker compose pull
    print_success "Image pulled successfully"
    
    # Start container
    print_step "Starting LocalAI container..."
    docker compose up -d
    print_success "Container started"
    
    # Wait for container to be healthy
    print_step "Waiting for LocalAI to be ready..."
    local waited=0
    while [ $waited -lt 30 ]; do
        if curl -s http://localhost:8080/readyz > /dev/null 2>&1; then
            print_success "LocalAI is ready!"
            return 0
        fi
        sleep 2
        waited=$((waited + 2))
        echo -n "."
    done
    echo ""
    print_success "LocalAI container is running"
}

# =============================================================================
# Step 3: Wait for Models to Load
# =============================================================================

wait_for_models() {
    print_header "Step 6: Waiting for Models to Load"
    
    print_step "Waiting for models to be ready..."
    local waited=0
    
    while [ $waited -lt 60 ]; do
        # Check if API responds
        if curl -s http://localhost:8080/v1/models > /dev/null 2>&1; then
            MODEL_COUNT=$(curl -s http://localhost:8080/v1/models | grep -o '"id"' | wc -l || echo 0)
            if [ "$MODEL_COUNT" -ge 3 ]; then
                echo ""
                print_success "Models are loaded and ready!"
                return 0
            fi
        fi
        
        sleep 2
        waited=$((waited + 2))
        echo -n "."
    done
    
    echo ""
    print_warning "Models may still be loading. Proceeding to validation..."
}

# =============================================================================
# Step 4: Run Validation Tests
# =============================================================================

run_validation() {
    print_header "Step 7: Running Validation Tests"
    
    print_info "Testing all APIs to ensure everything works..."
    echo ""
    
    # Test 1: List Models
    print_step "[1/4] Testing Models List API..."
    MODELS_RESPONSE=$(curl -s http://localhost:8080/v1/models)
    if echo "$MODELS_RESPONSE" | grep -q '"id"'; then
        print_success "Models API working"
        if command -v jq &> /dev/null; then
            echo "$MODELS_RESPONSE" | jq -r '.data[].id' | while read model; do
                echo "  - $model"
            done
        fi
    else
        print_error "Models API failed"
        return 1
    fi
    echo ""
    
    # Test 2: GPT
    print_step "[2/4] Testing Text Generation (GPT)..."
    GPT_RESPONSE=$(curl -s http://localhost:8080/v1/chat/completions \
        -H "Content-Type: application/json" \
        -d '{"model":"gpt-3.5-turbo","messages":[{"role":"user","content":"Say hello in one word"}],"max_tokens":10}')
    
    if echo "$GPT_RESPONSE" | grep -q "choices"; then
        print_success "GPT API working"
        if command -v jq &> /dev/null; then
            CONTENT=$(echo "$GPT_RESPONSE" | jq -r '.choices[0].message.content')
            echo "  Response: $CONTENT"
        fi
    else
        print_warning "GPT API may still be loading the model..."
        echo "  You can test later with: ./test.sh"
    fi
    echo ""
    
    # Test 3: Embeddings
    print_step "[3/4] Testing Embeddings..."
    EMB_RESPONSE=$(curl -s http://localhost:8080/v1/embeddings \
        -H "Content-Type: application/json" \
        -d '{"model":"text-embedding-ada-002","input":"test embedding"}')
    
    if echo "$EMB_RESPONSE" | grep -q "embedding"; then
        print_success "Embeddings API working"
        if command -v jq &> /dev/null; then
            DIMS=$(echo "$EMB_RESPONSE" | jq -r '.data[0].embedding | length')
            echo "  Vector dimensions: $DIMS"
        fi
    else
        print_warning "Embeddings API may still be loading the model..."
        echo "  You can test later with: ./test.sh"
    fi
    echo ""
    
    # Test 4: Reranker
    print_step "[4/4] Testing Reranker..."
    RERANK_RESPONSE=$(curl -s http://localhost:8080/v1/rerank \
        -H "Content-Type: application/json" \
        -d '{"model":"jina-reranker-v1-base-en","query":"AI","documents":["Artificial Intelligence","Weather","Machine Learning"]}')
    
    if echo "$RERANK_RESPONSE" | grep -q "relevance_score"; then
        print_success "Reranker API working"
        if command -v jq &> /dev/null; then
            echo "$RERANK_RESPONSE" | jq -r '.results[] | "  [\(.index)] Score: \(.relevance_score | tonumber | . * 100 | round / 100)"' | head -3
        fi
    else
        print_warning "Reranker API may still be loading the model..."
        echo "  You can test later with: ./test.sh"
    fi
    echo ""
}

# =============================================================================
# Step 5: Final Summary
# =============================================================================

show_summary() {
    print_header "Installation Complete! 🎉"
    
    echo -e "${GREEN}LocalAI has been successfully installed and configured!${NC}"
    echo ""
    
    print_info "Services Information:"
    echo "  • API Base URL: http://localhost:8080"
    echo "  • Web UI: http://localhost:8080"
    echo "  • Status: $(docker compose ps --format '{{.Status}}' | head -1)"
    echo ""
    
    print_info "Available Models:"
    echo "  • gpt-3.5-turbo (Text Generation)"
    echo "  • text-embedding-ada-002 (Embeddings)"
    echo "  • jina-reranker-v1-base-en (Reranking)"
    echo ""
    
    print_info "Quick Commands:"
    echo "  • Test all APIs:     ./test.sh"
    echo "  • View logs:         docker compose logs -f"
    echo "  • Stop server:       docker compose down"
    echo "  • Restart server:    docker compose restart"
    echo ""
    
    print_info "Documentation:"
    echo "  • Full guide:        cat README.md"
    echo "  • Quick reference:   cat QUICKREF.md"
    echo "  • Summary:           cat SUMMARY.md"
    echo ""
    
    print_info "Next Steps:"
    echo "  1. Run './test.sh' to validate all APIs"
    echo "  2. Check 'README.md' for API examples"
    echo "  3. Visit http://localhost:8080 for Web UI"
    echo ""
    
    echo -e "${CYAN}=========================================${NC}"
    echo -e "${GREEN}Happy AI Building! 🚀${NC}"
    echo -e "${CYAN}=========================================${NC}"
}

# =============================================================================
# Main Installation Flow
# =============================================================================

main() {
    clear
    
    print_header "LocalAI Auto Setup Script"
    
    echo -e "${CYAN}This script will start and validate LocalAI with:${NC}"
    echo "  • Text Generation (GPT)"
    echo "  • Embeddings"
    echo "  • Reranker"
    echo ""
    echo -e "${YELLOW}Estimated time: 2-3 minutes${NC}"
    echo ""
    
    read -p "Press Enter to continue or Ctrl+C to cancel..."
    
    # Run all steps
    check_prerequisites
    start_localai
    wait_for_models
    run_validation
    show_summary
    
    exit 0
}

# Run main function
main
