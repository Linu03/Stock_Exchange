package com.example.pcbe.service;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.example.pcbe.entity.Order;
import com.example.pcbe.entity.OrderStatus;
import com.example.pcbe.entity.Transaction;
import com.example.pcbe.event.OrderMatchedEvent;
import com.example.pcbe.repository.OrderRepository;
import com.example.pcbe.repository.TransactionRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Service that handles order matching logic.
 * This is the core matching engine that finds compatible buy/sell orders.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class MatchingService {

    private final OrderRepository orderRepository;
    private final TransactionRepository transactionRepository;
    private final EventPublisherService eventPublisher;

    /**
     * Match orders for a specific ticker.
     * Called when a new order is placed.
     */
    @Transactional
    public void matchOrdersForTicker(String ticker) {
        log.info("Starting order matching for ticker: {}", ticker);

        // Get pending buy orders (highest price first)
        List<Order> buyOrders = orderRepository
                .findPendingBuyOrdersByTickerOrderByPriceDesc(ticker);

        // Get pending sell orders (lowest price first)
        List<Order> sellOrders = orderRepository
                .findPendingSellOrdersByTickerOrderByPriceAsc(ticker);

        log.debug("Found {} buy orders and {} sell orders for {}",
                buyOrders.size(), sellOrders.size(), ticker);

        // Match orders
        for (Order buyOrder : buyOrders) {
            for (Order sellOrder : sellOrders) {
                // Check if matching is possible (buy price >= sell price)
                if (buyOrder.getPrice().compareTo(sellOrder.getPrice()) >= 0
                        && buyOrder.getRemainingQuantity() > 0
                        && sellOrder.getRemainingQuantity() > 0) {

                    executeMatch(buyOrder, sellOrder);
                }

                // If buy order is fully filled, move to next buy order
                if (buyOrder.getRemainingQuantity() == 0) {
                    break;
                }
            }
        }

        log.info("Order matching completed for ticker: {}", ticker);
    }

    private void executeMatch(Order buyOrder, Order sellOrder) {
        // Calculate trade quantity
        int tradeQuantity = Math.min(
                buyOrder.getRemainingQuantity(),
                sellOrder.getRemainingQuantity());

        // Use seller's price (best for buyer)
        var tradePrice = sellOrder.getPrice();

        log.info("Matching: {} buys {} {} from {} @ {}",
                buyOrder.getTraderName(), tradeQuantity, buyOrder.getTicker(),
                sellOrder.getTraderName(), tradePrice);

        // Update order quantities
        buyOrder.setRemainingQuantity(buyOrder.getRemainingQuantity() - tradeQuantity);
        sellOrder.setRemainingQuantity(sellOrder.getRemainingQuantity() - tradeQuantity);

        // Update order statuses
        updateOrderStatus(buyOrder);
        updateOrderStatus(sellOrder);

        buyOrder.setUpdatedAt(LocalDateTime.now());
        sellOrder.setUpdatedAt(LocalDateTime.now());

        orderRepository.save(buyOrder);
        orderRepository.save(sellOrder);

        // Create transaction record
        Transaction transaction = Transaction.builder()
                .buyOrderId(buyOrder.getId())
                .sellOrderId(sellOrder.getId())
                .ticker(buyOrder.getTicker())
                .quantity(tradeQuantity)
                .price(tradePrice)
                .buyerName(buyOrder.getTraderName())
                .sellerName(sellOrder.getTraderName())
                .executedAt(LocalDateTime.now())
                .build();

        transaction = transactionRepository.save(transaction);
        log.info("Transaction created with ID: {}", transaction.getId());

        // Publish match event
        OrderMatchedEvent event = OrderMatchedEvent.builder()
                .transactionId(transaction.getId())
                .buyOrderId(buyOrder.getId())
                .sellOrderId(sellOrder.getId())
                .ticker(transaction.getTicker())
                .quantity(tradeQuantity)
                .price(tradePrice)
                .buyerName(buyOrder.getTraderName())
                .sellerName(sellOrder.getTraderName())
                .matchedAt(transaction.getExecutedAt())
                .build();

        eventPublisher.publishOrderMatched(event);
    }

    private void updateOrderStatus(Order order) {
        if (order.getRemainingQuantity() == 0) {
            order.setStatus(OrderStatus.FILLED);
        } else if (order.getRemainingQuantity() < order.getQuantity()) {
            order.setStatus(OrderStatus.PARTIALLY_FILLED);
        }
    }
}
