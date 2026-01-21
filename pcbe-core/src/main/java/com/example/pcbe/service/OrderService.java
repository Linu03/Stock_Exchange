package com.example.pcbe.service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.example.pcbe.dto.OrderRequest;
import com.example.pcbe.dto.OrderResponse;
import com.example.pcbe.entity.Order;
import com.example.pcbe.entity.OrderStatus;
import com.example.pcbe.event.OrderPlacedEvent;
import com.example.pcbe.repository.OrderRepository;

import jakarta.persistence.EntityNotFoundException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Service for managing orders.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class OrderService {

    private final OrderRepository orderRepository;
    private final EventPublisherService eventPublisher;

    /**
     * Place a new order.
     */
    @Transactional
    public OrderResponse placeOrder(OrderRequest request) {
        log.info("Placing {} order for {} shares of {} at {} by {}",
                request.getType(), request.getQuantity(), request.getTicker(),
                request.getPrice(), request.getTraderName());

        Order order = Order.builder()
                .type(request.getType())
                .ticker(request.getTicker().toUpperCase())
                .quantity(request.getQuantity())
                .remainingQuantity(request.getQuantity())
                .price(request.getPrice())
                .traderName(request.getTraderName())
                .isBot(request.getIsBot() != null ? request.getIsBot() : false)
                .status(OrderStatus.PENDING)
                .createdAt(LocalDateTime.now())
                .build();

        order = orderRepository.save(order);
        log.info("Order saved with ID: {}", order.getId());

        // Publish event for the matching engine
        OrderPlacedEvent event = OrderPlacedEvent.builder()
                .orderId(order.getId())
                .type(order.getType())
                .ticker(order.getTicker())
                .quantity(order.getQuantity())
                .price(order.getPrice())
                .traderName(order.getTraderName())
                .placedAt(order.getCreatedAt())
                .build();

        eventPublisher.publishOrderPlaced(event);

        return mapToResponse(order);
    }

    /**
     * Get all orders.
     */
    @Transactional(readOnly = true)
    public List<OrderResponse> getAllOrders() {
        return orderRepository.findAll().stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList());
    }

    /**
     * Get order by ID.
     */
    @Transactional(readOnly = true)
    public OrderResponse getOrderById(Long id) {
        Order order = orderRepository.findById(id)
                .orElseThrow(() -> new EntityNotFoundException("Order not found with ID: " + id));
        return mapToResponse(order);
    }

    /**
     * Get orders by ticker.
     */
    @Transactional(readOnly = true)
    public List<OrderResponse> getOrdersByTicker(String ticker) {
        return orderRepository.findByTicker(ticker.toUpperCase()).stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList());
    }

    /**
     * Cancel an order.
     */
    @Transactional
    public OrderResponse cancelOrder(Long id) {
        Order order = orderRepository.findById(id)
                .orElseThrow(() -> new EntityNotFoundException("Order not found with ID: " + id));

        if (order.getStatus() == OrderStatus.FILLED) {
            throw new IllegalStateException("Cannot cancel a filled order");
        }

        order.setStatus(OrderStatus.CANCELLED);
        order.setUpdatedAt(LocalDateTime.now());
        order = orderRepository.save(order);

        log.info("Order {} cancelled", id);
        return mapToResponse(order);
    }

    private OrderResponse mapToResponse(Order order) {
        return OrderResponse.builder()
                .id(order.getId())
                .type(order.getType())
                .ticker(order.getTicker())
                .quantity(order.getQuantity())
                .remainingQuantity(order.getRemainingQuantity())
                .price(order.getPrice())
                .traderName(order.getTraderName())
                .status(order.getStatus())
                .createdAt(order.getCreatedAt())
                .isBot(order.getIsBot())
                .build();
    }
}
