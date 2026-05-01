#!/bin/bash

echo "======================================"
echo " Running Containers"
echo "======================================"
docker ps --format "table {{.ID}}\t{{.Names}}\t{{.Status}}"

echo ""
echo "======================================"
echo " All Images & Volumes"
echo "======================================"
docker system df -v

echo ""
read -p "Stop and remove ALL containers, images, and volumes? (y/N): " confirm

if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
    echo "Aborted."
    exit 0
fi

echo ""
echo ">> Stopping all containers..."
docker stop $(docker ps -q) 2>/dev/null && echo "Done." || echo "No running containers."

echo ">> Removing all containers..."
docker rm $(docker ps -aq) 2>/dev/null && echo "Done." || echo "No containers to remove."

echo ">> Removing all images..."
docker rmi $(docker images -q) 2>/dev/null && echo "Done." || echo "No images to remove."

echo ">> Removing all volumes..."
docker volume prune -f

echo ">> Final prune..."
docker system prune -a -f --volumes

echo ""
echo "======================================"
echo " Disk after cleanup"
echo "======================================"
df -h /
 
