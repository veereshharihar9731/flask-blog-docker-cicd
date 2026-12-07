
FROM python:3.8-slim

WORKDIR /app

# Install Linux build tools and required libraries
RUN apt-get update && apt-get install -y \
    build-essential \
    libffi-dev \
    libssl-dev \
    libjpeg-dev \
    zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

# Install a setuptools version compatible with old packages
RUN pip install --no-cache-dir "setuptools==45.2.0"

# Copy and install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source code
COPY . .

EXPOSE 5000

CMD ["python", "run.py"]
