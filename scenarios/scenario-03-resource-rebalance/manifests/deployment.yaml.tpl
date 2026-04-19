apiVersion: apps/v1
kind: Deployment
metadata:
  name: wordpress
  labels:
    app: wordpress
spec:
  replicas: 3
  selector:
    matchLabels:
      app: wordpress
  template:
    metadata:
      labels:
        app: wordpress
    spec:
      initContainers:
      - name: init-setup
        image: busybox:stable
        command: ["sh","-c","echo init done"]
        resources:
          requests:
            cpu: "__OVERREQ__"
            memory: "512Mi"
          limits:
            cpu: "__OVERREQ__"
            memory: "512Mi"
      containers:
      - name: wordpress
        image: nginx:stable-alpine
        ports:
        - containerPort: 80
        resources:
          requests:
            cpu: "__OVERREQ__"
            memory: "512Mi"
          limits:
            cpu: "__OVERREQ__"
            memory: "512Mi"
