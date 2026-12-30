SHELL := /bin/bash
ROOT  := $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))

CONDA_ENV_NAME = llamacpp

CUDA_ARCHITECTURE ?= 80

# -----------------------------------------------------------------------------
# default
# -----------------------------------------------------------------------------

.DEFAULT_GOAL = shell

# -----------------------------------------------------------------------------
# conda environment
# -----------------------------------------------------------------------------

.PHONY: env-create
env-create:
	@conda create --yes --copy --name "$(CONDA_ENV_NAME)" --solver=libmamba \
		conda-forge::python=3.12.16 \
		conda-forge::poetry=2.5.3 \
		conda-forge::cmake=4.1.2 \
		conda-forge::gcc=13.4.0 \
		conda-forge::libgcc-ng=15.2.0 \
		conda-forge::libgcc=15.2.0 \
		conda-forge::libstdcxx-ng=15.2.0 \
		conda-forge::libcurl=8.21.0 \
		conda-forge::nccl=2.32.7.1 \
		conda-forge::cudnn==9.23.1.3 \
		conda-forge::cuda-toolkit=13.3.1

.PHONY: env-poetry-install
env-poetry-install:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		poetry install --no-root --no-directory

.PHONY: env-poetry-update
env-poetry-update:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		poetry update

.PHONY: env-poetry-show
env-poetry-show:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		poetry show --tree

.PHONY: env-poetry-lock
env-poetry-lock:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		poetry lock --no-update

.PHONY: env-requirements
env-requirements:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" --cwd "$(ROOT)/llamacpp" \
		pip install -r requirements.txt

.PHONY: env-remove
env-remove:
	@conda env remove --yes --name "$(CONDA_ENV_NAME)"

.PHONY: env-shell
env-shell:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		bash

.PHONY: env-info
env-info:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		conda info

# -----------------------------------------------------------------------------
# run
# -----------------------------------------------------------------------------

.PHONY: shell
shell: export PATH := $(ROOT)/llamacpp/build/bin:$(PATH)
shell:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" --cwd "$(ROOT)/llamacpp/build/bin" \
		bash --rcfile "$(ROOT)/etc/bashrc"

.PHONY: server
server: export PATH := $(ROOT)/llamacpp/build/bin:$(PATH)
server:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" --cwd "$(ROOT)/llamacpp/build/bin" \
		llama-server -hf ggml-org/gemma-3-1b-it-GGUF

# -----------------------------------------------------------------------------
# build
# -----------------------------------------------------------------------------

.PHONY: build-clean
build-clean:
	@rm -rf "$(ROOT)/llamacpp/build"

.PHONY: build-init
build-init:
	@mkdir -p "$(ROOT)/llamacpp/build"

.PHONY: build-configure
build-configure:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" --cwd "$(ROOT)/llamacpp" \
		cmake \
			-B build \
			-DCMAKE_BUILD_TYPE=Release \
			-DGGML_CUDA=ON \
			-DGGML_CUDA_FA=ON \
			-DGGML_CCACHE=OFF \
			-DBUILD_SHARED_LIBS=ON \
			-DLLAMA_BUILD_EXAMPLES=ON \
			-DLLAMA_BUILD_SERVER=ON \
			-DLLAMA_BUILD_UI=ON \
			-DCMAKE_CUDA_ARCHITECTURES=$(CUDA_ARCHITECTURE) \
			-DCMAKE_CXX_ABI_COMPILED=FALSE \
			-DCMAKE_C_ABI_COMPILED=FALSE \
			-DCMAKE_CUDA_ABI_COMPILED=FALSE \
			-DCMAKE_INSTALL_LIBDIR= \
	| tee "$(ROOT)/build-configure.log"

.PHONY: build-release
build-release:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" --cwd "$(ROOT)/llamacpp" \
		cmake \
			--build build \
			--config Release \
			-j 8 \
	| tee "$(ROOT)/build-release.log"

.PHONY: build
build: build-clean build-init build-configure build-release

# -----------------------------------------------------------------------------
# clean
# -----------------------------------------------------------------------------

.PHONY: wipe
wipe: build-clean env-remove

# -----------------------------------------------------------------------------
# nvidia tools
# -----------------------------------------------------------------------------

.PHONY: nvidia-cap
nvidia-cap:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		nvidia-smi --query-gpu=compute_cap --format=csv

.PHONY: nvidia-smi
nvidia-smi:
	@conda run --no-capture-output --live-stream --name "$(CONDA_ENV_NAME)" \
		nvidia-smi
