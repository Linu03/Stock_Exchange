package com.example.pcbe.service;

import java.util.List;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.example.pcbe.dto.TransactionResponse;
import com.example.pcbe.entity.Transaction;
import com.example.pcbe.repository.TransactionRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

/**
 * Service for managing transactions.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class TransactionService {

    private final TransactionRepository transactionRepository;

    /**
     * Get all transactions.
     */
    @Transactional(readOnly = true)
    public List<TransactionResponse> getAllTransactions() {
        return transactionRepository.findAllByOrderByExecutedAtDesc().stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList());
    }

    /**
     * Get transactions by ticker.
     */
    @Transactional(readOnly = true)
    public List<TransactionResponse> getTransactionsByTicker(String ticker) {
        return transactionRepository.findByTickerOrderByExecutedAtDesc(ticker.toUpperCase())
                .stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList());
    }

    /**
     * Get transactions by trader name.
     */
    @Transactional(readOnly = true)
    public List<TransactionResponse> getTransactionsByTrader(String traderName) {
        return transactionRepository.findByBuyerNameOrSellerName(traderName, traderName)
                .stream()
                .map(this::mapToResponse)
                .collect(Collectors.toList());
    }

    private TransactionResponse mapToResponse(Transaction transaction) {
        return TransactionResponse.builder()
                .id(transaction.getId())
                .buyOrderId(transaction.getBuyOrderId())
                .sellOrderId(transaction.getSellOrderId())
                .ticker(transaction.getTicker())
                .quantity(transaction.getQuantity())
                .price(transaction.getPrice())
                .buyerName(transaction.getBuyerName())
                .sellerName(transaction.getSellerName())
                .executedAt(transaction.getExecutedAt())
                .build();
    }
}
