FROM python:3.10-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    HOME=/home/user \
    PATH=/home/user/.local/bin:$PATH

# Install system dependencies
RUN apt-get update && apt-get install -y \
    libgl1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /home/user/app

# Copy requirements first for caching
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Create the Hugging Face runtime user
RUN useradd -m -u 1000 -s /bin/bash user \
    && chown -R user:1000 /home/user

# Copy all backend files with non-root ownership
COPY --chown=user:1000 . .

USER user

# Expose port 7860 (Hugging Face default)
EXPOSE 7860

# Start FastAPI server on Hugging Face's required port
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "7860"]

