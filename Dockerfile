# Use NVIDIA CUDA base image with Ubuntu 22.04
FROM nvidia/cuda:12.6.0-cudnn-devel-ubuntu22.04

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    CUDA_HOME=/usr/local/cuda \
    PATH=/usr/local/cuda/bin:$PATH \
    LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH

# Install system dependencies
RUN apt-get update && apt-get install -y \
    python3.12 \
    python3.12-dev \
    python3-pip \
    python3.12-venv \
    git \
    wget \
    curl \
    ffmpeg \
    libsm6 \
    libxext6 \
    libxrender-dev \
    libgomp1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# Set Python 3.12 as default
RUN update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.12 1 && \
    update-alternatives --install /usr/bin/python python /usr/bin/python3.12 1

# Upgrade pip
RUN python3 -m pip install --upgrade pip setuptools wheel

# Set working directory
WORKDIR /app

# Copy project files
COPY pyproject.toml MANIFEST.in LICENSE ./
COPY sam3/ ./sam3/
COPY gradio_app.py video_chunk_worker.py ./
COPY examples/ ./examples/
COPY scripts/ ./scripts/

# Install PyTorch with CUDA 12.6 support first
RUN pip install torch==2.7.0 torchvision torchaudio --index-url https://download.pytorch.org/whl/cu126

# Install the SAM3 package and dependencies
# Note: We exclude triton-windows since we're on Linux
RUN pip install -e . && \
    pip uninstall -y triton-windows || true

# Create necessary directories
RUN mkdir -p /app/models \
    /app/temp_videos/gradio_temp \
    /app/temp_video \
    /app/temp

# Set environment variables for HuggingFace and Gradio
ENV HUGGINGFACE_HUB_CACHE=/app/models \
    HF_HOME=/app/models \
    HF_HUB_DISABLE_SYMLINKS_WARNING=1 \
    GRADIO_TEMP_DIR=/app/temp_videos/gradio_temp \
    GRADIO_SERVER_NAME=0.0.0.0 \
    GRADIO_SERVER_PORT=7860 \
    SAM3_DISABLE_BF16=1

# Expose Gradio port
EXPOSE 7860

# Run the Gradio application
CMD ["python", "gradio_app.py"]
