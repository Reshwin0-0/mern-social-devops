# ============================
# Stage 1: Build Stage
# ============================
FROM node:13.12.0 AS build

# Set working directory
WORKDIR /app

# Copy dependency files
COPY package*.json yarn.lock ./

# Install all dependencies (ignore Node version checks)
RUN yarn install --ignore-engines

# Copy the rest of the source code
COPY . .

# Build the app using Webpack
RUN yarn build


# ============================
# Stage 2: Production Stage
# ============================
FROM node:13.12.0 AS production

# Set working directory
WORKDIR /app

# Copy everything from the build stage (includes node_modules + dist)
COPY --from=build /app /app

# Install all dependencies (not just production) because Webpack is needed at runtime
RUN yarn install --ignore-engines

# Expose port 3000
EXPOSE 3000

# Start the server
CMD ["node", "dist/server.generated.js"]
