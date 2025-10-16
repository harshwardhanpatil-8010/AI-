```dockerfile
# Stage 1: Dependencies and Build
FROM node:20-alpine AS builder

WORKDIR /app

# Copy package.json and lock files to install dependencies
COPY package.json package-lock.json ./

# Install all dependencies (dev and prod) for building
# Using npm ci ensures deterministic installs based on package-lock.json
RUN npm ci

# Copy the rest of the application code
COPY . .

# Build the Next.js application
# This generates the .next directory with the compiled code
RUN npm run build

# Stage 2: Production Image
FROM node:20-alpine AS runner

WORKDIR /app

ENV NODE_ENV production

# Create a non-root user and group for enhanced security
RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# Copy essential files from the builder stage
# .next folder contains the built application
COPY --from=builder /app/.next ./.next
# public folder for static assets
COPY --from=builder /app/public ./public
# package.json is needed for 'npm start' script
COPY --from=builder /app/package.json ./package.json

# Re-install only production dependencies in the runner stage
# This ensures a smaller image size and only includes necessary modules for runtime
RUN npm ci --omit=dev

# Set ownership of the application directory to the non-root user
RUN chown -R nextjs:nodejs /app

# Expose the port Next.js runs on by default
EXPOSE 3000

# Run the application as the non-root user
USER nextjs

# Start the Next.js production server
CMD ["npm", "start"]
```