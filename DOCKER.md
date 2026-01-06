# Docker Setup for SAM3

This guide explains how to run the SAM3 application using Docker with GPU support.

## Prerequisites

### System Requirements
- **NVIDIA GPU** with CUDA support (compute capability 7.0+)
- **Docker** (version 20.10 or higher)
- **NVIDIA Container Toolkit** installed
- **Docker Compose** (version 1.29 or higher)
- At least **16GB RAM** and **8GB GPU VRAM** recommended
- At least **20GB free disk space** for models and temporary files

### Install NVIDIA Container Toolkit

If you haven't installed the NVIDIA Container Toolkit yet:

#### Ubuntu/Debian
```bash
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | sudo tee /etc/apt/sources.list.d/nvidia-docker.list

sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
sudo systemctl restart docker
```

#### Verify Installation
```bash
docker run --rm --gpus all nvidia/cuda:12.6.0-base-ubuntu22.04 nvidia-smi
```

## HuggingFace Authentication

SAM3 models are hosted on HuggingFace and require authentication.

### 1. Request Access
Visit [https://huggingface.co/facebook/sam3](https://huggingface.co/facebook/sam3) and request access to the model.

### 2. Get Your Token
1. Go to [https://huggingface.co/settings/tokens](https://huggingface.co/settings/tokens)
2. Create a new token with `read` permissions
3. Copy the token

### 3. Set the Token

#### Option A: Using .env file (Recommended)
Create a `.env` file in the sam3 directory:
```bash
echo "HF_TOKEN=your_token_here" > .env
```

#### Option B: Export environment variable
```bash
export HF_TOKEN=your_token_here
```

## Building the Docker Image

Build the SAM3 Docker image:

```bash
cd /path/to/sam3
docker-compose build
```

This will:
- Download the CUDA base image (~5GB)
- Install Python 3.12 and system dependencies
- Install PyTorch with CUDA support
- Install SAM3 and all dependencies

**Note:** The build process may take 10-20 minutes depending on your internet connection.

## Running the Container

### Start the Application

```bash
docker-compose up
```

Or run in detached mode:
```bash
docker-compose up -d
```

### Access the Application

Once the container is running, access the Gradio interface at:
```
http://localhost:7860
```

### View Logs

```bash
docker-compose logs -f sam3
```

### Stop the Application

```bash
docker-compose down
```

## Volume Management

The Docker setup uses persistent volumes to store models and temporary files:

- **sam3-models**: Stores downloaded SAM3 models (~3GB+)
- **sam3-temp**: Temporary files for Gradio
- **sam3-video-temp**: Temporary video processing files

### List Volumes
```bash
docker volume ls | grep sam3
```

### Inspect Volume
```bash
docker volume inspect sam3-models
```

### Remove Volumes (Clean Up)
```bash
docker-compose down -v
```

**Warning:** This will delete all downloaded models and you'll need to re-download them.

## Development Mode

To develop with live code changes, uncomment the volume mount in `docker-compose.yml`:

```yaml
volumes:
  - ./:/app  # Uncomment this line
```

Then restart the container:
```bash
docker-compose down
docker-compose up
```

## Troubleshooting

### GPU Not Detected

**Problem:** Container can't access GPU

**Solution:**
1. Verify NVIDIA drivers are installed: `nvidia-smi`
2. Check NVIDIA Container Toolkit: `docker run --rm --gpus all nvidia/cuda:12.6.0-base-ubuntu22.04 nvidia-smi`
3. Ensure `deploy.resources.reservations.devices` is set in docker-compose.yml

### Out of Memory Errors

**Problem:** CUDA out of memory errors

**Solution:**
1. Reduce batch size or chunk size in the application
2. Increase shared memory: Edit `shm_size` in docker-compose.yml
3. Use a GPU with more VRAM

### Model Download Fails

**Problem:** Can't download SAM3 models

**Solution:**
1. Verify HF_TOKEN is set correctly: `docker-compose exec sam3 env | grep HF_TOKEN`
2. Check you have access to the model repository
3. Try logging in manually:
   ```bash
   docker-compose exec sam3 huggingface-cli login
   ```

### Port Already in Use

**Problem:** Port 7860 is already in use

**Solution:**
Change the port mapping in `docker-compose.yml`:
```yaml
ports:
  - "8080:7860"  # Use port 8080 instead
```

### Slow Performance

**Problem:** Application is slow

**Solution:**
1. Verify GPU is being used: Check logs for CUDA device info
2. Ensure you're using the GPU-enabled image
3. Check GPU utilization: `nvidia-smi` while processing

## Advanced Usage

### Run with Custom Command

```bash
docker-compose run --rm sam3 python -c "import torch; print(torch.cuda.is_available())"
```

### Access Container Shell

```bash
docker-compose exec sam3 bash
```

### Build Without Cache

```bash
docker-compose build --no-cache
```

### Use Specific GPU

```bash
NVIDIA_VISIBLE_DEVICES=0 docker-compose up
```

## Resource Limits

You can set resource limits in `docker-compose.yml`:

```yaml
deploy:
  resources:
    limits:
      cpus: '8'
      memory: 32G
    reservations:
      cpus: '4'
      memory: 16G
```

## Production Deployment

For production deployment:

1. **Use specific image tags** instead of `latest`
2. **Set up proper logging** with a logging driver
3. **Configure health checks** (already included)
4. **Use secrets management** for HF_TOKEN instead of environment variables
5. **Set up reverse proxy** (nginx/traefik) for HTTPS
6. **Enable auto-restart**: `restart: always`

## Cleanup

Remove everything (containers, volumes, images):

```bash
docker-compose down -v --rmi all
```

## Support

For issues specific to:
- **Docker setup**: Check this guide and Docker logs
- **SAM3 model**: See main [README.md](README.md)
- **GPU issues**: Check NVIDIA Container Toolkit documentation
