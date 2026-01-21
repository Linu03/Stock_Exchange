package com.example.pcbe.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import com.example.pcbe.entity.Order;
import com.example.pcbe.entity.OrderStatus;
import com.example.pcbe.entity.OrderType;

/**
 * Repository for Order entities.
 */
@Repository
public interface OrderRepository extends JpaRepository<Order, Long> {

    /**
     * Find all orders by ticker.
     */
    List<Order> findByTicker(String ticker);

    /**
     * Find all orders by status.
     */
    List<Order> findByStatus(OrderStatus status);

    /**
     * Find pending buy orders for a ticker, sorted by price descending (highest
     * first).
     * Used by matching engine to find best buy prices.
     */
    @Query("SELECT o FROM Order o WHERE o.ticker = :ticker "
            + "AND o.type = 'BUY' AND o.status IN ('PENDING', 'PARTIALLY_FILLED') "
            + "AND o.remainingQuantity > 0 ORDER BY o.price DESC, o.createdAt ASC")
    List<Order> findPendingBuyOrdersByTickerOrderByPriceDesc(@Param("ticker") String ticker);

    /**
     * Find pending sell orders for a ticker, sorted by price ascending (lowest
     * first).
     * Used by matching engine to find best sell prices.
     */
    @Query("SELECT o FROM Order o WHERE o.ticker = :ticker "
            + "AND o.type = 'SELL' AND o.status IN ('PENDING', 'PARTIALLY_FILLED') "
            + "AND o.remainingQuantity > 0 ORDER BY o.price ASC, o.createdAt ASC")
    List<Order> findPendingSellOrdersByTickerOrderByPriceAsc(@Param("ticker") String ticker);

    /**
     * Find all orders by trader name.
     */
    List<Order> findByTraderName(String traderName);

    /**
     * Find all orders by ticker and type.
     */
    List<Order> findByTickerAndType(String ticker, OrderType type);
}
