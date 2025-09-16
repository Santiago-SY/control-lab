FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py ./
ENV PORT=8000 SCRAPE_INTERVAL=15 TARGETS_FILE=/etc/targets/targets.yaml
EXPOSE 8000
CMD ["python","/app/app.py"]
