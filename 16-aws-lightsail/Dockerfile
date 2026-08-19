FROM python:3.11-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PORT=80

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY application.py .

EXPOSE 80

CMD ["gunicorn", "--bind", "0.0.0.0:80", "application:application"]
