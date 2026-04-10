.PHONY: help security-scan ci test clean

help:
	@echo "CI/CD Security Pipeline - Make Targets"
	@echo ""
	@echo "  security-scan   Run local security scan"
	@echo "  ci             Run full CI pipeline locally"
	@echo "  test           Run application tests"
	@echo "  clean          Clean build artifacts"

security-scan:
	@chmod +x scripts/security-scan.sh
	@./scripts/security-scan.sh

ci: security-scan
	@echo ""
	@echo "Running full CI pipeline..."
	@docker-compose -f docker-compose.yml build --no-cache
	@echo "CI pipeline complete"

test:
	@echo "Running application tests..."
	@python -m pytest tests/ -v

clean:
	@echo "Cleaning build artifacts..."
	@rm -rf build/ dist/ *.egg-info
	@rm -rf .pytest_cache
	@docker rmi cicd-security-pipeline:test 2>/dev/null || true
	@find . -type d -name __pycache__ -exec rm -rf {} + 2>/dev/null || true
	@find . -type f -name "*.pyc" -delete 2>/dev/null || true
