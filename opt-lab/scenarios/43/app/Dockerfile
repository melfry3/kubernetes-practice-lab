FROM node:20-alpine
WORKDIR /app
COPY package*.json /src/
RUN cd /src && npm install --omit=dev
COPY . /src/
EXPOSE 3000
CMD ["node", "server.js"]
