# PCBE - Professional Cryptocurrency/Stock Exchange Platform

A modern full-stack stock exchange application featuring real-time order matching, live price tracking, and advanced trading capabilities. Built with **Spring Boot 3.2** backend and **React 19 + TypeScript** frontend.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Technology Stack](#technology-stack)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Backend (pcbe-core)](#backend-pcbe-core)
- [Frontend (pcbe-platform)](#frontend-pcbe-platform)
- [How They Work Together](#how-they-work-together)
- [Useful Commands](#useful-commands)
- [Development Workflow](#development-workflow)

---

## 🎯 Overview

PCBE is a comprehensive stock exchange platform that enables:

- **Real-time order placement and matching** - Place buy/sell orders with automatic matching engine
- **Live price tracking** - Real-time price updates across all stocks
- **Order management** - Create, view, and cancel orders
- **Transaction history** - Complete trade settlement and history
- **Multi-instance deployment** - Load-balanced backend instances with RabbitMQ event streaming
- **Professional UI** - Interactive order book, price charts, and live feeds

---

## 🏗️ Architecture

The application follows a **client-server microservices architecture**:

```
┌─────────────────────────────────────────────────────────────┐
│                    Frontend (pcbe-platform)                  │
│         React 19 + TypeScript + Vite                         │
│  ┌─────────────────┬──────────────┬──────────────────────┐  │
│  │  Order Book     │  Trade Feed  │  Price Charts        │  │
│  │  Live Orders    │  Ticker Tape │  Trading Platform    │  │
│  └─────────────────┴──────────────┴──────────────────────┘  │
└──────────────────────────────────────────────────────────────┘
                            │ HTTP/REST
┌──────────────────────────────────────────────────────────────┐
│                 Backend Load Balancer (Nginx)                │
└──────────────────────────────────────────────────────────────┘
                 ┌─────────────────────┬─────────────────────┐
                 │                     │                     │
            ┌────────────────┐  ┌────────────────┐
            │  Backend #1    │  │  Backend #2    │
            │  (Spring Boot) │  │  (Spring Boot) │
            │   Port 8080    │  │   Port 8080    │
            └────────────────┘  └────────────────┘
                 │                     │
                 └─────────────────────┴─────────────────────┐
                                       │
                    ┌──────────────────┴──────────────────┐
                    │                                     │
            ┌───────────────┐                  ┌──────────────────┐
            │  PostgreSQL   │                  │    RabbitMQ      │
            │  (Database)   │                  │  (Event Broker)  │
            └───────────────┘                  └──────────────────┘
```

### Key Components:

1. **Frontend** - User-facing React application
2. **Load Balancer** - Nginx for distributing requests
3. **Backend Instances** - Multiple Spring Boot instances for scalability
4. **Database** - PostgreSQL for persistent data
5. **Message Broker** - RabbitMQ for event-driven communication

---

## 💻 Technology Stack

### Backend (pcbe-core)
- **Java 17** - Programming language
- **Spring Boot 3.2.0** - Application framework
- **Spring Data JPA** - ORM and database access
- **Spring AMQP** - Message-oriented middleware
- **PostgreSQL 15** - Database
- **RabbitMQ 3** - Message broker
- **Lombok** - Boilerplate reduction
- **SpringDoc OpenAPI 2.3** - API documentation (Swagger)
- **Gradle** - Build automation

### Frontend (pcbe-platform)
- **React 19.2** - UI framework
- **TypeScript 5.9** - Type safety
- **Vite 7.2** - Build tool and dev server
- **Lightweight Charts 5.1** - Financial charting library
- **ESLint** - Code quality
- **Modern CSS3** - Styling

### Infrastructure
- **Docker & Docker Compose** - Containerization and orchestration
- **Nginx** - Reverse proxy and load balancing

---

## 📦 Prerequisites

Ensure you have installed:

- **Java 17 (JDK)**
  - Download: [java.com](https://www.oracle.com/java/technologies/downloads/#java17)
- **Node.js 18+** (for frontend development)
  - Download: [nodejs.org](https://nodejs.org/)
- **Docker & Docker Compose**
  - Download: [docker.com](https://www.docker.com/)
- **Git**

---

## 🚀 Quick Start

### Option 1: Local Development (Recommended)

Best for active development with debugging capabilities.

#### 1. Start Database & Message Broker

```bash
cd pcbe-core
docker-compose up -d postgres rabbitmq
```

This starts:
- PostgreSQL at `localhost:5432`
- RabbitMQ at `localhost:5672` (AMQP) and `localhost:15672` (UI)

#### 2. Start Backend

**Windows:**
```bash
cd pcbe-core
gradlew.bat bootRun
```

Backend runs at `http://localhost:8080`

#### 3. Start Frontend

```bash
cd pcbe-platform
npm install
npm run dev
```

Frontend runs at `http://localhost:5173`

#### 4. Access the Application

- **Application**: http://localhost:5173
- **API Docs (Swagger)**: http://localhost:8080/docs
- **RabbitMQ Management**: http://localhost:15672 (guest/guest)

---

### Option 2: Full Docker Deployment

For testing the complete production setup.

```bash
cd pcbe-core

# Build and start all services
docker-compose up --build

# Stop all services
docker-compose down
```

This starts:
- 2 backend instances (load-balanced)
- PostgreSQL database
- RabbitMQ message broker
- Nginx load balancer

---

## 📂 Project Structure

### Backend: `pcbe-core/`

```
pcbe-core/
├── src/main/
│   ├── java/com/example/pcbe/
│   │   ├── controller/          # REST endpoints
│   │   │   ├── OrderController.java
│   │   │   └── TransactionController.java
│   │   ├── service/             # Business logic
│   │   │   ├── OrderService.java
│   │   │   ├── MatchingService.java (Core matching engine)
│   │   │   ├── TransactionService.java
│   │   │   └── EventPublisherService.java
│   │   ├── entity/              # JPA entities
│   │   │   ├── Order.java
│   │   │   ├── Transaction.java
│   │   │   ├── OrderStatus.java
│   │   │   └── OrderType.java
│   │   ├── dto/                 # Data transfer objects
│   │   │   ├── OrderRequest.java
│   │   │   ├── OrderResponse.java
│   │   │   └── TransactionResponse.java
│   │   ├── repository/          # Database access
│   │   │   ├── OrderRepository.java
│   │   │   └── TransactionRepository.java
│   │   ├── event/               # Domain events
│   │   │   ├── OrderPlacedEvent.java
│   │   │   └── OrderMatchedEvent.java
│   │   ├── listener/            # Event handlers
│   │   │   └── OrderEventListener.java
│   │   ├── config/              # Configuration classes
│   │   │   ├── CorsConfig.java
│   │   │   ├── OpenApiConfig.java (Swagger)
│   │   │   └── RabbitMqConfig.java
│   │   ├── exception/           # Error handling
│   │   │   └── GlobalExceptionHandler.java
│   │   └── PcbeCoreApplication.java
│   └── resources/
│       └── application.properties
├── docker-compose.yml           # Multi-instance setup
├── Dockerfile                   # Container image
├── build.gradle                 # Gradle configuration
└── README.md
```

### Frontend: `pcbe-platform/`

```
pcbe-platform/
├── src/
│   ├── components/
│   │   ├── TradingPlatform.tsx  # Main container
│   │   ├── OrderBook.tsx        # Order book display
│   │   ├── TradeFeed.tsx        # Transaction feed
│   │   ├── LiveOrdersFlow.tsx   # Live order updates
│   │   └── PriceChart.tsx       # Price charts (Lightweight Charts)
│   ├── api/
│   │   ├── orderApi.ts          # Order API calls
│   │   └── transactionApi.ts    # Transaction API calls
│   ├── types.ts                 # TypeScript interfaces
│   ├── stockInfo.ts             # Stock/ticker definitions
│   ├── App.tsx                  # Root component
│   ├── main.tsx                 # Entry point
│   └── index.css                # Global styles
├── package.json
├── tsconfig.json
├── vite.config.ts
└── README.md
```

---

## 🔧 Backend (pcbe-core)

### Key Features

#### Order Matching Engine (`MatchingService`)
The core component that:
- Processes buy/sell orders for each ticker
- Matches orders based on price compatibility (buy price ≥ sell price)
- Creates transaction records for matched trades
- Updates order statuses and remaining quantities
- Publishes events for order matches

```java
public void matchOrdersForTicker(String ticker) {
    // Get pending buy orders (highest price first)
    // Get pending sell orders (lowest price first)
    // Match compatible orders
    // Execute trades and create transactions
}
```

#### REST API Endpoints

**Orders**:
- `POST /api/orders` - Place a new order
- `GET /api/orders` - Get all orders
- `GET /api/orders/{id}` - Get specific order
- `GET /api/orders/ticker/{ticker}` - Get orders by ticker
- `DELETE /api/orders/{id}` - Cancel an order

**Transactions**:
- `GET /api/transactions` - Get all executed trades
- `GET /api/transactions/ticker/{ticker}` - Get trades by ticker

#### Event-Driven Architecture

- **OrderPlacedEvent**: Triggered when a new order is created
- **OrderMatchedEvent**: Triggered when orders are matched
- **RabbitMQ Integration**: Enables multi-instance communication
- **OrderEventListener**: Processes events and triggers matching

### Database Schema

**Orders Table**:
- `id` - Primary key
- `ticker` - Stock symbol
- `order_type` - BUY or SELL
- `quantity` - Total quantity
- `remaining_quantity` - Unfilled quantity
- `price` - Limit price
- `status` - PENDING, MATCHED, CANCELLED
- `trader_name` - Order placer
- `created_at`, `updated_at` - Timestamps

**Transactions Table**:
- `id` - Primary key
- `buy_order_id`, `sell_order_id` - Matched orders
- `ticker` - Stock symbol
- `quantity` - Trade quantity
- `price` - Execution price
- `matched_at` - Trade timestamp

---

## 🎨 Frontend (pcbe-platform)

### Key Components

#### TradingPlatform (`TradingPlatform.tsx`)
Main container component that:
- Manages application state (orders, transactions)
- Refreshes data at regular intervals
- Distributes state to child components
- Handles order submission and cancellation

#### OrderBook (`OrderBook.tsx`)
Displays:
- Bid side (buy orders) with green highlighting
- Ask side (sell orders) with red highlighting
- Real-time price levels and quantities
- Order status indicators

#### TradeFeed (`TradeFeed.tsx`)
Shows:
- Recent executed transactions
- Trade details (ticker, price, quantity, time)
- Real-time updates

#### PriceChart (`PriceChart.tsx`)
Features:
- Candlestick charts using Lightweight Charts library
- Multiple ticker support
- Real-time price updates
- Volume indicators

#### LiveOrdersFlow (`LiveOrdersFlow.tsx`)
Displays:
- All active orders (buy and sell)
- Order status (PENDING, MATCHED, CANCELLED)
- Cancel button for each order

#### TickerTape
Animated header showing:
- Live prices for all stocks
- Price changes as percentages
- Color-coded movements (green/red)

### API Integration

The frontend communicates with backend via REST API:

```typescript
// orderApi.ts
- getAllOrders()
- placeOrder(request)
- cancelOrder(id)

// transactionApi.ts
- getAllTransactions()
```

---

## 🔄 How They Work Together

### Order Flow

1. **User submits an order** → Frontend calls `placeOrder()`
2. **Backend receives order** → `OrderController.placeOrder()` → `OrderService.placeOrder()`
3. **Order saved to DB** → Order persisted in PostgreSQL
4. **Event published** → `OrderPlacedEvent` published to RabbitMQ
5. **All instances notified** → Listeners receive event
6. **Matching triggered** → `MatchingService.matchOrdersForTicker()`
7. **Orders matched** → Compatible orders paired
8. **Transaction created** → Trade recorded in database
9. **Frontend updates** → Real-time data refresh
10. **User sees results** → Order book and trade feed update

### Data Flow Diagram

```
Frontend (React)
    ↓ Place Order (HTTP POST)
OrderController (REST)
    ↓ Process Request
OrderService (Business Logic)
    ↓ Create & Save
PostgreSQL (Database)
    ↓ Persist Order
OrderEventListener (Event Handler)
    ↓ Receive OrderPlacedEvent
MatchingService (Matching Engine)
    ↓ Find Compatible Orders
    ↓ Create Transactions
RabbitMQ (Publish Event)
    ↓ Broadcast to All Instances
Frontend (Poll for Updates)
    ↓ Fetch Orders & Transactions
Display to User
```

### Load Balancing

In Docker deployment:
- Nginx distributes requests between Backend #1 and Backend #2
- Both instances share the same PostgreSQL database
- RabbitMQ ensures consistency across instances
- Any instance can process any request

---

## Useful Commands

### Backend (pcbe-core)

```bash
# Start development (with only database)
cd pcbe-core
docker-compose up -d postgres rabbitmq
gradlew.bat bootRun

# Run tests
./gradlew test

# Check code style
./gradlew checkstyleMain

# Clean build
./gradlew clean

# View Swagger API docs
# Navigate to http://localhost:8080/docs

# Full Docker deployment (2 instances)
docker-compose up --build

# Stop Docker services
docker-compose down
```

### Frontend (pcbe-platform)

```bash
# Install dependencies
cd pcbe-platform
npm install

# Development server
npm run dev

# Build for production
npm run build

# Run ESLint
npm run lint

# Preview production build
npm run preview
```

### Useful Docker Commands

```bash
# View logs for specific service
docker-compose logs backend-1
docker-compose logs postgres
docker-compose logs rabbitmq

# Enter database shell
docker-compose exec postgres psql -U postgres -d pcbe_core

# View RabbitMQ queue stats
docker-compose exec rabbitmq rabbitmq-diagnostics queues
```

---

## 🔄 Development Workflow

### Git Flow

Never commit directly to `main`:

```bash
# Create feature branch
git checkout -b feature/your-feature-name

# Make changes and commit
git add .
git commit -m "feat: description of changes"

# Push and create pull request
git push origin feature/your-feature-name
```

### Local Development Best Practices

1. **Use local database only**: Keep Docker running for `postgres` and `rabbitmq`
2. **Run backend from IDE**: Better for debugging and rapid feedback
3. **Use Swagger UI**: Test APIs without frontend at `/docs`
4. **Monitor logs**: Watch Spring Boot output for transaction matching
5. **Clear RabbitMQ queue**: If needed during development
   ```bash
   docker-compose exec rabbitmq rabbitmqctl purge_queue order_events
   ```

### Testing

**Backend**:
```bash
cd pcbe-core
./gradlew test
```

**Frontend**:
Currently no automated tests configured. Consider adding:
- Jest + React Testing Library
- Vitest integration
- E2E tests with Playwright

---

## 📊 Example Usage

### Placing an Order via API

```bash
curl -X POST http://localhost:8080/api/orders \
  -H "Content-Type: application/json" \
  -d '{
    "ticker": "AAPL",
    "orderType": "BUY",
    "quantity": 100,
    "price": 150.50,
    "traderName": "John Doe"
  }'
```

### Getting All Orders

```bash
curl http://localhost:8080/api/orders
```

### Getting Transactions for a Ticker

```bash
curl http://localhost:8080/api/transactions/ticker/AAPL
```

---

## 🐛 Troubleshooting

### Backend won't connect to database
- Ensure PostgreSQL is running: `docker-compose ps`
- Check `application.properties` has correct DB URL
- Verify database credentials match docker-compose.yml

### Frontend can't reach backend
- Ensure backend is running on port 8080
- Check CORS configuration in `CorsConfig.java`
- Verify API base URL in frontend (should be `/api`)

### Orders not matching
- Check `OrderEventListener` is receiving events
- Verify RabbitMQ is running: `docker-compose exec rabbitmq rabbitmq-diagnostics check_running`
- Monitor matching service logs: `docker-compose logs backend-1 | grep MatchingService`

### Port already in use
```bash
# Find process using port
lsof -i :8080  # Linux/Mac
netstat -ano | findstr :8080  # Windows

# Kill process (Windows)
taskkill /PID <PID> /F
```

---

## Security Considerations

Current implementation is for **development/demo only**. For production:

1. **Authentication/Authorization**
   - Implement JWT or OAuth2
   - Add user roles and permissions
   - Secure API endpoints

2. **Input Validation**
   - Validate all API inputs
   - Implement rate limiting
   - Add request size limits

3. **Data Protection**
   - Enable HTTPS/TLS
   - Encrypt sensitive data
   - Implement database encryption

4. **Monitoring**
   - Add logging framework (SLF4J with Logback)
   - Implement distributed tracing
   - Set up alerts and monitoring

---

## Performance Optimization Ideas

1. **Caching**
   - Add Redis for frequently accessed data
   - Cache order book snapshots

2. **Database**
   - Add indexes on frequently queried columns
   - Implement query optimization

3. **Frontend**
   - Add pagination for large datasets
   - Implement virtual scrolling for order book

4. **Backend**
   - Add connection pooling (HikariCP)
   - Implement batch processing
   - Add async processing with CompletableFuture


---

## 👨Author

Created as a modern stock exchange platform demonstrating:
- Spring Boot microservices
- Event-driven architecture
- Real-time data processing
- Full-stack development with React

---

## Additional Resources

- [Spring Boot Documentation](https://spring.io/projects/spring-boot)
- [React Documentation](https://react.dev)
- [PostgreSQL Documentation](https://www.postgresql.org/docs/)
- [RabbitMQ Documentation](https://www.rabbitmq.com/documentation.html)
- [Docker Documentation](https://docs.docker.com/)

---

**Last Updated**: January 2026
**Version**: 1.0.0
