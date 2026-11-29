.PHONY: docker-build docker-run build clean

VERSION := $(shell \
	git describe --tags --exact-match HEAD 2>/dev/null \
	|| git rev-parse --short HEAD 2>/dev/null \
	|| echo "latest")
CURDIR := $(CURDIR)

NAME = queuemo-quality
IMAGE := $(NAME):$(VERSION)
IMAGE_NAME_DEV := ghcr.io/anaticulae/$(IMAGE)-dev

docker-build:
	docker build -f env/dev/Dockerfile -t $(IMAGE_NAME_DEV) .
	docker build -f Dockerfile -t $(IMAGE_NAME_DEV) .

docker-upload: docker-build
	docker push $(IMAGE_NAME_DEV)

docker-doctest: docker-decrypt
	docker run\
		-v $(CURDIR):/var/workdir \
		$(IMAGE_NAME_DEV) \
		"baw test docs"

docker-fasttest: docker-decrypt
	docker run\
		-v $(CURDIR):/var/workdir \
		$(IMAGE_NAME_DEV) \
		"baw test fast"

docker-longtest: docker-decrypt
	docker run\
		-v $(CURDIR):/var/workdir \
		$(IMAGE_NAME_DEV) \
		"baw test long"

docker-alltest: docker-decrypt
	docker run\
		-v $(CURDIR):/var/workdir \
		$(IMAGE_NAME_DEV) \
		"baw test all --generate -n1"

docker-nightly: docker-decrypt
	docker run\
		-v $(CURDIR):/var/workdir \
		$(IMAGE_NAME_DEV) \
		"baw test nightly --generate -n1"

docker-monday: docker-decrypt
	docker run\
		-v $(CURDIR):/var/workdir \
		-e HOVERPOWER_STORE=/var/workdir/hoverpower/repo \
		-e MONDAY=1 \
		$(IMAGE_NAME_DEV) \
		"baw test all -n4"

docker-lint: docker-build
	docker run\
		-v $(CURDIR):/var/workdir \
		$(IMAGE_NAME_DEV) \
		"baw lint all"

docker-decrypt: docker-build
	docker run\
		-v $(CURDIR):/var/workdir \
		-e HOVERPOWER_STORE=/var/workdir/hoverpower/repo \
		-e HOVERPOWER_SECRET \
		$(IMAGE_NAME_DEV) \
		"powerdownload && powerdecrypt"

docker-release: docker-build
	@if git describe --exact-match --tags HEAD >/dev/null 2>&1; then\
		echo "Current commit is already tagged. Skipping release."; \
	else \
		docker run \
			-v $(CURDIR):/var/workdir \
			-e GH_TOKEN \
			$(IMAGE_NAME_DEV) \
			"baw release --no_test --no_linter"; \
	fi

train-start:
	docker compose -f env/release.yml up -d --build

train-stop:
	docker compose -f env/release.yml down
